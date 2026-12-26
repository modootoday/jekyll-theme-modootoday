// Opt-in API Playground v2 (adr:modootoday/20261225014504). DOM-only JSON tree, session auth, cURL, Abort, zero initial network.
import { ALLOWED_METHODS, clampNum, formatCurl, safeHeaders, sendApiRequest, validateApiUrl } from "./http-client.js";
import { renderJsonTree, safeJsonParse } from "./json-tree.js";
import { createSessionAuth } from "./session-auth.js";

const clearEl = (el) => { while (el.firstChild) { el.removeChild(el.firstChild); } };
function renderHeaders(doc, listEl, pairs) {
  clearEl(listEl);
  for (const [k, v] of pairs) { const li = doc.createElement("li"); li.textContent = `${k}: ${v}`; listEl.appendChild(li); }
}

function bindAuthControls(box, auth) {
  const typeSel = box.querySelector("[data-api-auth-type]");
  const nameIn = box.querySelector("[data-api-auth-header]");
  const valIn = box.querySelector("[data-api-auth-value]");
  const persistCb = box.querySelector("[data-api-auth-persist]");
  const clearBtn = box.querySelector("[data-api-auth-clear]");
  const restored = auth.loadFromSession();
  if (restored.persistSession && restored.type !== "none") {
    if (typeSel) { typeSel.value = restored.type; }
    if (nameIn && restored.headerName) { nameIn.value = restored.headerName; }
    if (valIn) { valIn.value = restored.value; }
    if (persistCb) { persistCb.checked = true; }
  }
  const sync = () => {
    const type = typeSel?.value || "none";
    if (type === "none") { auth.clear(); if (valIn) { valIn.value = ""; } if (persistCb) { persistCb.checked = false; } return; }
    auth.set({ type, headerName: nameIn?.value || "X-API-Key", value: valIn?.value || "", persistSession: Boolean(persistCb?.checked) });
  };
  typeSel?.addEventListener("change", sync);
  nameIn?.addEventListener("input", sync);
  valIn?.addEventListener("input", sync);
  persistCb?.addEventListener("change", sync);
  clearBtn?.addEventListener("click", () => {
    auth.clear();
    if (typeSel) { typeSel.value = "none"; }
    if (valIn) { valIn.value = ""; }
    if (persistCb) { persistCb.checked = false; }
  });
}

export function init(root) {
  const doc = root.ownerDocument || root, win = doc.defaultView;
  if (!win?.fetch) { return; }
  root.querySelectorAll("[data-api-playground]").forEach((box, idx) => {
    if (box.dataset.apiReady) { return; }
    box.dataset.apiReady = "1";
    const d = box.dataset;
    if (box.hasAttribute("data-webmcp") || box.closest?.("[data-webmcp]")) {
      const target = box.querySelector("form") || box;
      target.setAttribute("toolname", "api_request");
      target.setAttribute("tooldescription", "Run HTTPS API request");
    }
    const auth = createSessionAuth(win, d.authScope || `mt-api-auth-${idx}`);
    bindAuthControls(box, auth);
    const runBtn = box.querySelector("[data-api-run]") || box.appendChild(Object.assign(doc.createElement("button"), { type: "button", textContent: d.labelSend || "Send" }));
    const cancelBtn = box.querySelector("[data-api-cancel]") || box.appendChild(Object.assign(doc.createElement("button"), { type: "button", className: "mt-api-cancel", textContent: d.labelCancel || "Cancel" }));
    cancelBtn.hidden = true;
    const methodEl = box.querySelector("[data-api-method]");
    const urlEl = box.querySelector("[data-api-url]");
    const hdrEl = box.querySelector("[data-api-headers]");
    const bodyEl = box.querySelector("[data-api-body]");
    const curlEl = box.querySelector("[data-api-curl]");
    const statusEl = box.querySelector("[data-api-status]") || box.appendChild(Object.assign(doc.createElement("div"), { className: "mt-api-status" }));
    const resHdrEl = box.querySelector("[data-api-res-headers]") || box.appendChild(Object.assign(doc.createElement("ul"), { className: "mt-api-headers" }));
    const outEl = box.querySelector("[data-api-out]") || box.appendChild(Object.assign(doc.createElement("div"), { className: "mt-api-out" }));
    statusEl.setAttribute("role", "status"); statusEl.setAttribute("aria-live", "polite");
    outEl.setAttribute("dir", "ltr");
    let ctrl = null;
    cancelBtn.addEventListener("click", () => ctrl?.abort());

    const buildReq = () => {
      const method = String(methodEl?.value || d.method || "GET").toUpperCase();
      if (!ALLOWED_METHODS.has(method)) { return { error: `Blocked method: ${method}` }; }
      const url = validateApiUrl(urlEl?.value || d.url || "", { sameOrigin: d.sameOrigin === "true", pageOrigin: win.location?.origin || "" });
      if (!url) { return { error: d.labelBlockedUrl || "Blocked URL: requires https:// without userinfo." }; }
      const headers = { ...safeHeaders(hdrEl?.value || d.headers || ""), ...auth.headers() };
      const body = bodyEl ? bodyEl.value : (d.body || "");
      if (body && method !== "GET" && method !== "HEAD" && (d.contentType || headers["Content-Type"] || "").includes("json")) {
        const chk = safeJsonParse(body);
        if (!chk.ok) { return { error: `Invalid JSON body: ${chk.error}` }; }
      }
      return { method, url, headers, body };
    };

    runBtn.addEventListener("click", async () => {
      const req = buildReq();
      if (req.error) { statusEl.textContent = req.error; return; }
      if (curlEl) { curlEl.textContent = formatCurl(req.method, req.url, req.headers, req.body); }
      ctrl = typeof AbortController === "function" ? new AbortController() : null;
      const timer = ctrl ? win.setTimeout(() => ctrl?.abort(), clampNum(d.timeoutMs, 10000, 30000)) : null;
      runBtn.disabled = true; cancelBtn.hidden = false;
      statusEl.textContent = d.labelSending || "Sending…";
      clearEl(outEl); clearEl(resHdrEl);
      try {
        const res = await sendApiRequest(win, { ...req, timeoutMs: d.timeoutMs, maxBytes: d.maxBytes, signal: ctrl?.signal });
        statusEl.textContent = `${res.status} ${res.statusText} (${res.durationMs}ms)${res.truncated ? " [truncated]" : ""}`.trim();
        renderHeaders(doc, resHdrEl, res.headers);
        const parsed = safeJsonParse(res.body);
        if (parsed.ok) { outEl.appendChild(renderJsonTree(doc, parsed.value)); }
        else { const pre = doc.createElement("pre"); pre.textContent = res.body; outEl.appendChild(pre); }
      } catch (err) {
        statusEl.textContent = err?.name === "AbortError" ? (d.labelTimeout || "Request timed out.") : `${d.labelFailed || "Request failed."}: ${err?.message || "network error"}`;
      } finally {
        if (timer != null) { win.clearTimeout(timer); }
        ctrl = null; cancelBtn.hidden = true; runBtn.disabled = false;
      }
    });
  });
}

init(document);
