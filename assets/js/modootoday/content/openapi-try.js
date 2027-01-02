// Opt-in click-to-run OpenAPI v2 facade (adr:modootoday/20270102013000). DOM-only, zero innerHTML, memory-only auth.
import { ALLOWED_METHODS, clampNum, sendApiRequest, validateApiUrl } from "../api/http-client.js";
import { renderJsonTree, safeJsonParse } from "../api/json-tree.js";
import { bindAuth, mountControls, redactCurl, resolveRequest } from "../api/openapi-controls.js";
import { createSessionAuth } from "../api/session-auth.js";

export const validateTarget = validateApiUrl;
const mk = (doc, tag, props = {}) => Object.assign(doc.createElement(tag), props);

export function init(root) {
  const doc = root.ownerDocument || root, win = doc.defaultView;
  if (!win?.fetch) { return; }
  root.querySelectorAll("[data-openapi-try]").forEach((box, idx) => {
    if (box.dataset.openapiReady) { return; }
    box.dataset.openapiReady = "1";
    const d = box.dataset, auth = createSessionAuth(win, d.authScope || `mt-openapi-auth-${idx}`);
    const btn = box.querySelector("[data-openapi-run]") || box.appendChild(mk(doc, "button", { type: "button", textContent: d.labelRun || "Run" }));
    const cancelBtn = box.querySelector("[data-openapi-cancel]") || box.appendChild(mk(doc, "button", { type: "button", className: "mt-api-cancel", textContent: d.labelCancel || "Cancel" }));
    cancelBtn.hidden = true;
    const out = box.querySelector("[data-openapi-out]") || box.appendChild(mk(doc, "pre", { className: "mt-openapi-out" }));
    out.setAttribute("aria-live", "polite"); out.setAttribute("dir", "ltr");
    const ui = mountControls(doc, box, d, btn, out, win.location?.origin || "");
    const authKeys = bindAuth(box, auth);
    let lastBody = "", lastHeaders = {}, activeCtrl = null, cancelled = false;
    const showTab = (which) => {
      const isHdr = which === "headers";
      ui.bodyTab.setAttribute("aria-pressed", String(!isHdr)); ui.hdrTab.setAttribute("aria-pressed", String(isHdr));
      out.hidden = isHdr; ui.hdrList.hidden = !isHdr;
      if (isHdr) { ui.hdrList.textContent = ""; Object.entries(lastHeaders).forEach(([k, v]) => ui.hdrList.appendChild(mk(doc, "li", { textContent: `${k}: ${v}` }))); }
    };
    ui.bodyTab.addEventListener("click", () => showTab("body")); ui.hdrTab.addEventListener("click", () => showTab("headers"));
    cancelBtn.addEventListener("click", () => { cancelled = true; activeCtrl?.abort(); });
    ui.copyBtn.addEventListener("click", () => { if (lastBody) { win.navigator?.clipboard?.writeText?.(lastBody).catch?.(() => {}); } });
    btn.addEventListener("click", async () => {
      const method = String(d.method || "GET").toUpperCase();
      if (!ALLOWED_METHODS.has(method)) { out.textContent = `Blocked method: ${method}`; return; }
      const keys = authKeys(), resolved = resolveRequest(d, ui, auth.get(), keys.query);
      if (resolved.error) { out.textContent = resolved.error; return; }
      const body = ui.bodyInput ? ui.bodyInput.value : (d.body || "");
      const baseHdrs = (() => { try { return JSON.parse(d.headers || "{}"); } catch { return {}; } })();
      const hdrs = { ...baseHdrs, ...resolved.extraHeaders, ...auth.headers() };
      const st = auth.get();
      if (ui.curlEl) { ui.curlEl.textContent = redactCurl(method, resolved.curlUrl, hdrs, body, keys.hdr, keys.query, st.type === "apikey-query" && Boolean(st.value)); }
      const ctrl = typeof AbortController === "function" ? new AbortController() : null;
      const timer = ctrl ? win.setTimeout(() => ctrl.abort(), clampNum(d.timeoutMs, 10000, 30000)) : null;
      activeCtrl = ctrl; cancelled = false; btn.disabled = true; cancelBtn.hidden = false; out.textContent = "Running…"; showTab("body");
      try {
        const res = await sendApiRequest(win, { method, url: resolved.reqUrl, headers: hdrs, body, timeoutMs: d.timeoutMs, maxBytes: d.maxBytes, signal: ctrl?.signal });
        lastBody = res.body; lastHeaders = res.headersMap && typeof res.headersMap === "object" ? res.headersMap : {}; ui.tabs.hidden = false; ui.copyBtn.hidden = !lastBody;
        const size = res.body.length, head = `${res.status} ${res.statusText || ""}`.trim(), tag = res.truncated ? " [truncated]" : "";
        ui.metaEl.textContent = `${head} · ${res.durationMs}ms · ${size} B${tag}`;
        ui.metaEl.dataset.statusClass = res.status >= 500 ? "5xx" : res.status >= 400 ? "4xx" : "2xx";
        const parsed = !res.truncated && res.contentType.includes("json") ? safeJsonParse(res.body) : { ok: false };
        out.textContent = "";
        if (parsed.ok) { out.append(mk(doc, "div", { textContent: `${head} · ${res.durationMs}ms · ${size} B` }), renderJsonTree(doc, parsed.value)); }
        else { out.textContent = `${head}${res.contentType ? `\ncontent-type: ${res.contentType}` : ""}\n\n${res.body}${tag ? `\n${tag.trim()}` : ""}`; }
      } catch (err) { out.textContent = err?.name === "AbortError" ? (cancelled ? "Request cancelled" : "Request timed out") : `Request failed: ${err?.message || "network error"}`; }
      finally { if (timer != null) { win.clearTimeout(timer); } activeCtrl = null; cancelBtn.hidden = true; btn.disabled = false; }
    });
  });
}

if (typeof document !== "undefined") { init(document); }
