// Opt-in click-to-run OpenAPI v2 facade (adr:modootoday/20261231050002). DOM-only, zero innerHTML, memory-only auth.
import { ALLOWED_METHODS, clampNum, formatCurl, sendApiRequest, validateApiUrl } from "../api/http-client.js";
import { renderJsonTree, safeJsonParse } from "../api/json-tree.js";
import { createSessionAuth } from "../api/session-auth.js";

export const validateTarget = validateApiUrl;
const BLOCKED = "Blocked URL: requires https:// without credentials (or same origin)";
const parseArr = (raw) => { try { const v = JSON.parse(raw || "[]"); return Array.isArray(v) ? v : []; } catch { return []; } };
const mk = (doc, tag, props = {}) => Object.assign(doc.createElement(tag), props);

function redactCurl(method, url, headers, body, authKey) {
  const safe = { ...headers }, tk = authKey ? authKey.toLowerCase() : "";
  for (const k of Object.keys(safe)) {
    const lk = k.toLowerCase();
    if (lk === "authorization" || (tk && lk === tk)) { safe[k] = "<redacted>"; }
  }
  return formatCurl(method, url, safe, body);
}

function bindAuth(box, auth) {
  const typeSel = box.querySelector("[data-openapi-auth-type]"), nameIn = box.querySelector("[data-openapi-auth-name]");
  const valIn = box.querySelector("[data-openapi-auth-value]"), clearBtn = box.querySelector("[data-openapi-auth-clear]");
  if (!typeSel && !valIn) { return () => ""; }
  const sync = () => {
    const type = typeSel?.value || "none";
    if (type === "none") { auth.clear(); if (valIn) { valIn.value = ""; } return; }
    auth.set({ type, headerName: nameIn?.value || "X-API-Key", value: valIn?.value || "", persistSession: false });
  };
  typeSel?.addEventListener("change", sync);
  nameIn?.addEventListener("input", sync);
  valIn?.addEventListener("input", sync);
  clearBtn?.addEventListener("click", () => { auth.clear(); if (typeSel) { typeSel.value = "none"; } if (valIn) { valIn.value = ""; } });
  return () => { const st = auth.get(); return st.type === "bearer" ? "Authorization" : (st.type === "apikey" ? (st.headerName || "X-API-Key") : ""); };
}

function mountControls(doc, box, d, out, pageOrigin) {
  const opts = { sameOrigin: d.sameOrigin === "true" || d.sameOrigin === "", pageOrigin };
  const servers = parseArr(d.servers).filter((s) => typeof s === "string" && validateTarget(s, opts));
  let serverSel = box.querySelector("[data-openapi-server]");
  if (!serverSel && servers.length >= 2) {
    serverSel = mk(doc, "select", { className: "mt-openapi-server" });
    serverSel.setAttribute("data-openapi-server", ""); serverSel.setAttribute("aria-label", d.labelServer || "Server");
    servers.forEach((s) => serverSel.appendChild(mk(doc, "option", { value: s, textContent: s })));
    box.insertBefore(serverSel, box.firstChild);
  }
  const paramInputs = [], params = parseArr(d.params).filter((p) => p && typeof p.name === "string" && p.name && (p.in === "path" || p.in === "query"));
  if (params.length && !box.querySelector("[data-openapi-params]")) {
    const wrap = mk(doc, "div", { className: "mt-openapi-params" }); wrap.setAttribute("data-openapi-params", "");
    for (const p of params) {
      const lbl = mk(doc, "label", { className: "mt-openapi-param", textContent: `${p.name} (${p.in})${p.required ? " *" : ""}` });
      const inp = mk(doc, "input", { type: "text", value: p.example != null ? String(p.example) : "" });
      inp.setAttribute("data-openapi-param-name", p.name); inp.setAttribute("data-openapi-param-in", p.in);
      lbl.appendChild(inp); wrap.appendChild(lbl); paramInputs.push({ name: p.name, in: p.in, required: Boolean(p.required), input: inp });
    }
    box.insertBefore(wrap, out);
  }
  const tabs = mk(doc, "div", { className: "mt-openapi-tabs", hidden: true });
  const bodyTab = mk(doc, "button", { type: "button", textContent: d.labelBody || "Body" }), hdrTab = mk(doc, "button", { type: "button", textContent: d.labelHeaders || "Headers" });
  bodyTab.setAttribute("data-openapi-tab", "body"); bodyTab.setAttribute("aria-pressed", "true");
  hdrTab.setAttribute("data-openapi-tab", "headers"); hdrTab.setAttribute("aria-pressed", "false");
  tabs.append(bodyTab, hdrTab);
  const hdrList = mk(doc, "ul", { className: "mt-openapi-res-headers", hidden: true }); hdrList.setAttribute("data-openapi-res-headers", "");
  box.insertBefore(tabs, out); out.after ? out.after(hdrList) : box.appendChild(hdrList);
  return { serverSel, paramInputs, tabs, bodyTab, hdrTab, hdrList, opts };
}

function resolveUrl(d, ui, st) {
  let raw = d.url || "";
  if (ui.serverSel?.value) {
    const base = ui.serverSel.value.replace(/\/+$/, "");
    if (d.pathTemplate) { raw = base + (d.pathTemplate.startsWith("/") ? d.pathTemplate : `/${d.pathTemplate}`); }
    else { try { const prev = new URL(raw); raw = base + prev.pathname + prev.search; } catch { raw = base; } }
  }
  for (const p of ui.paramInputs) {
    if (p.in !== "path") { continue; }
    const val = String(p.input.value || "");
    if (p.required && !val) { return { error: `Missing required path parameter: ${p.name}` }; }
    if (val) { raw = raw.split(`{${p.name}}`).join(val === "." || val === ".." ? val.replace(/\./g, "%2E") : encodeURIComponent(val).replace(/(^|%2F)(\.\.?)(?=%2F|$)/gi, (_, s, q) => `${s}${q.replace(/\./g, "%2E")}`)); }
  }
  const baseValid = validateTarget(raw, ui.opts);
  if (!baseValid) { return { error: BLOCKED }; }
  const u = new URL(baseValid);
  for (const p of ui.paramInputs) {
    if (p.in !== "query") { continue; }
    const val = String(p.input.value || "");
    if (p.required && !val) { return { error: `Missing required query parameter: ${p.name}` }; }
    if (val) { u.searchParams.set(p.name, val); }
  }
  const curlUrl = validateTarget(u.href, ui.opts); if (!curlUrl) { return { error: BLOCKED }; }
  let reqUrl = curlUrl;
  if (st.type === "apikey-query" && st.value) {
    const qu = new URL(curlUrl); qu.searchParams.set(ui.authName || "api_key", st.value);
    if (!(reqUrl = validateTarget(qu.href, ui.opts))) { return { error: BLOCKED }; }
  }
  return { curlUrl, reqUrl };
}

export function init(root) {
  const doc = root.ownerDocument || root, win = doc.defaultView;
  if (!win?.fetch) { return; }
  root.querySelectorAll("[data-openapi-try]").forEach((box, idx) => {
    if (box.dataset.openapiReady) { return; }
    box.dataset.openapiReady = "1";
    const d = box.dataset, auth = createSessionAuth(win, d.authScope || `mt-openapi-auth-${idx}`), authKey = bindAuth(box, auth);
    const btn = box.querySelector("[data-openapi-run]") || box.appendChild(mk(doc, "button", { type: "button", textContent: d.labelRun || "Run" }));
    const cancelBtn = box.querySelector("[data-openapi-cancel]") || box.appendChild(mk(doc, "button", { type: "button", className: "mt-api-cancel", textContent: d.labelCancel || "Cancel" }));
    cancelBtn.hidden = true;
    const copyBtn = box.querySelector("[data-openapi-copy]"), metaEl = box.querySelector("[data-openapi-meta]"), curlEl = box.querySelector("[data-openapi-curl]");
    const out = box.querySelector("[data-openapi-out]") || box.appendChild(mk(doc, "pre", { className: "mt-openapi-out" }));
    out.setAttribute("aria-live", "polite"); out.setAttribute("dir", "ltr");
    const ui = mountControls(doc, box, d, out, win.location?.origin || "");
    let lastBody = "", lastHeaders = {}, activeCtrl = null, cancelled = false;
    const showTab = (which) => {
      const isHdr = which === "headers";
      ui.bodyTab.setAttribute("aria-pressed", String(!isHdr)); ui.hdrTab.setAttribute("aria-pressed", String(isHdr));
      out.hidden = isHdr; ui.hdrList.hidden = !isHdr;
      if (isHdr) { ui.hdrList.textContent = ""; Object.entries(lastHeaders).forEach(([k, v]) => ui.hdrList.appendChild(mk(doc, "li", { textContent: `${k}: ${v}` }))); }
    };
    ui.bodyTab.addEventListener("click", () => showTab("body")); ui.hdrTab.addEventListener("click", () => showTab("headers"));
    cancelBtn.addEventListener("click", () => { cancelled = true; activeCtrl?.abort(); });
    copyBtn?.addEventListener("click", () => { if (lastBody) { win.navigator?.clipboard?.writeText?.(lastBody).catch?.(() => {}); } });
    btn.addEventListener("click", async () => {
      const method = String(d.method || "GET").toUpperCase();
      if (!ALLOWED_METHODS.has(method)) { out.textContent = `Blocked method: ${method}`; return; }
      ui.authName = box.querySelector("[data-openapi-auth-name]")?.value || "api_key";
      const resolved = resolveUrl(d, ui, auth.get());
      if (resolved.error) { out.textContent = resolved.error; return; }
      const hdrs = { ...(() => { try { return JSON.parse(d.headers || "{}"); } catch { return {}; } })(), ...auth.headers() };
      if (curlEl) { curlEl.textContent = redactCurl(method, resolved.curlUrl, hdrs, d.body || "", authKey()); }
      const ctrl = typeof AbortController === "function" ? new AbortController() : null;
      const timer = ctrl ? win.setTimeout(() => ctrl.abort(), clampNum(d.timeoutMs, 10000, 30000)) : null;
      activeCtrl = ctrl; cancelled = false; btn.disabled = true; cancelBtn.hidden = false; out.textContent = "Running…"; showTab("body");
      try {
        const res = await sendApiRequest(win, { method, url: resolved.reqUrl, headers: hdrs, body: d.body || "", timeoutMs: d.timeoutMs, maxBytes: d.maxBytes, signal: ctrl?.signal });
        lastBody = res.body; lastHeaders = res.headersMap && typeof res.headersMap === "object" ? res.headersMap : {}; ui.tabs.hidden = false;
        const size = res.body.length, head = `${res.status} ${res.statusText || ""}`.trim(), tag = res.truncated ? " [truncated]" : "";
        if (metaEl) { metaEl.textContent = `${head} · ${res.durationMs}ms · ${size} B${tag}`; metaEl.dataset.statusClass = res.status >= 500 ? "5xx" : res.status >= 400 ? "4xx" : "2xx"; }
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
