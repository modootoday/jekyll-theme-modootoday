// Opt-in click-to-run OpenAPI facade (adr:modootoday/20261224084502). Strict CSP, Trusted Types clean, zero initial network.
const METHODS = new Set(["GET", "HEAD", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"]);
const BLOCKED_HDR = /^(?:host|cookie|origin|referer|content-length|proxy-|sec-)/i;
const DEFAULT_TIMEOUT = 10000;
const MAX_TIMEOUT = 30000;
const DEFAULT_BYTES = 65536;
const MAX_BYTES = 262144;

export function validateTarget(raw, { sameOrigin = false, pageOrigin = "" } = {}) {
  if (typeof raw !== "string" || !raw.trim() || /[\x00-\x1f\x7f]/.test(raw)) { return null; }
  let url;
  try { url = new URL(raw.trim()); } catch { return null; }
  if (url.protocol !== "https:" || url.username || url.password) { return null; }
  if (sameOrigin && pageOrigin && url.origin !== pageOrigin) { return null; }
  return url.href;
}

function safeHeaders(raw) {
  const out = {};
  if (!raw) { return out; }
  let parsed;
  try { parsed = JSON.parse(raw); } catch { return out; }
  if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) { return out; }
  for (const [k, v] of Object.entries(parsed)) {
    if (!k || BLOCKED_HDR.test(k) || /[\r\n\0:]/.test(k) || typeof v !== "string" || /[\r\n\0]/.test(v)) { continue; }
    out[k] = v;
  }
  return out;
}

function clamp(val, fallback, max) {
  const n = Number(val);
  return Number.isFinite(n) && n > 0 ? Math.min(max, Math.floor(n)) : fallback;
}

async function readCap(res, max) {
  if (Number(res.headers?.get?.("content-length")) > max && res.body?.cancel) {
    return res.body.cancel().then(() => `[response exceeded ${max} bytes]`);
  }
  if (!res.body?.getReader) {
    const t = await res.text();
    return t.length > max ? `${t.slice(0, max)}\n[truncated]` : t;
  }
  const r = res.body.getReader(), d = new TextDecoder();
  let t = "", n = 0;
  try {
    for (;;) {
      const { done, value: v } = await r.read();
      if (done) return t + d.decode();
      if (n + v.byteLength > max) {
        t += d.decode(v.subarray(0, max - n));
        await r.cancel();
        return `${t}\n[truncated]`;
      }
      t += d.decode(v, { stream: true });
      n += v.byteLength;
    }
  } finally { r.releaseLock?.(); }
}

export function init(root) {
  const doc = root.ownerDocument || root;
  const win = doc.defaultView;
  if (!win?.fetch) { return; }
  root.querySelectorAll("[data-openapi-try]").forEach((box) => {
    if (box.dataset.openapiReady) { return; }
    box.dataset.openapiReady = "1";
    const btn = box.querySelector("[data-openapi-run]") || box.appendChild(Object.assign(doc.createElement("button"), { type: "button", textContent: box.dataset.labelRun || "Run" }));
    const cancelBtn = box.querySelector("[data-openapi-cancel]") || box.appendChild(Object.assign(doc.createElement("button"), { type: "button", className: "mt-api-cancel", textContent: box.dataset.labelCancel || "Cancel" }));
    cancelBtn.hidden = true;
    const out = box.querySelector("[data-openapi-out]") || box.appendChild(Object.assign(doc.createElement("pre"), { className: "mt-openapi-out" }));
    out.setAttribute("aria-live", "polite"); out.setAttribute("dir", "ltr");
    let activeCtrl = null;
    cancelBtn.addEventListener("click", () => activeCtrl?.abort());
    btn.addEventListener("click", async () => {
      const method = String(box.dataset.method || "GET").toUpperCase();
      if (!METHODS.has(method)) { out.textContent = `Blocked method: ${method}`; return; }
      const target = validateTarget(box.dataset.url || "", {
        sameOrigin: box.dataset.sameOrigin === "true" || box.dataset.sameOrigin === "",
        pageOrigin: win.location?.origin || "",
      });
      if (!target) { out.textContent = "Blocked URL: requires https:// without credentials (or same origin)"; return; }
      const timeoutMs = clamp(box.dataset.timeoutMs, DEFAULT_TIMEOUT, MAX_TIMEOUT);
      const maxBytes = clamp(box.dataset.maxBytes, DEFAULT_BYTES, MAX_BYTES);
      const ctrl = typeof AbortController === "function" ? new AbortController() : null;
      activeCtrl = ctrl;
      const timer = ctrl ? win.setTimeout(() => ctrl.abort(), timeoutMs) : null;
      btn.disabled = true; cancelBtn.hidden = false;
      out.textContent = "Running…";
      try {
        const opts = { method, headers: safeHeaders(box.dataset.headers), credentials: "omit", signal: ctrl?.signal };
        if (box.dataset.body && method !== "GET" && method !== "HEAD") { opts.body = box.dataset.body; }
        const res = await win.fetch(target, opts);
        const body = await readCap(res, maxBytes);
        const ctype = res.headers?.get?.("content-type") || "";
        const head = ctype ? `${res.status} ${res.statusText || ""}\ncontent-type: ${ctype}` : `${res.status} ${res.statusText || ""}`;
        out.textContent = `${head.trim()}\n\n${body}`;
      } catch (err) {
        out.textContent = err?.name === "AbortError" ? `Request timed out after ${timeoutMs}ms` : `Request failed: ${err?.message || "network error"}`;
      } finally {
        if (timer != null) { win.clearTimeout(timer); }
        activeCtrl = null; cancelBtn.hidden = true; btn.disabled = false;
      }
    });
  });
}

init(document);
