// Shared JSON-RPC 2.0 dispatcher for sync (stdio) and async (edge) MCP servers (adr:modootoday/20261225014503, 20261227073003).
import { PROMPTS, TOOLS, buildCapabilities, fromResourceUri, mimeForPath, parseLlms, renderPrompt, textResult } from "./capabilities.mjs";
import { buildDiscoverResult, handleSkillsGet, handleSkillsList, negotiateProtocol } from "./discover.mjs";
import { API_SPEC_CANDIDATES, buildResourceList, pageCandidates, runGetApiEndpoint, runGetOutline, runListPages, runSearchByTag, runSearchDocs, shardCandidates } from "./tools.mjs";
import { buildSkillResources, isValidSkillName, readSkillAsync, readSkillSync, readSkillsFromAsync, readSkillsFromSync, SKILL_PREFIX } from "./skills.mjs";
import { buildAppResources, decorateToolsWithApps, readAppResource, readAppsFromAsync, readAppsFromSync, UI_PREFIX } from "./apps.mjs";
import { CACHEABLE_METHODS, withCacheMeta } from "./cache.mjs";
import { decodeUtf8, formatCappedBytes, MAX_INDEX_BYTES, MAX_PAGE_BYTES } from "./utf8.mjs";

const errResp = (id, code, message) => ({ jsonrpc: "2.0", id, error: { code, message } });
const okResp = (id, result) => ({ jsonrpc: "2.0", id, result });
const wrapRes = (id, out) => (out.result !== undefined ? okResp(id, out.result) : errResp(id, out.code, out.message));
const cacheOk = (method, ver, resp) => (resp?.result && CACHEABLE_METHODS.has(method) ? okResp(resp.id, withCacheMeta(resp.result, ver)) : resp);
const validateMsg = (m) => (!m || typeof m !== "object" || m.jsonrpc !== "2.0" || typeof m.method !== "string" ? errResp(m?.id ?? null, -32600, "Invalid Request") : null);
const parseJsonResult = (r) => { if (!r || r.truncated) { return null; } try { return JSON.parse(decodeUtf8(r.bytes)); } catch { return null; } };
const resourceReadResult = (id, uri, rel, body) => (body === null ? errResp(id, -32002, "Resource not found") : okResp(id, { contents: [{ uri, mimeType: mimeForPath(rel), text: body }] }));

function handleStatic(msg) {
  if (msg.method === "prompts/list") { return okResp(msg.id, { prompts: PROMPTS }); }
  if (msg.method === "prompts/get") {
    const p = msg.params || {};
    if (typeof p.name !== "string") { return errResp(msg.id, -32602, "Missing prompt name"); }
    const out = renderPrompt(p.name, p.arguments || {});
    return out.error ? errResp(msg.id, out.error.code, out.error.message) : okResp(msg.id, out);
  }
  return undefined;
}

export function createSyncHandler({ serverName, version = "1.0.0", readBytes, protocolVersion }) {
  const readCapped = (rel) => { const r = readBytes(rel, MAX_PAGE_BYTES); return r ? formatCappedBytes(r.bytes, MAX_PAGE_BYTES, r.truncated) : null; };
  const readJson = (rel) => parseJsonResult(readBytes(rel, MAX_INDEX_BYTES));
  const readShard = (lang) => { for (const rel of shardCandidates(lang)) { const d = readJson(rel); if (Array.isArray(d)) { return d; } } return []; };
  const readLlmsRaw = () => readBytes("/llms.txt", MAX_INDEX_BYTES);
  const findPage = (raw) => {
    const cands = pageCandidates(raw); if (!cands) { return { error: "invalid path" }; }
    for (const rel of cands) { const r = readBytes(rel, MAX_PAGE_BYTES); if (r) { return { body: formatCappedBytes(r.bytes, MAX_PAGE_BYTES, r.truncated), raw: decodeUtf8(r.bytes) }; } }
    return { error: `page not found: ${raw}` };
  };
  const callTool = (name, args = {}) => {
    if (name === "search_docs") { return runSearchDocs(readShard(args.lang), args); }
    if (name === "list_pages") { const l = readLlmsRaw(); return runListPages(l ? parseLlms(decodeUtf8(l.bytes)) : [], readShard(args.lang), args); }
    if (name === "search_by_tag") { return runSearchByTag(readShard(args.lang), args); }
    if (name === "get_page") { const p = findPage(args.path); return p.error ? textResult(p.error, true) : textResult(p.body); }
    if (name === "get_outline") { const p = findPage(args.path); return p.error ? textResult(p.error, true) : runGetOutline(p.raw, args); }
    if (name === "get_api_endpoint") { for (const rel of API_SPEC_CANDIDATES) { const d = readJson(rel); if (d) { return runGetApiEndpoint(d, args); } } return runGetApiEndpoint(null, args); }
    return textResult(`unknown tool: ${name}`, true);
  };
  return function handle(msg) {
    const invalid = validateMsg(msg); if (invalid) { return invalid; }
    if (msg.method === "notifications/initialized" || msg.id === undefined) { return null; }
    const reqProto = negotiateProtocol(protocolVersion ?? msg.params?.protocolVersion);
    const stat = handleStatic(msg); if (stat !== undefined) { return cacheOk(msg.method, reqProto, stat); }
    if (msg.method === "initialize") { return okResp(msg.id, { protocolVersion: negotiateProtocol(msg.params?.protocolVersion ?? protocolVersion), capabilities: buildCapabilities(readAppsFromSync(readBytes)), serverInfo: { name: serverName, version } }); }
    if (msg.method === "server/discover") { return cacheOk(msg.method, reqProto, okResp(msg.id, buildDiscoverResult({ name: serverName, version }, { protocolVersion: reqProto, apps: readAppsFromSync(readBytes) }))); }
    if (msg.method === "tools/list") { return cacheOk(msg.method, reqProto, okResp(msg.id, { tools: decorateToolsWithApps(TOOLS, readAppsFromSync(readBytes)) })); }
    if (msg.method === "skills/list") { return cacheOk(msg.method, reqProto, wrapRes(msg.id, handleSkillsList(readSkillsFromSync(readBytes)))); }
    if (msg.method === "skills/get") { return isValidSkillName(msg.params?.name) ? cacheOk(msg.method, reqProto, wrapRes(msg.id, handleSkillsGet(msg.params, readSkillsFromSync(readBytes), readBytes))) : errResp(msg.id, -32602, "Invalid skill name"); }
    if (msg.method === "resources/list") {
      const llms = readLlmsRaw(), full = readBytes("/llms-full.txt", 1), skills = readSkillsFromSync(readBytes), apps = readAppsFromSync(readBytes);
      return cacheOk(msg.method, reqProto, okResp(msg.id, { resources: [...buildResourceList(llms ? parseLlms(decodeUtf8(llms.bytes)) : [], Boolean(llms), Boolean(full)), ...buildSkillResources(skills), ...buildAppResources(apps)] }));
    }
    if (msg.method === "resources/read") {
      const uri = msg.params?.uri;
      if (typeof uri === "string" && uri.startsWith(SKILL_PREFIX)) { return wrapRes(msg.id, readSkillSync(readBytes, uri, reqProto)); }
      if (typeof uri === "string" && uri.startsWith(UI_PREFIX)) { return cacheOk(msg.method, reqProto, wrapRes(msg.id, readAppResource(readAppsFromSync(readBytes), uri))); }
      const rel = fromResourceUri(uri);
      return rel ? cacheOk(msg.method, reqProto, resourceReadResult(msg.id, uri, rel, readCapped(rel))) : errResp(msg.id, -32602, "Invalid resource URI");
    }
    if (msg.method === "tools/call") { const p = msg.params || {}; return typeof p.name === "string" ? okResp(msg.id, callTool(p.name, p.arguments || {})) : errResp(msg.id, -32602, "Missing tool name"); }
    return errResp(msg.id, -32601, `Method not found: ${msg.method}`);
  };
}

export function createAsyncHandler({ serverName, version = "1.0.0", readBytes, protocolVersion }) {
  const readCapped = async (rel) => { const r = await readBytes(rel, MAX_PAGE_BYTES); return r ? formatCappedBytes(r.bytes, MAX_PAGE_BYTES, r.truncated) : null; };
  const readJson = async (rel) => parseJsonResult(await readBytes(rel, MAX_INDEX_BYTES));
  const readShard = async (lang) => { for (const rel of shardCandidates(lang)) { const d = await readJson(rel); if (Array.isArray(d)) { return d; } } return []; };
  const readLlmsRaw = () => readBytes("/llms.txt", MAX_INDEX_BYTES);
  const findPage = async (raw) => {
    const cands = pageCandidates(raw); if (!cands) { return { error: "invalid path" }; }
    for (const rel of cands) { const r = await readBytes(rel, MAX_PAGE_BYTES); if (r) { return { body: formatCappedBytes(r.bytes, MAX_PAGE_BYTES, r.truncated), raw: decodeUtf8(r.bytes) }; } }
    return { error: `page not found: ${raw}` };
  };
  const callTool = async (name, args = {}) => {
    if (name === "search_docs") { return runSearchDocs(await readShard(args.lang), args); }
    if (name === "list_pages") { const l = await readLlmsRaw(); return runListPages(l ? parseLlms(decodeUtf8(l.bytes)) : [], await readShard(args.lang), args); }
    if (name === "search_by_tag") { return runSearchByTag(await readShard(args.lang), args); }
    if (name === "get_page") { const p = await findPage(args.path); return p.error ? textResult(p.error, true) : textResult(p.body); }
    if (name === "get_outline") { const p = await findPage(args.path); return p.error ? textResult(p.error, true) : runGetOutline(p.raw, args); }
    if (name === "get_api_endpoint") { for (const rel of API_SPEC_CANDIDATES) { const d = await readJson(rel); if (d) { return runGetApiEndpoint(d, args); } } return runGetApiEndpoint(null, args); }
    return textResult(`unknown tool: ${name}`, true);
  };
  return async function handle(msg) {
    const invalid = validateMsg(msg); if (invalid) { return invalid; }
    if (msg.method === "notifications/initialized" || msg.id === undefined) { return null; }
    const reqProto = negotiateProtocol(protocolVersion ?? msg.params?.protocolVersion);
    const stat = handleStatic(msg); if (stat !== undefined) { return cacheOk(msg.method, reqProto, stat); }
    if (msg.method === "initialize") { return okResp(msg.id, { protocolVersion: negotiateProtocol(msg.params?.protocolVersion ?? protocolVersion), capabilities: buildCapabilities(await readAppsFromAsync(readBytes)), serverInfo: { name: serverName, version } }); }
    if (msg.method === "server/discover") { return cacheOk(msg.method, reqProto, okResp(msg.id, buildDiscoverResult({ name: serverName, version }, { protocolVersion: reqProto, apps: await readAppsFromAsync(readBytes) }))); }
    if (msg.method === "tools/list") { return cacheOk(msg.method, reqProto, okResp(msg.id, { tools: decorateToolsWithApps(TOOLS, await readAppsFromAsync(readBytes)) })); }
    if (msg.method === "skills/list") { return cacheOk(msg.method, reqProto, wrapRes(msg.id, handleSkillsList(await readSkillsFromAsync(readBytes)))); }
    if (msg.method === "skills/get") { return isValidSkillName(msg.params?.name) ? cacheOk(msg.method, reqProto, wrapRes(msg.id, await handleSkillsGet(msg.params, await readSkillsFromAsync(readBytes), readBytes))) : errResp(msg.id, -32602, "Invalid skill name"); }
    if (msg.method === "resources/list") {
      const [llms, full, skills, apps] = await Promise.all([readLlmsRaw(), readBytes("/llms-full.txt", 1), readSkillsFromAsync(readBytes), readAppsFromAsync(readBytes)]);
      return cacheOk(msg.method, reqProto, okResp(msg.id, { resources: [...buildResourceList(llms ? parseLlms(decodeUtf8(llms.bytes)) : [], Boolean(llms), Boolean(full)), ...buildSkillResources(skills), ...buildAppResources(apps)] }));
    }
    if (msg.method === "resources/read") {
      const uri = msg.params?.uri;
      if (typeof uri === "string" && uri.startsWith(SKILL_PREFIX)) { return wrapRes(msg.id, await readSkillAsync(readBytes, uri, reqProto)); }
      if (typeof uri === "string" && uri.startsWith(UI_PREFIX)) { return cacheOk(msg.method, reqProto, wrapRes(msg.id, readAppResource(await readAppsFromAsync(readBytes), uri))); }
      const rel = fromResourceUri(uri);
      return rel ? cacheOk(msg.method, reqProto, resourceReadResult(msg.id, uri, rel, await readCapped(rel))) : errResp(msg.id, -32602, "Invalid resource URI");
    }
    if (msg.method === "tools/call") { const p = msg.params || {}; return typeof p.name === "string" ? okResp(msg.id, await callTool(p.name, p.arguments || {})) : errResp(msg.id, -32602, "Missing tool name"); }
    return errResp(msg.id, -32601, `Method not found: ${msg.method}`);
  };
}
