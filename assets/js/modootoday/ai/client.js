// Pure, zero-DOM-side-effect BYO Ask-AI client (adr:modootoday/20261225014504, adr:modootoday/20261231050003).
import { readAskStream } from "./stream.js";

const DEFAULT_TIMEOUT = 15000, MAX_TIMEOUT = 30000;
const DEFAULT_BYTES = 65536, MAX_BYTES = 262144, MAX_CHUNKS_BYTES = 524288;
const DEFAULT_CHUNKS = 5, MAX_CHUNKS = 20;

function hasCtrl(s) {
  for (let i = 0; i < s.length; i++) { const c = s.charCodeAt(i); if (c <= 0x1f || c === 0x7f) return true; }
  return false;
}
const clamp = (v, fb, max) => { const n = Number(v); return Number.isFinite(n) && n > 0 ? Math.min(max, Math.floor(n)) : fb; };

export function validateEndpoint(raw, { sameOrigin = false, pageOrigin = "" } = {}) {
  if (typeof raw !== "string" || !raw.trim() || hasCtrl(raw)) return null;
  let url; try { url = new URL(raw.trim()); } catch { return null; }
  if (url.protocol !== "https:" || url.username || url.password) return null;
  if (sameOrigin && (!pageOrigin || url.origin !== pageOrigin)) return null;
  return url.href;
}

export function validateCitationUrl(raw, pageOrigin = "") {
  if (typeof raw !== "string" || !raw.trim() || hasCtrl(raw)) return null;
  const s = raw.trim();
  if (s.startsWith("//") || s.includes("\\")) return null;
  if (s.startsWith("/")) return { href: s, external: false };
  let url; try { url = new URL(s); } catch { return null; }
  if (url.username || url.password) return null;
  if (pageOrigin && url.origin === pageOrigin) return { href: url.href, external: false };
  return url.protocol === "https:" ? { href: url.href, external: true } : null;
}

export function buildAskPayload(query, chunks, { model = "", maxChunks = DEFAULT_CHUNKS } = {}) {
  const q = String(query || "").trim();
  const limit = clamp(maxChunks, DEFAULT_CHUNKS, MAX_CHUNKS);
  const terms = q.toLowerCase().split(/\s+/).filter(Boolean);
  const scored = (Array.isArray(chunks) ? chunks : []).map((c) => {
    const title = String(c?.title || ""), heading = String(c?.heading || ""), snippet = String(c?.snippet || "");
    const hay = `${title} ${heading} ${snippet}`.toLowerCase();
    let score = 0;
    for (const t of terms) { if (hay.includes(t)) { score++; } }
    return { score, title, url: String(c?.url || ""), heading, snippet, lang: String(c?.lang || "") };
  }).filter((c) => !terms.length || c.score > 0).sort((a, b) => b.score - a.score).slice(0, limit);
  const body = { query: q, chunks: scored.map(({ score, ...rest }) => rest) };
  if (model && typeof model === "string" && model.trim() && !hasCtrl(model)) { body.model = model.trim(); }
  return body;
}

async function readCap(res, max) {
  if (Number(res.headers?.get?.("content-length")) > max && res.body?.cancel) {
    await res.body.cancel();
    return { text: "", overflow: true };
  }
  if (!res.body?.getReader) {
    const t = await res.text();
    const len = typeof TextEncoder === "function" ? new TextEncoder().encode(t).byteLength : t.length;
    return len > max ? { text: t.slice(0, max), overflow: true } : { text: t, overflow: false };
  }
  const r = res.body.getReader(), d = new TextDecoder("utf-8", { fatal: false });
  let t = "", n = 0;
  try {
    for (;;) {
      const { done, value: v } = await r.read();
      if (done) { return { text: t + d.decode(), overflow: false }; }
      if (n + v.byteLength > max) { t += d.decode(v.subarray(0, max - n)); await r.cancel(); return { text: t, overflow: true }; }
      t += d.decode(v, { stream: true });
      n += v.byteLength;
    }
  } finally { r.releaseLock(); }
}

export async function loadChunks(fetchFn, rawUrl, { signal, maxBytes = MAX_CHUNKS_BYTES } = {}) {
  if (typeof fetchFn !== "function" || typeof rawUrl !== "string") { return null; }
  const cu = rawUrl.trim();
  if (!cu.startsWith("/") || cu.startsWith("//") || cu.includes("\\") || hasCtrl(cu)) { return null; }
  const pathPart = cu.split("?")[0].split("#")[0];
  let dec; try { dec = decodeURIComponent(pathPart); } catch { return null; }
  if (!dec.startsWith("/") || dec.startsWith("//") || dec.includes("\\") || hasCtrl(dec) || dec.split("/").includes("..")) { return null; }
  const res = await fetchFn(cu, { credentials: "omit", signal });
  if (!res?.ok) { return null; }
  const cap = clamp(maxBytes, MAX_CHUNKS_BYTES, MAX_CHUNKS_BYTES);
  const capped = await readCap(res, cap);
  if (capped.overflow) { return null; }
  try {
    const parsed = JSON.parse(capped.text || "[]");
    return Array.isArray(parsed) ? parsed : null;
  } catch { return null; }
}

export async function executeAsk(win, { endpoint, query, chunks = [], model = "", maxChunks, stream = false, timeoutMs, maxBytes, signal, onDelta, onCitations } = {}) {
  const tm = clamp(timeoutMs, DEFAULT_TIMEOUT, MAX_TIMEOUT);
  const mb = clamp(maxBytes, DEFAULT_BYTES, MAX_BYTES);
  const ctrl = typeof AbortController === "function" ? new AbortController() : null;
  let timedOut = false;
  const onExtAbort = () => ctrl?.abort();
  if (ctrl && signal) { signal.aborted ? ctrl.abort() : signal.addEventListener("abort", onExtAbort, { once: true }); }
  const timer = ctrl && win?.setTimeout ? win.setTimeout(() => { timedOut = true; ctrl.abort(); }, tm) : null;
  try {
    const payload = buildAskPayload(query, chunks, { model, maxChunks });
    const accept = stream ? "text/event-stream, application/x-ndjson, application/json" : "application/json";
    const res = await win.fetch(endpoint, { method: "POST", headers: { "Content-Type": "application/json", Accept: accept }, credentials: "omit", body: JSON.stringify(payload), signal: ctrl?.signal });
    if (res.status >= 400) { return { ok: false, status: res.status, overflow: false, timeoutMs: tm, maxBytes: mb }; }
    if (stream) {
      const out = await readAskStream(res, { maxBytes: mb, onDelta, onCitations });
      return { ok: true, text: out.text, citations: out.citations, overflow: out.overflow, timeoutMs: tm, maxBytes: mb };
    }
    const capped = await readCap(res, mb);
    if (capped.overflow) { return { ok: true, text: "", citations: null, overflow: true, timeoutMs: tm, maxBytes: mb }; }
    let data = null; try { data = JSON.parse(capped.text); } catch { data = null; }
    const answer = typeof data?.answer === "string" ? data.answer : capped.text;
    const citations = Array.isArray(data?.citations) ? data.citations : null;
    onDelta?.(answer); if (citations) { onCitations?.(citations); }
    return { ok: true, text: answer, citations, overflow: false, timeoutMs: tm, maxBytes: mb };
  } catch (err) {
    return { ok: false, status: 0, aborted: err?.name === "AbortError", timedOut, error: err, timeoutMs: tm, maxBytes: mb };
  } finally {
    if (timer != null) { win.clearTimeout?.(timer); }
    if (ctrl && signal) { signal.removeEventListener("abort", onExtAbort); }
  }
}
