// MCP 2026-07-28 protocol negotiation, server/discover, and SEP-2640 skills RPC helpers (adr:modootoday/20261227073003).
import { formatSkillRead, isValidSkillName } from "./skills.mjs";
import { MAX_PAGE_BYTES } from "./utf8.mjs";

export const SUPPORTED_PROTOCOL_VERSIONS = ["2026-07-28", "2025-03-26"];
export const LATEST_PROTOCOL_VERSION = "2026-07-28";
export const MCP_PROTOCOL_HEADER = "MCP-Protocol-Version";

export function negotiateProtocol(requested) {
  if (typeof requested === "string") {
    const clean = requested.trim();
    if (SUPPORTED_PROTOCOL_VERSIONS.includes(clean)) { return clean; }
  }
  return LATEST_PROTOCOL_VERSION;
}

export function protocolHeaders(req, msg, base = {}) {
  const headerProto = req?.headers?.get ? req.headers.get("mcp-protocol-version") : null;
  const version = negotiateProtocol(headerProto || msg?.params?.protocolVersion);
  return { version, headers: { ...base, [MCP_PROTOCOL_HEADER]: version } };
}

export function buildDiscoverResult(serverInfo, opts = {}) {
  const protocolVersion = negotiateProtocol(opts.protocolVersion);
  const info = serverInfo && typeof serverInfo === "object"
    ? serverInfo
    : { name: "modootoday-docs-mcp", version: "1.0.0" };
  const caps = {
    tools: {},
    resources: {},
    prompts: {},
    skills: {},
    stateless: true,
    ...(Array.isArray(opts.apps) && opts.apps.length > 0 ? { ui: {} } : {}),
    ...(opts.capabilities && typeof opts.capabilities === "object" ? opts.capabilities : {}),
  };
  return {
    protocolVersion,
    supportedProtocolVersions: [...SUPPORTED_PROTOCOL_VERSIONS],
    serverInfo: info,
    capabilities: caps,
  };
}

export function handleSkillsList(skills) {
  return { result: { skills: Array.isArray(skills) ? skills : [] } };
}

function buildSkillEntry(meta, data) {
  const out = formatSkillRead(meta.uri, meta.url, data);
  if (!out) { return { code: -32002, message: "Skill not found" }; }
  const c = out.contents[0];
  const entry = {
    name: meta.name,
    description: meta.description,
    uri: meta.uri,
    url: meta.url,
    mimeType: c.mimeType,
    ...(c.blob !== undefined ? { blob: c.blob } : { text: c.text }),
  };
  return { result: entry };
}

export function handleSkillsGet(params, skills, readFile) {
  const name = params?.name;
  if (!isValidSkillName(name)) { return { code: -32602, message: "Invalid skill name" }; }
  const meta = (Array.isArray(skills) ? skills : []).find((s) => s.name === name);
  if (!meta) { return { code: -32002, message: "Skill not found" }; }
  const r = readFile(meta.url, MAX_PAGE_BYTES);
  return r && typeof r.then === "function" ? r.then((d) => buildSkillEntry(meta, d)) : buildSkillEntry(meta, r);
}
