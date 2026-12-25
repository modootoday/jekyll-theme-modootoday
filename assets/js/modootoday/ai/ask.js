// Opt-in click-to-load BYO Ask-AI facade (adr:modootoday/20261225014504). Zero initial network, DOM-only text nodes.
const DEFAULT_TIMEOUT = 15000, MAX_TIMEOUT = 30000;
const DEFAULT_BYTES = 65536, MAX_BYTES = 262144;
const DEFAULT_CHUNKS = 5, MAX_CHUNKS = 20;

function hasCtrl(s) {
  for (let i = 0; i < s.length; i++) {
    const c = s.charCodeAt(i);
    if (c <= 0x1f || c === 0x7f) { return true; }
  }
  return false;
}

export function validateEndpoint(raw, { sameOrigin = false, pageOrigin = "" } = {}) {
  if (typeof raw !== "string" || !raw.trim() || hasCtrl(raw)) { return null; }
  let url;
  try { url = new URL(raw.trim()); } catch { return null; }
  if (url.protocol !== "https:" || url.username || url.password) { return null; }
  if (sameOrigin && pageOrigin && url.origin !== pageOrigin) { return null; }
  return url.href;
}

export function validateCitationUrl(raw, pageOrigin = "") {
  if (typeof raw !== "string" || !raw.trim() || hasCtrl(raw)) { return null; }
  const s = raw.trim();
  if (s.startsWith("//") || s.includes("\\")) { return null; }
  if (s.startsWith("/")) { return { href: s, external: false }; }
  let url;
  try { url = new URL(s); } catch { return null; }
  if (url.username || url.password) { return null; }
  if (pageOrigin && url.origin === pageOrigin) { return { href: url.href, external: false }; }
  return url.protocol === "https:" ? { href: url.href, external: true } : null;
}

const clamp = (val, fallback, max) => {
  const n = Number(val);
  return Number.isFinite(n) && n > 0 ? Math.min(max, Math.floor(n)) : fallback;
};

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
    return t.length > max ? { text: t.slice(0, max), overflow: true } : { text: t, overflow: false };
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

function renderCitations(doc, listEl, citations, pageOrigin) {
  while (listEl.firstChild) { listEl.removeChild(listEl.firstChild); }
  for (const item of Array.isArray(citations) ? citations.slice(0, MAX_CHUNKS) : []) {
    const safe = validateCitationUrl(item?.url || "", pageOrigin);
    if (!safe) { continue; }
    const li = doc.createElement("li"), a = doc.createElement("a");
    a.setAttribute("href", safe.href);
    if (safe.external) { a.setAttribute("rel", "noopener noreferrer"); }
    a.textContent = String(item?.title || safe.href);
    li.appendChild(a);
    listEl.appendChild(li);
  }
}

export function init(root) {
  const doc = root.ownerDocument || root, win = doc.defaultView;
  if (!win?.fetch) { return; }
  root.querySelectorAll("[data-mt-ask]").forEach((box) => {
    if (box.dataset.mtAskReady) { return; }
    box.dataset.mtAskReady = "1";
    const form = box.querySelector("form") || box;
    const input = box.querySelector("[data-mt-ask-input]") || box.querySelector("input, textarea");
    const btn = box.querySelector("[data-mt-ask-submit]") || box.querySelector("button");
    const status = box.querySelector("[data-mt-ask-status]") || box.appendChild(Object.assign(doc.createElement("div"), { className: "mt-ask-status" }));
    const answer = box.querySelector("[data-mt-ask-answer]") || box.appendChild(Object.assign(doc.createElement("div"), { className: "mt-ask-answer" }));
    const cites = box.querySelector("[data-mt-ask-citations]") || box.appendChild(Object.assign(doc.createElement("ul"), { className: "mt-ask-citations" }));
    status.setAttribute("role", "status");
    status.setAttribute("aria-live", "polite");
    let cachedChunks = null;
    const onSubmit = async (ev) => {
      if (ev?.preventDefault) { ev.preventDefault(); }
      const query = String(input?.value || "").trim();
      if (!query) { status.textContent = "Enter a question."; return; }
      const pageOrigin = win.location?.origin || "";
      const endpoint = validateEndpoint(box.dataset.endpoint || "", { sameOrigin: box.dataset.sameOrigin === "true", pageOrigin });
      if (!endpoint) { status.textContent = "Blocked endpoint: requires https:// without userinfo."; return; }
      const timeoutMs = clamp(box.dataset.timeoutMs, DEFAULT_TIMEOUT, MAX_TIMEOUT);
      const maxBytes = clamp(box.dataset.maxBytes, DEFAULT_BYTES, MAX_BYTES);
      const ctrl = typeof AbortController === "function" ? new AbortController() : null;
      const timer = ctrl ? win.setTimeout(() => ctrl.abort(), timeoutMs) : null;
      if (btn) { btn.disabled = true; }
      status.textContent = "Asking…";
      answer.textContent = "";
      renderCitations(doc, cites, [], pageOrigin);
      try {
        const cu = box.dataset.chunksUrl || "";
        if (!cachedChunks && cu.startsWith("/") && !cu.startsWith("//") && !cu.includes("\\") && !/[\x00-\x1f\x7f]/.test(cu) && !cu.split("?")[0].split("#")[0].split("/").includes("..")) {
          const cr = await win.fetch(cu, { credentials: "omit", signal: ctrl?.signal });
          if (cr.ok) { const p = JSON.parse((await readCap(cr, MAX_BYTES)).text || "[]"); if (Array.isArray(p)) { cachedChunks = p; } }
        }
        const payload = buildAskPayload(query, cachedChunks || [], { model: box.dataset.model || "", maxChunks: box.dataset.maxChunks });
        const res = await win.fetch(endpoint, { method: "POST", headers: { "Content-Type": "application/json", Accept: "application/json" }, credentials: "omit", body: JSON.stringify(payload), signal: ctrl?.signal });
        const capped = await readCap(res, maxBytes);
        if (capped.overflow) { status.textContent = `Response exceeded ${maxBytes} bytes.`; return; }
        let data = null;
        try { data = JSON.parse(capped.text); } catch { data = null; }
        if (res.status >= 400) { status.textContent = `Request failed (${res.status}).`; return; }
        answer.textContent = typeof data?.answer === "string" ? data.answer : capped.text;
        renderCitations(doc, cites, data?.citations, pageOrigin);
        status.textContent = "Answer ready.";
      } catch (err) {
        status.textContent = err?.name === "AbortError" ? `Request timed out after ${timeoutMs}ms.` : "Request failed.";
      } finally { if (timer != null) { win.clearTimeout(timer); } if (btn) { btn.disabled = false; } }
    };
    if (form.tagName === "FORM") { form.addEventListener("submit", onSubmit); }
    else if (btn) { btn.addEventListener("click", onSubmit); }
  });
}

init(document);
