// Shared JSON-RPC 2.0 dispatcher for sync (stdio) and async (edge) MCP servers (adr:modootoday/20261225014503).
import { PROMPTS, PROTOCOL_VERSION, TOOLS, fromResourceUri, mimeForPath, parseLlms, renderPrompt, textResult } from "./capabilities.mjs";
import { API_SPEC_CANDIDATES, buildResourceList, pageCandidates, runGetApiEndpoint, runGetOutline, runListPages, runSearchByTag, runSearchDocs, shardCandidates } from "./tools.mjs";
import { buildSkillResources, readSkillAsync, readSkillSync, readSkillsFromAsync, readSkillsFromSync, SKILL_PREFIX } from "./skills.mjs";
import { decodeUtf8, formatCappedBytes, MAX_INDEX_BYTES, MAX_PAGE_BYTES } from "./utf8.mjs";

const errResp = (id, code, message) => ({ jsonrpc: "2.0", id, error: { code, message } });
const okResp = (id, result) => ({ jsonrpc: "2.0", id, result });

function validateMsg(msg) {
  if (!msg || typeof msg !== "object" || msg.jsonrpc !== "2.0" || typeof msg.method !== "string") {
    return errResp(msg?.id ?? null, -32600, "Invalid Request");
  }
  return null;
}

function handleStatic(msg, serverName, version) {
  if (msg.method === "initialize") {
    return okResp(msg.id, { protocolVersion: PROTOCOL_VERSION, capabilities: { tools: {}, resources: {}, prompts: {} }, serverInfo: { name: serverName, version } });
  }
  if (msg.method === "tools/list") { return okResp(msg.id, { tools: TOOLS }); }
  if (msg.method === "prompts/list") { return okResp(msg.id, { prompts: PROMPTS }); }
  if (msg.method === "prompts/get") {
    const p = msg.params || {};
    if (typeof p.name !== "string") { return errResp(msg.id, -32602, "Missing prompt name"); }
    const out = renderPrompt(p.name, p.arguments || {});
    return out.error ? errResp(msg.id, out.error.code, out.error.message) : okResp(msg.id, out);
  }
  return undefined;
}

function parseJsonResult(r) {
  if (!r || r.truncated) { return null; }
  try { return JSON.parse(decodeUtf8(r.bytes)); } catch { return null; }
}

function resourceReadResult(id, uri, rel, body) {
  if (body === null) { return errResp(id, -32002, "Resource not found"); }
  return okResp(id, { contents: [{ uri, mimeType: mimeForPath(rel), text: body }] });
}

export function createSyncHandler({ serverName, version = "1.0.0", readBytes }) {
  const readCapped = (rel) => { const r = readBytes(rel, MAX_PAGE_BYTES); return r ? formatCappedBytes(r.bytes, MAX_PAGE_BYTES, r.truncated) : null; };
  const readJson = (rel) => parseJsonResult(readBytes(rel, MAX_INDEX_BYTES));
  const readShard = (lang) => {
    for (const rel of shardCandidates(lang)) { const d = readJson(rel); if (Array.isArray(d)) { return d; } }
    return [];
  };
  const readLlmsRaw = () => readBytes("/llms.txt", MAX_INDEX_BYTES);
  const findPage = (raw) => {
    const cands = pageCandidates(raw);
    if (!cands) { return { error: "invalid path" }; }
    for (const rel of cands) { const r = readBytes(rel, MAX_PAGE_BYTES); if (r) { return { body: formatCappedBytes(r.bytes, MAX_PAGE_BYTES, r.truncated), raw: decodeUtf8(r.bytes) }; } }
    return { error: `page not found: ${raw}` };
  };
  const callTool = (name, args = {}) => {
    if (name === "search_docs") { return runSearchDocs(readShard(args.lang), args); }
    if (name === "list_pages") { const l = readLlmsRaw(); return runListPages(l ? parseLlms(decodeUtf8(l.bytes)) : [], readShard(args.lang), args); }
    if (name === "search_by_tag") { return runSearchByTag(readShard(args.lang), args); }
    if (name === "get_page") { const p = findPage(args.path); return p.error ? textResult(p.error, true) : textResult(p.body); }
    if (name === "get_outline") { const p = findPage(args.path); return p.error ? textResult(p.error, true) : runGetOutline(p.raw, args); }
    if (name === "get_api_endpoint") {
      for (const rel of API_SPEC_CANDIDATES) { const d = readJson(rel); if (d) { return runGetApiEndpoint(d, args); } }
      return runGetApiEndpoint(null, args);
    }
    return textResult(`unknown tool: ${name}`, true);
  };
  return function handle(msg) {
    const invalid = validateMsg(msg);
    if (invalid) { return invalid; }
    if (msg.method === "notifications/initialized" || msg.id === undefined) { return null; }
    const stat = handleStatic(msg, serverName, version);
    if (stat !== undefined) { return stat; }
    if (msg.method === "skills/list") { return okResp(msg.id, { skills: readSkillsFromSync(readBytes) }); }
    if (msg.method === "resources/list") {
      const llms = readLlmsRaw(), full = readBytes("/llms-full.txt", 1), skills = readSkillsFromSync(readBytes);
      const base = buildResourceList(llms ? parseLlms(decodeUtf8(llms.bytes)) : [], Boolean(llms), Boolean(full));
      return okResp(msg.id, { resources: [...base, ...buildSkillResources(skills)] });
    }
    if (msg.method === "resources/read") {
      const uri = msg.params?.uri;
      if (typeof uri === "string" && uri.startsWith(SKILL_PREFIX)) { const s = readSkillSync(readBytes, uri); return s.result ? okResp(msg.id, s.result) : errResp(msg.id, s.code, s.message); }
      const rel = fromResourceUri(uri);
      return rel ? resourceReadResult(msg.id, uri, rel, readCapped(rel)) : errResp(msg.id, -32602, "Invalid resource URI");
    }
    if (msg.method === "tools/call") {
      const p = msg.params || {};
      return typeof p.name === "string" ? okResp(msg.id, callTool(p.name, p.arguments || {})) : errResp(msg.id, -32602, "Missing tool name");
    }
    return errResp(msg.id, -32601, `Method not found: ${msg.method}`);
  };
}

export function createAsyncHandler({ serverName, version = "1.0.0", readBytes }) {
  const readCapped = async (rel) => { const r = await readBytes(rel, MAX_PAGE_BYTES); return r ? formatCappedBytes(r.bytes, MAX_PAGE_BYTES, r.truncated) : null; };
  const readJson = async (rel) => parseJsonResult(await readBytes(rel, MAX_INDEX_BYTES));
  const readShard = async (lang) => {
    for (const rel of shardCandidates(lang)) { const d = await readJson(rel); if (Array.isArray(d)) { return d; } }
    return [];
  };
  const readLlmsRaw = () => readBytes("/llms.txt", MAX_INDEX_BYTES);
  const findPage = async (raw) => {
    const cands = pageCandidates(raw);
    if (!cands) { return { error: "invalid path" }; }
    for (const rel of cands) { const r = await readBytes(rel, MAX_PAGE_BYTES); if (r) { return { body: formatCappedBytes(r.bytes, MAX_PAGE_BYTES, r.truncated), raw: decodeUtf8(r.bytes) }; } }
    return { error: `page not found: ${raw}` };
  };
  const callTool = async (name, args = {}) => {
    if (name === "search_docs") { return runSearchDocs(await readShard(args.lang), args); }
    if (name === "list_pages") { const l = await readLlmsRaw(); return runListPages(l ? parseLlms(decodeUtf8(l.bytes)) : [], await readShard(args.lang), args); }
    if (name === "search_by_tag") { return runSearchByTag(await readShard(args.lang), args); }
    if (name === "get_page") { const p = await findPage(args.path); return p.error ? textResult(p.error, true) : textResult(p.body); }
    if (name === "get_outline") { const p = await findPage(args.path); return p.error ? textResult(p.error, true) : runGetOutline(p.raw, args); }
    if (name === "get_api_endpoint") {
      for (const rel of API_SPEC_CANDIDATES) { const d = await readJson(rel); if (d) { return runGetApiEndpoint(d, args); } }
      return runGetApiEndpoint(null, args);
    }
    return textResult(`unknown tool: ${name}`, true);
  };
  return async function handle(msg) {
    const invalid = validateMsg(msg);
    if (invalid) { return invalid; }
    if (msg.method === "notifications/initialized" || msg.id === undefined) { return null; }
    const stat = handleStatic(msg, serverName, version);
    if (stat !== undefined) { return stat; }
    if (msg.method === "skills/list") { return okResp(msg.id, { skills: await readSkillsFromAsync(readBytes) }); }
    if (msg.method === "resources/list") {
      const [llms, full, skills] = await Promise.all([readLlmsRaw(), readBytes("/llms-full.txt", 1), readSkillsFromAsync(readBytes)]);
      const base = buildResourceList(llms ? parseLlms(decodeUtf8(llms.bytes)) : [], Boolean(llms), Boolean(full));
      return okResp(msg.id, { resources: [...base, ...buildSkillResources(skills)] });
    }
    if (msg.method === "resources/read") {
      const uri = msg.params?.uri;
      if (typeof uri === "string" && uri.startsWith(SKILL_PREFIX)) { const s = await readSkillAsync(readBytes, uri); return s.result ? okResp(msg.id, s.result) : errResp(msg.id, s.code, s.message); }
      const rel = fromResourceUri(uri);
      return rel ? resourceReadResult(msg.id, uri, rel, await readCapped(rel)) : errResp(msg.id, -32602, "Invalid resource URI");
    }
    if (msg.method === "tools/call") {
      const p = msg.params || {};
      return typeof p.name === "string" ? okResp(msg.id, await callTool(p.name, p.arguments || {})) : errResp(msg.id, -32602, "Missing tool name");
    }
    return errResp(msg.id, -32601, `Method not found: ${msg.method}`);
  };
}
