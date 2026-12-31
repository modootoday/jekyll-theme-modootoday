// Incremental SSE / NDJSON stream reader with strict byte cap and JSON fallback (adr:modootoday/20261231050003).
const DEFAULT_MAX_BYTES = 65536;

export function parseStreamLine(line) {
  const s = String(line || "").trim();
  if (!s || s.startsWith(":")) { return null; }
  const payload = s.startsWith("data:") ? s.slice(5).trim() : s;
  if (!payload) { return null; }
  if (payload === "[DONE]") { return { done: true }; }
  try {
    const obj = JSON.parse(payload);
    if (obj && typeof obj === "object") {
      const delta = typeof obj.delta === "string" ? obj.delta : (typeof obj.text === "string" ? obj.text : (typeof obj.answer === "string" ? obj.answer : ""));
      return { delta, citations: Array.isArray(obj.citations) ? obj.citations : null, raw: obj };
    }
  } catch { /* plain text chunk fallback */ }
  return { delta: payload, citations: null };
}

export async function readAskStream(res, { maxBytes = DEFAULT_MAX_BYTES, onDelta, onCitations } = {}) {
  const cl = Number(res.headers?.get?.("content-length") || 0);
  if (cl > maxBytes) { await res.body?.cancel?.(); return { text: "", citations: null, overflow: true }; }
  const ctype = String(res.headers?.get?.("content-type") || "").toLowerCase();
  const isStream = ctype.includes("event-stream") || ctype.includes("ndjson") || ctype.includes("jsonl");
  if (!res.body?.getReader || !isStream) {
    const text = await res.text();
    if (new TextEncoder().encode(text).byteLength > maxBytes) { return { text: "", citations: null, overflow: true }; }
    let parsed = null;
    try { parsed = JSON.parse(text); } catch { parsed = null; }
    const answer = typeof parsed?.answer === "string" ? parsed.answer : text;
    const citations = Array.isArray(parsed?.citations) ? parsed.citations : null;
    onDelta?.(answer);
    if (citations) { onCitations?.(citations); }
    return { text: answer, citations, overflow: false };
  }
  const reader = res.body.getReader();
  const decoder = new TextDecoder("utf-8", { fatal: false });
  let total = 0, buf = "", full = "", lastCites = null;
  const processLine = (line) => {
    const ev = parseStreamLine(line);
    if (!ev) { return false; }
    if (ev.done) { return true; }
    if (ev.delta) { full += ev.delta; onDelta?.(ev.delta); }
    if (ev.citations) { lastCites = ev.citations; onCitations?.(ev.citations); }
    return false;
  };
  try {
    for (;;) {
      const { done, value } = await reader.read();
      if (done) { break; }
      total += value.byteLength;
      if (total > maxBytes) { await reader.cancel(); return { text: full, citations: lastCites, overflow: true }; }
      buf += decoder.decode(value, { stream: true });
      let nl;
      while ((nl = buf.indexOf("\n")) >= 0) {
        const line = buf.slice(0, nl);
        buf = buf.slice(nl + 1);
        if (processLine(line)) { await reader.cancel(); return { text: full, citations: lastCites, overflow: false }; }
      }
    }
    buf += decoder.decode();
    if (buf.trim()) { processLine(buf); }
    return { text: full, citations: lastCites, overflow: false };
  } finally {
    reader.releaseLock?.();
  }
}
