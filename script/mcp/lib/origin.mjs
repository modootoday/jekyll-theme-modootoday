// Strict Origin DNS-rebinding protection and MCP header guards (adr:modootoday/20261229104504).
import { MCP_PROTOCOL_HEADER, SUPPORTED_PROTOCOL_VERSIONS } from "./discover.mjs";

export const MCP_SESSION_HEADER = "MCP-Session-Id";

const ASCII_PRINTABLE = /^[\x21-\x7e]+$/;
const SESSION_ID_RE = /^[\x21-\x7e]{1,128}$/;
const USERINFO_RE = /^https?:\/\/[^/?#]*@/;

export function parseStrictOrigin(raw) {
  if (typeof raw !== "string" || !raw || !ASCII_PRINTABLE.test(raw)) { return null; }
  if (raw === "*" || raw === "null" || USERINFO_RE.test(raw)) { return null; }
  let u;
  try { u = new URL(raw); } catch { return null; }
  if (u.protocol !== "http:" && u.protocol !== "https:") { return null; }
  if (!u.hostname || u.username || u.password) { return null; }
  if (u.pathname !== "/" || u.search || u.hash) { return null; }
  return raw === u.origin ? u.origin : null;
}

export function parseAllowedOrigins(env) {
  const raw = String(env?.ALLOWED_ORIGINS ?? "").trim();
  if (!raw) { return { configured: false, origins: [] }; }
  const origins = [];
  for (const part of raw.split(",")) {
    const entry = part.trim();
    if (!entry || entry === "*") { continue; }
    const parsed = parseStrictOrigin(entry.toLowerCase());
    if (parsed) { origins.push(parsed); }
  }
  return { configured: true, origins };
}

export function originOk(req, env) {
  const o = req.headers.get("origin");
  if (o == null) { return req.headers.get("sec-fetch-site")?.toLowerCase() !== "cross-site"; }
  const parsed = parseStrictOrigin(o);
  if (!parsed) { return false; }
  const allow = parseAllowedOrigins(env);
  if (!allow.configured) {
    try { return parsed === parseStrictOrigin(new URL(req.url).origin); } catch { return false; }
  }
  return allow.origins.includes(parsed);
}

export function corsHeaders(req, env) {
  const o = req.headers.get("origin");
  const base = { vary: "Origin" };
  if (o == null || !originOk(req, env)) { return base; }
  return {
    ...base,
    "access-control-allow-origin": o,
    "access-control-allow-methods": "POST, OPTIONS",
    "access-control-allow-headers": `Content-Type, If-None-Match, ${MCP_PROTOCOL_HEADER}, ${MCP_SESSION_HEADER}`,
    "access-control-expose-headers": `ETag, ${MCP_PROTOCOL_HEADER}, ${MCP_SESSION_HEADER}`,
  };
}

export function validateProtocolHeader(req) {
  const raw = req.headers.get("mcp-protocol-version");
  if (raw == null) { return { ok: true, version: null }; }
  if (!ASCII_PRINTABLE.test(raw) || !SUPPORTED_PROTOCOL_VERSIONS.includes(raw)) {
    return { ok: false, version: raw };
  }
  return { ok: true, version: raw };
}

export function validateSessionId(req) {
  const raw = req.headers.get("mcp-session-id");
  if (raw == null) { return { ok: true, id: null }; }
  return SESSION_ID_RE.test(raw) ? { ok: true, id: raw } : { ok: false, id: raw };
}
