// Runtime-agnostic MCP 2026-07-28 cache hints, weak ETag (double FNV-1a), and RFC 9110 If-None-Match helpers (adr:modootoday/20261230105003).
export const DEFAULT_CACHE_TTL_MS = 300000;
export const CACHEABLE_METHODS = new Set([
  "tools/list",
  "prompts/list",
  "resources/list",
  "resources/read",
  "skills/list",
  "skills/get",
  "server/discover",
]);

const ISO_VERSION_RE = /^\d{4}-\d{2}-\d{2}$/;
const ENC = new TextEncoder();

export function isCacheHintVersion(version) {
  return typeof version === "string" && ISO_VERSION_RE.test(version) && version >= "2026-07-28";
}

export function cacheMeta(ttlMs = DEFAULT_CACHE_TTL_MS) {
  const safeTtl = Number.isFinite(ttlMs) && ttlMs >= 0 ? Math.floor(ttlMs) : DEFAULT_CACHE_TTL_MS;
  return { ttlMs: safeTtl, cacheScope: "public" };
}

export function withCacheMeta(result, version, ttlMs = DEFAULT_CACHE_TTL_MS) {
  if (!isCacheHintVersion(version) || !result || typeof result !== "object" || Array.isArray(result)) {
    return result;
  }
  const existing = result._meta && typeof result._meta === "object" && !Array.isArray(result._meta) ? result._meta : {};
  return { ...result, _meta: { ...existing, ...cacheMeta(ttlMs) } };
}

function toBytes(body) {
  if (body instanceof Uint8Array) { return body; }
  if (typeof body === "string") { return ENC.encode(body); }
  return ENC.encode(body === undefined ? "" : JSON.stringify(body));
}

export function computeWeakEtag(body) {
  const bytes = toBytes(body);
  let h1 = 0x811c9dc5;
  let h2 = 0x9e3779b9;
  for (let i = 0; i < bytes.length; i++) {
    const b = bytes[i];
    h1 = Math.imul(h1 ^ b, 0x01000193);
    h2 = Math.imul(h2 ^ b ^ (i & 0xff), 0x01000193);
  }
  const hex = (h1 >>> 0).toString(16).padStart(8, "0") + (h2 >>> 0).toString(16).padStart(8, "0");
  return `W/"${hex}"`;
}

function opaqueTag(tag) {
  const t = String(tag || "").trim();
  if (!t) { return null; }
  if (t === "*") { return "*"; }
  const s = t.startsWith("W/") ? t.slice(2) : t;
  return s.length >= 2 && s.startsWith('"') && s.endsWith('"') ? s : null;
}

function splitEtags(header) {
  const out = [];
  let cur = "";
  let inQuotes = false;
  for (let i = 0; i < header.length; i++) {
    const ch = header[i];
    if (ch === '"') { inQuotes = !inQuotes; cur += ch; }
    else if (ch === "," && !inQuotes) {
      if (cur.trim()) { out.push(cur.trim()); }
      cur = "";
    } else {
      cur += ch;
    }
  }
  if (cur.trim()) { out.push(cur.trim()); }
  return out;
}

export function ifNoneMatchHit(req, etag) {
  const target = opaqueTag(etag);
  if (!target || target === "*") { return false; }
  const raw = req?.headers?.get ? req.headers.get("if-none-match") : null;
  if (typeof raw !== "string" || !raw.trim()) { return false; }
  for (const token of splitEtags(raw)) {
    if (token === "*") { return true; }
    if (opaqueTag(token) === target) { return true; }
  }
  return false;
}

export function mergeVary(existing, ...tokens) {
  const seen = new Set();
  const out = [];
  const parts = [...String(existing || "").split(","), ...tokens];
  for (const part of parts) {
    const clean = part.trim();
    if (!clean) { continue; }
    const key = clean.toLowerCase();
    if (!seen.has(key)) { seen.add(key); out.push(clean); }
  }
  return out.join(", ");
}

export function isCacheableRpcResponse(method, protocolVersion, rpcResp) {
  return CACHEABLE_METHODS.has(method)
    && isCacheHintVersion(protocolVersion)
    && Boolean(rpcResp && typeof rpcResp === "object" && !rpcResp.error && rpcResp.result !== undefined);
}

export function cacheResponseHeaders(baseHeaders, etag, ttlMs = DEFAULT_CACHE_TTL_MS) {
  const base = baseHeaders && typeof baseHeaders === "object" ? { ...baseHeaders } : {};
  const priorVary = base.vary ?? base.Vary;
  delete base.Vary;
  delete base.vary;
  const maxAge = Math.max(0, Math.floor((Number.isFinite(ttlMs) ? ttlMs : DEFAULT_CACHE_TTL_MS) / 1000));
  return {
    ...base,
    etag,
    "cache-control": `public, max-age=${maxAge}`,
    vary: mergeVary(priorVary, "Origin", "MCP-Protocol-Version"),
  };
}
