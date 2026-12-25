// Opt-in API Playground v2 (adr:modootoday/20261225014504). DOM-only JSON tree, session auth, cURL, zero initial network.
import { ALLOWED_METHODS, formatCurl, safeHeaders, sendApiRequest, validateApiUrl } from "./http-client.js";
import { renderJsonTree, safeJsonParse } from "./json-tree.js";
import { createSessionAuth } from "./session-auth.js";

function clearEl(el) {
  while (el.firstChild) { el.removeChild(el.firstChild); }
}

function renderHeaders(doc, listEl, pairs) {
  clearEl(listEl);
  for (const [k, v] of pairs) {
    const li = doc.createElement("li");
    li.textContent = `${k}: ${v}`;
    listEl.appendChild(li);
  }
}

function bindAuthControls(box, auth) {
  const typeSel = box.querySelector("[data-api-auth-type]");
  const nameIn = box.querySelector("[data-api-auth-header]");
  const valIn = box.querySelector("[data-api-auth-value]");
  const persistCb = box.querySelector("[data-api-auth-persist]");
  const clearBtn = box.querySelector("[data-api-auth-clear]");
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
    if (box.hasAttribute("data-webmcp") || doc.querySelector("[data-webmcp]")) {
      const target = box.querySelector("form") || box;
      target.setAttribute("toolname", "api_request");
      target.setAttribute("tooldescription", "Run HTTPS API request");
    }
    const auth = createSessionAuth(win, box.dataset.authScope || `mt-api-auth-${idx}`);
    bindAuthControls(box, auth);
    const runBtn = box.querySelector("[data-api-run]") || box.appendChild(Object.assign(doc.createElement("button"), { type: "button", textContent: "Send" }));
    const methodEl = box.querySelector("[data-api-method]");
    const urlEl = box.querySelector("[data-api-url]");
    const hdrEl = box.querySelector("[data-api-headers]");
    const bodyEl = box.querySelector("[data-api-body]");
    const curlEl = box.querySelector("[data-api-curl]");
    const statusEl = box.querySelector("[data-api-status]") || box.appendChild(Object.assign(doc.createElement("div"), { className: "mt-api-status" }));
    const resHdrEl = box.querySelector("[data-api-res-headers]") || box.appendChild(Object.assign(doc.createElement("ul"), { className: "mt-api-headers" }));
    const outEl = box.querySelector("[data-api-out]") || box.appendChild(Object.assign(doc.createElement("div"), { className: "mt-api-out" }));
    statusEl.setAttribute("role", "status");
    statusEl.setAttribute("aria-live", "polite");

    const buildReq = () => {
      const method = String(methodEl?.value || box.dataset.method || "GET").toUpperCase();
      if (!ALLOWED_METHODS.has(method)) { return { error: `Blocked method: ${method}` }; }
      const rawUrl = urlEl?.value || box.dataset.url || "";
      const url = validateApiUrl(rawUrl, { sameOrigin: box.dataset.sameOrigin === "true", pageOrigin: win.location?.origin || "" });
      if (!url) { return { error: "Blocked URL: requires https:// without userinfo." }; }
      const headers = { ...safeHeaders(hdrEl?.value || box.dataset.headers || ""), ...auth.headers() };
      const body = bodyEl ? bodyEl.value : (box.dataset.body || "");
      if (body && method !== "GET" && method !== "HEAD" && (box.dataset.contentType || headers["Content-Type"] || "").includes("json")) {
        const chk = safeJsonParse(body);
        if (!chk.ok) { return { error: `Invalid JSON body: ${chk.error}` }; }
      }
      return { method, url, headers, body };
    };

    runBtn.addEventListener("click", async () => {
      const req = buildReq();
      if (req.error) { statusEl.textContent = req.error; return; }
      if (curlEl) { curlEl.textContent = formatCurl(req.method, req.url, req.headers, req.body); }
      runBtn.disabled = true;
      statusEl.textContent = "Sending…";
      clearEl(outEl);
      clearEl(resHdrEl);
      try {
        const res = await sendApiRequest(win, { ...req, timeoutMs: box.dataset.timeoutMs, maxBytes: box.dataset.maxBytes });
        statusEl.textContent = `${res.status} ${res.statusText} (${res.durationMs}ms)${res.truncated ? " [truncated]" : ""}`.trim();
        renderHeaders(doc, resHdrEl, res.headers);
        const parsed = safeJsonParse(res.body);
        if (parsed.ok) { outEl.appendChild(renderJsonTree(doc, parsed.value)); }
        else { const pre = doc.createElement("pre"); pre.textContent = res.body; outEl.appendChild(pre); }
      } catch (err) {
        statusEl.textContent = err?.name === "AbortError" ? "Request timed out." : `Request failed: ${err?.message || "network error"}`;
      } finally {
        runBtn.disabled = false;
      }
    });
  });
}

init(document);
