// Composable Cloudflare Worker for cookieless AI/MCP/search-zero analytics (zero deps, no cookies, no IP logging).
import { createEmptySnapshot, normalizeReport, recordEvent, sanitizeZeroQuery, verifyBearerToken } from "./analytics.mjs";

export const MAX_BODY_BYTES = 1024;
export const ANALYTICS_PATH = "/_analytics/search-zero";
export const REPORT_PATH = "/_analytics/report.json";
const DEFAULT_KV_KEY = "edge-analytics:v1";

function parseAllowlist(raw) {
  if (!raw || typeof raw !== "string") { return []; }
  return raw.split(",").map((s) => s.trim()).filter(Boolean);
}

function corsHeaders(origin, allowedRaw, requestOrigin = "") {
  const base = { "Cache-Control": "no-store", "X-Content-Type-Options": "nosniff" };
  if (!origin) { return { headers: base, denied: false }; }
  const allowed = parseAllowlist(allowedRaw);
  if (!allowed.length) { return { headers: { ...base, Vary: "Origin" }, denied: Boolean(requestOrigin && origin !== requestOrigin) }; }
  if (!allowed.includes(origin)) { return { headers: { ...base, Vary: "Origin" }, denied: true }; }
  return { headers: { ...base, Vary: "Origin", "Access-Control-Allow-Origin": origin, "Access-Control-Allow-Methods": "POST, GET, HEAD, OPTIONS", "Access-Control-Allow-Headers": "Content-Type, Authorization" }, denied: false };
}

function jsonResp(status, body, extra = {}, isHead = false) {
  const headers = { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store", "X-Content-Type-Options": "nosniff", ...extra };
  return new Response(isHead ? null : JSON.stringify(body), { status, headers });
}

async function readCappedBody(request, maxBytes) {
  const cl = request.headers.get("content-length");
  if (cl !== null && (!/^\d+$/.test(cl.trim()) || Number(cl) > maxBytes)) { return { tooLarge: true }; }
  if (!request.body) { return { text: "" }; }
  const reader = request.body.getReader();
  const chunks = [];
  let total = 0;
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) { break; }
      total += value.byteLength;
      if (total > maxBytes) { await reader.cancel().catch(() => {}); return { tooLarge: true }; }
      chunks.push(value);
    }
  } finally { reader.releaseLock?.(); }
  const out = new Uint8Array(total);
  let offset = 0;
  for (const c of chunks) { out.set(c, offset); offset += c.byteLength; }
  return { text: new TextDecoder("utf-8", { fatal: false }).decode(out) };
}

async function loadSnapshot(env, kvKey) {
  try {
    if (env?.ANALYTICS_KV?.get) {
      const raw = await env.ANALYTICS_KV.get(kvKey, "json");
      return raw ? normalizeReport(raw) : createEmptySnapshot();
    }
    if (env?.ANALYTICS?.getReport) { return normalizeReport(await env.ANALYTICS.getReport()); }
  } catch { /* fail closed to empty snapshot without throwing */ }
  return createEmptySnapshot();
}

async function persistEvent(env, kvKey, event) {
  try {
    if (env?.ANALYTICS_KV?.get && env?.ANALYTICS_KV?.put) {
      const current = await loadSnapshot(env, kvKey);
      await env.ANALYTICS_KV.put(kvKey, JSON.stringify(recordEvent(current, event)));
    } else if (env?.ANALYTICS?.recordEvent) {
      await env.ANALYTICS.recordEvent(event);
    } else if (env?.ANALYTICS?.writeDataPoint) {
      env.ANALYTICS.writeDataPoint({ blobs: [event.surface || "other", event.agent || "other"], doubles: [Number(event.status) || 0] });
    }
  } catch { /* never break upstream delivery on sink errors */ }
}

async function handleSearchZero(request, env, kvKey, allowedOrigin, requestOrigin) {
  const origin = request.headers.get("origin");
  const { headers, denied } = corsHeaders(origin, allowedOrigin, requestOrigin);
  if (request.method === "OPTIONS") { return new Response(null, { status: denied ? 403 : 204, headers }); }
  if (denied) { return jsonResp(403, { error: "origin_not_allowed" }, headers); }
  if (request.method !== "POST") { return jsonResp(405, { error: "method_not_allowed" }, { ...headers, Allow: "POST, OPTIONS" }); }
  const body = await readCappedBody(request, MAX_BODY_BYTES);
  if (body.tooLarge) { return jsonResp(413, { error: "payload_too_large" }, headers); }
  let parsed;
  try { parsed = JSON.parse(body.text || ""); } catch { return jsonResp(400, { error: "invalid_json" }, headers); }
  if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) { return jsonResp(400, { error: "invalid_payload" }, headers); }
  const query = sanitizeZeroQuery(parsed.query ?? parsed.q ?? "");
  if (!query) { return jsonResp(202, { ok: true, recorded: false }, headers); }
  await persistEvent(env, kvKey, { surface: "search-zero", query });
  return jsonResp(202, { ok: true, recorded: true }, headers);
}

async function handleReport(request, env, kvKey, allowedOrigin, reportToken, requestOrigin) {
  const origin = request.headers.get("origin");
  const { headers, denied } = corsHeaders(origin, allowedOrigin, requestOrigin);
  if (request.method === "OPTIONS") { return new Response(null, { status: denied ? 403 : 204, headers }); }
  if (denied) { return jsonResp(403, { error: "origin_not_allowed" }, headers); }
  if (request.method !== "GET" && request.method !== "HEAD") {
    return jsonResp(405, { error: "method_not_allowed" }, { ...headers, Allow: "GET, HEAD, OPTIONS" });
  }
  const isHead = request.method === "HEAD";
  if (!reportToken) { return jsonResp(403, { error: "report_disabled" }, headers, isHead); }
  const auth = request.headers.get("authorization");
  if (!auth) { return jsonResp(401, { error: "unauthorized" }, { ...headers, "WWW-Authenticate": 'Bearer realm="edge-analytics"' }, isHead); }
  if (!verifyBearerToken(auth, reportToken)) { return jsonResp(403, { error: "forbidden" }, headers, isHead); }
  return jsonResp(200, await loadSnapshot(env, kvKey), headers, isHead);
}

export function wrapFetch(upstream, opts = {}) {
  const callUpstream = typeof upstream === "function" ? upstream : (req, env, ctx) => upstream.fetch(req, env, ctx);
  return async function fetchWithAnalytics(request, env, ctx) {
    const url = new URL(request.url);
    const kvKey = env?.ANALYTICS_KEY || opts.kvKey || DEFAULT_KV_KEY;
    const allowedOrigin = env?.ALLOWED_ORIGIN ?? opts.allowedOrigin ?? "";
    const reportToken = env?.REPORT_TOKEN ?? opts.reportToken ?? "";
    if (url.pathname === ANALYTICS_PATH) { return handleSearchZero(request, env, kvKey, allowedOrigin, url.origin); }
    if (url.pathname === REPORT_PATH) { return handleReport(request, env, kvKey, allowedOrigin, reportToken, url.origin); }
    const response = await callUpstream(request, env, ctx);
    if (env?.ANALYTICS_KV || env?.ANALYTICS || opts.onEvent) {
      const event = { pathname: url.pathname, accept: request.headers.get("accept") || "", userAgent: request.headers.get("user-agent") || "", status: response.status };
      const task = opts.onEvent ? Promise.resolve().then(() => opts.onEvent(event)) : persistEvent(env, kvKey, event);
      if (ctx?.waitUntil) { ctx.waitUntil(task); } else { task.catch(() => {}); }
    }
    return response;
  };
}

export default { fetch: wrapFetch((request, env) => (env?.ASSETS ? env.ASSETS.fetch(request) : fetch(request))) };
