// DOM-only OpenAPI interactive controls (adr:modootoday/20270102013000). Zero innerHTML, memory-only auth, redacted cURL.
import { formatCurl, validateApiUrl } from "./http-client.js";

const BLOCKED = "Blocked URL: requires https:// without credentials (or same origin)";
const BLOCKED_HDR = /^(?:authorization|host|cookie|origin|referer|content-length|proxy-|sec-)/i;
const WRITE_METHODS = new Set(["POST", "PUT", "PATCH", "QUERY"]);
const mk = (doc, tag, props = {}) => Object.assign(doc.createElement(tag), props);
const parseArr = (raw) => { try { const v = JSON.parse(raw || "[]"); return Array.isArray(v) ? v : []; } catch { return []; } };
const parseObj = (raw) => { try { const v = JSON.parse(raw || "{}"); return v && typeof v === "object" && !Array.isArray(v) ? v : null; } catch { return null; } };
const hasCtrl = (s, noColon = false) => { for (let i = 0; i < s.length; i++) { const c = s.charCodeAt(i); if (c <= 0x1f || c === 0x7f || (noColon && c === 58)) { return true; } } return false; };
const safeHdrName = (n) => Boolean(n && !BLOCKED_HDR.test(n) && !hasCtrl(n, true));

export function redactCurl(method, url, headers, body, authKey, authQueryKey, hasQueryAuth = false) {
  const safe = { ...headers }, tk = authKey ? authKey.toLowerCase() : "";
  for (const k of Object.keys(safe)) {
    const lk = k.toLowerCase();
    if (lk === "authorization" || (tk && lk === tk)) { safe[k] = "<redacted>"; }
  }
  let safeUrl = url;
  if (authQueryKey) {
    try { const u = new URL(url); if (hasQueryAuth || u.searchParams.has(authQueryKey)) { u.searchParams.set(authQueryKey, "<redacted>"); safeUrl = u.href; } } catch { /* keep */ }
  }
  return formatCurl(method, safeUrl, safe, body);
}

function maybeMountAuthBar(doc, box, d, beforeEl) {
  if (box.querySelector("[data-openapi-auth-type]") || !d.auth) { return; }
  const cfg = parseObj(d.auth);
  if (!cfg || !["bearer", "apikey", "apikey-query"].includes(cfg.type)) { return; }
  const bar = mk(doc, "div", { className: "mt-openapi-auth" });
  const sel = mk(doc, "select"); sel.setAttribute("data-openapi-auth-type", ""); sel.setAttribute("aria-label", "Authentication");
  [["none", "No auth"], ["bearer", "Bearer"], ["apikey", "API Key (header)"], ["apikey-query", "API Key (query)"]].forEach(([v, label]) => {
    sel.appendChild(mk(doc, "option", { value: v, textContent: label }));
  });
  sel.value = cfg.type;
  const nameIn = mk(doc, "input", { type: "text", value: String(cfg.name || (cfg.type === "apikey-query" ? "api_key" : "X-API-Key")), autocomplete: "off", hidden: cfg.type === "bearer" });
  nameIn.setAttribute("data-openapi-auth-name", ""); nameIn.setAttribute("aria-label", "Auth key name");
  const valIn = mk(doc, "input", { type: "password", value: "", placeholder: cfg.type === "bearer" ? "Token" : "Key", autocomplete: "off" });
  valIn.setAttribute("data-openapi-auth-value", ""); valIn.setAttribute("aria-label", "Auth credential");
  const clr = mk(doc, "button", { type: "button", textContent: "Clear" }); clr.setAttribute("data-openapi-auth-clear", "");
  sel.addEventListener("change", () => { nameIn.hidden = sel.value === "bearer" || sel.value === "none"; });
  bar.append(sel, nameIn, valIn, clr);
  box.insertBefore(bar, beforeEl);
}

export function bindAuth(box, auth) {
  const typeSel = box.querySelector("[data-openapi-auth-type]"), nameIn = box.querySelector("[data-openapi-auth-name]");
  const valIn = box.querySelector("[data-openapi-auth-value]"), clearBtn = box.querySelector("[data-openapi-auth-clear]");
  if (!typeSel && !valIn) { return () => ({ hdr: "", query: "" }); }
  const keyName = () => String(nameIn?.value || "").trim() || (typeSel?.value === "apikey-query" ? "api_key" : "X-API-Key");
  const sync = () => {
    const type = typeSel?.value || "none";
    if (type === "none") { auth.clear(); if (valIn) { valIn.value = ""; } return; }
    auth.set({ type, headerName: keyName(), value: valIn?.value || "", persistSession: false });
  };
  typeSel?.addEventListener("change", sync); nameIn?.addEventListener("input", sync); valIn?.addEventListener("input", sync);
  clearBtn?.addEventListener("click", () => { auth.clear(); if (typeSel) { typeSel.value = "none"; } if (nameIn) { nameIn.hidden = true; } if (valIn) { valIn.value = ""; } });
  sync();
  return () => {
    const st = auth.get();
    return { hdr: st.type === "bearer" ? "Authorization" : (st.type === "apikey" ? (st.headerName || "X-API-Key") : ""),
             query: st.type === "apikey-query" ? keyName() : "" };
  };
}

export function mountControls(doc, box, d, btn, out, pageOrigin) {
  const opts = { sameOrigin: d.sameOrigin === "true" || d.sameOrigin === "", pageOrigin };
  const anchor = btn.parentNode === box ? btn : out;
  if (d.summary && !box.querySelector("[data-openapi-summary]")) {
    const head = mk(doc, "div", { className: "mt-openapi-head", textContent: `${String(d.method || "GET").toUpperCase()} — ${d.summary}` });
    head.setAttribute("data-openapi-summary", ""); box.insertBefore(head, box.firstChild);
  }
  const servers = parseArr(d.servers).filter((s) => typeof s === "string" && validateApiUrl(s, opts));
  let serverSel = box.querySelector("[data-openapi-server]");
  if (!serverSel && servers.length >= 2) {
    serverSel = mk(doc, "select", { className: "mt-openapi-server" });
    serverSel.setAttribute("data-openapi-server", ""); serverSel.setAttribute("aria-label", d.labelServer || "Server");
    servers.forEach((s) => serverSel.appendChild(mk(doc, "option", { value: s, textContent: s })));
    box.insertBefore(serverSel, anchor);
  }
  const paramInputs = [], params = parseArr(d.params).filter((p) => p && typeof p.name === "string" && p.name && (p.in === "path" || p.in === "query" || (p.in === "header" && safeHdrName(p.name))));
  if (params.length && !box.querySelector("[data-openapi-params]")) {
    const wrap = mk(doc, "div", { className: "mt-openapi-params" }); wrap.setAttribute("data-openapi-params", "");
    for (const p of params) {
      const lbl = mk(doc, "label", { className: "mt-openapi-param", textContent: `${p.name} (${p.in})${p.required ? " *" : ""}` });
      const inp = mk(doc, "input", { type: "text", value: p.example != null ? String(p.example) : "", autocomplete: "off" });
      inp.setAttribute("data-openapi-param-name", p.name); inp.setAttribute("data-openapi-param-in", p.in);
      lbl.appendChild(inp); wrap.appendChild(lbl); paramInputs.push({ name: p.name, in: p.in, required: Boolean(p.required), input: inp });
    }
    box.insertBefore(wrap, anchor);
  }
  maybeMountAuthBar(doc, box, d, anchor);
  let bodyInput = box.querySelector("[data-openapi-body]");
  if (!bodyInput && d.body != null && d.body !== "" && WRITE_METHODS.has(String(d.method || "GET").toUpperCase())) {
    bodyInput = mk(doc, "textarea", { className: "mt-openapi-body", value: String(d.body), rows: 4 });
    bodyInput.setAttribute("data-openapi-body", ""); bodyInput.setAttribute("aria-label", "Request body");
    box.insertBefore(bodyInput, anchor);
  }
  const metaEl = box.querySelector("[data-openapi-meta]") || box.insertBefore(mk(doc, "span", { className: "mt-openapi-meta" }), out);
  metaEl.setAttribute("data-openapi-meta", "");
  const copyBtn = box.querySelector("[data-openapi-copy]") || box.insertBefore(mk(doc, "button", { type: "button", textContent: d.labelCopy || "Copy response", hidden: true }), out);
  copyBtn.setAttribute("data-openapi-copy", "");
  const curlEl = box.querySelector("[data-openapi-curl]");
  const tabs = mk(doc, "div", { className: "mt-openapi-tabs", hidden: true });
  const bodyTab = mk(doc, "button", { type: "button", textContent: d.labelBody || "Body" });
  const hdrTab = mk(doc, "button", { type: "button", textContent: d.labelHeaders || "Headers" });
  bodyTab.setAttribute("data-openapi-tab", "body"); bodyTab.setAttribute("aria-pressed", "true");
  hdrTab.setAttribute("data-openapi-tab", "headers"); hdrTab.setAttribute("aria-pressed", "false");
  tabs.append(bodyTab, hdrTab);
  const hdrList = mk(doc, "ul", { className: "mt-openapi-res-headers", hidden: true }); hdrList.setAttribute("data-openapi-res-headers", "");
  box.insertBefore(tabs, out); out.after ? out.after(hdrList) : box.appendChild(hdrList);
  return { serverSel, paramInputs, bodyInput, metaEl, copyBtn, curlEl, tabs, bodyTab, hdrTab, hdrList, opts };
}

export function resolveRequest(d, ui, st, authQueryName) {
  let raw = d.url || "";
  if (ui.serverSel?.value) {
    const base = ui.serverSel.value.replace(/\/+$/, "");
    if (d.pathTemplate) { raw = base + (d.pathTemplate.startsWith("/") ? d.pathTemplate : `/${d.pathTemplate}`); }
    else { try { const prev = new URL(raw); raw = base + prev.pathname + prev.search; } catch { raw = base; } }
  }
  const extraHeaders = {};
  for (const p of ui.paramInputs) {
    const val = String(p.input.value || "");
    if (p.required && !val) { return { error: `Missing required ${p.in} parameter: ${p.name}` }; }
    if (p.in === "path" && val) {
      raw = raw.split(`{${p.name}}`).join(val === "." || val === ".." ? val.replace(/\./g, "%2E") : encodeURIComponent(val).replace(/(^|%2F)(\.\.?)(?=%2F|$)/gi, (_, s, q) => `${s}${q.replace(/\./g, "%2E")}`));
    } else if (p.in === "header" && val && safeHdrName(p.name) && !hasCtrl(val)) {
      extraHeaders[p.name] = val;
    }
  }
  const baseValid = validateApiUrl(raw, ui.opts);
  if (!baseValid) { return { error: BLOCKED }; }
  const u = new URL(baseValid);
  for (const p of ui.paramInputs) {
    if (p.in !== "query") { continue; }
    const val = String(p.input.value || "");
    if (val) { u.searchParams.set(p.name, val); }
  }
  const curlUrl = validateApiUrl(u.href, ui.opts);
  if (!curlUrl) { return { error: BLOCKED }; }
  let reqUrl = curlUrl;
  if (st.type === "apikey-query" && st.value) {
    const qu = new URL(curlUrl); qu.searchParams.set(authQueryName || "api_key", st.value);
    if (!(reqUrl = validateApiUrl(qu.href, ui.opts))) { return { error: BLOCKED }; }
  }
  return { curlUrl, reqUrl, extraHeaders };
}
