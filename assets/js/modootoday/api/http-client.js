// HTTPS-only fetch helper with header allowlist, streaming byte cap, timing, and shell-safe cURL (adr:modootoday/20261225014504).
export const ALLOWED_METHODS = new Set(["GET", "HEAD", "POST", "PUT", "PATCH", "DELETE", "OPTIONS", "QUERY"]);
const BLOCKED_HDR = /^(?:host|cookie|origin|referer|content-length|proxy-|sec-)/i;
const DEFAULT_TIMEOUT = 10000, MAX_TIMEOUT = 30000;
const DEFAULT_BYTES = 65536, MAX_BYTES = 262144;

function hasCtrl(s, forbidColon = false) {
  for (let i = 0; i < s.length; i++) {
    const c = s.charCodeAt(i);
    if (c <= 0x1f || c === 0x7f || (forbidColon && c === 58)) { return true; }
  }
  return false;
}

export function clampNum(val, fallback, max) {
  const n = Number(val);
  return Number.isFinite(n) && n > 0 ? Math.min(max, Math.floor(n)) : fallback;
}

export function validateApiUrl(raw, { sameOrigin = false, pageOrigin = "" } = {}) {
  if (typeof raw !== "string" || !raw.trim() || hasCtrl(raw)) { return null; }
  let url;
  try { url = new URL(raw.trim()); } catch { return null; }
  if (url.protocol !== "https:" || url.username || url.password) { return null; }
  if (sameOrigin && (!pageOrigin || url.origin !== pageOrigin)) { return null; }
  return url.href;
}

export function safeHeaders(input) {
  const out = {};
  if (!input) { return out; }
  let obj = input;
  if (typeof input === "string") {
    try { obj = JSON.parse(input); } catch { return out; }
  }
  if (!obj || typeof obj !== "object" || Array.isArray(obj)) { return out; }
  for (const [k, v] of Object.entries(obj)) {
    if (!k || BLOCKED_HDR.test(k) || hasCtrl(k, true) || typeof v !== "string" || hasCtrl(v)) { continue; }
    out[k] = v;
  }
  return out;
}

export function shQuote(str) {
  return `'${String(str ?? "").replace(/'/g, "'\"'\"'")}'`;
}

export function formatCurl(method, url, headers = {}, body = "") {
  const raw = String(method || "GET").toUpperCase();
  const safeMethod = /^[A-Z]+$/.test(raw) ? raw : "GET";
  const lines = [`curl -X ${safeMethod} ${shQuote(url)}`];
  for (const [k, v] of Object.entries(safeHeaders(headers))) {
    lines.push(`  -H ${shQuote(`${k}: ${v}`)}`);
  }
  if (body && safeMethod !== "GET" && safeMethod !== "HEAD") {
    lines.push(`  -d ${shQuote(body)}`);
  }
  return lines.join(" \\\n");
}

export async function readCapped(res, max = DEFAULT_BYTES) {
  if (Number(res.headers?.get?.("content-length")) > max && res.body?.cancel) {
    await res.body.cancel();
    return { text: "", truncated: true };
  }
  if (!res.body?.getReader) {
    const t = await res.text();
    return t.length > max ? { text: t.slice(0, max), truncated: true } : { text: t, truncated: false };
  }
  const r = res.body.getReader(), d = new TextDecoder("utf-8", { fatal: false });
  let t = "", n = 0;
  try {
    for (;;) {
      const { done, value: v } = await r.read();
      if (done) { return { text: t + d.decode(), truncated: false }; }
      if (n + v.byteLength > max) {
        t += d.decode(v.subarray(0, max - n));
        await r.cancel();
        return { text: t, truncated: true };
      }
      t += d.decode(v, { stream: true });
      n += v.byteLength;
    }
  } finally {
    r.releaseLock();
  }
}

export function collectHeaders(headers) {
  const out = [];
  if (!headers) { return out; }
  if (typeof headers.forEach === "function") {
    headers.forEach((v, k) => out.push([String(k), String(v)]));
  }
  return out;
}

export function headersObject(headers) {
  const out = {};
  if (!headers) { return out; }
  if (typeof headers.forEach === "function") {
    headers.forEach((v, k) => { out[String(k).toLowerCase()] = String(v); });
  }
  return out;
}

export async function sendApiRequest(win, { method, url, headers = {}, body = "", timeoutMs, maxBytes, signal } = {}) {
  const tm = clampNum(timeoutMs, DEFAULT_TIMEOUT, MAX_TIMEOUT);
  const mb = clampNum(maxBytes, DEFAULT_BYTES, MAX_BYTES);
  const ctrl = typeof AbortController === "function" ? new AbortController() : null;
  const onExtAbort = () => ctrl?.abort();
  if (ctrl && signal) { signal.aborted ? ctrl.abort() : signal.addEventListener("abort", onExtAbort, { once: true }); }
  const timer = ctrl ? win.setTimeout(() => ctrl.abort(), tm) : null;
  const activeSig = ctrl?.signal || signal;
  const now = () => (win.performance?.now ? win.performance.now() : Date.now());
  const start = now();
  try {
    const opts = { method, headers: safeHeaders(headers), credentials: "omit", signal: activeSig };
    if (body && method !== "GET" && method !== "HEAD") { opts.body = body; }
    const res = await win.fetch(url, opts);
    const capped = await readCapped(res, mb);
    const durationMs = Math.max(0, Math.round(now() - start));
    return { status: res.status, statusText: res.statusText || "", headers: collectHeaders(res.headers), headersMap: headersObject(res.headers), durationMs, body: capped.text, truncated: capped.truncated, contentType: res.headers?.get?.("content-type") || "" };
  } finally {
    if (timer != null) { win.clearTimeout(timer); }
    if (ctrl && signal) { signal.removeEventListener("abort", onExtAbort); }
  }
}
