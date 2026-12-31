// Opt-in click-to-run OpenAPI v2 facade (adr:modootoday/20261231050002).
// Reuses api/{http-client,json-tree,session-auth}.js; memory-only auth, latency/size metrics, DOM-only JSON tree.
import { ALLOWED_METHODS, formatCurl, sendApiRequest, validateApiUrl } from "../api/http-client.js";
import { renderJsonTree, safeJsonParse } from "../api/json-tree.js";
import { createSessionAuth } from "../api/session-auth.js";

export const validateTarget = validateApiUrl;

function redactCurl(method, url, headers, body, authKey) {
  const safe = { ...headers };
  const targetKey = authKey ? authKey.toLowerCase() : "";
  for (const k of Object.keys(safe)) {
    const lk = k.toLowerCase();
    if (lk === "authorization" || (targetKey && lk === targetKey)) { safe[k] = "<redacted>"; }
  }
  return formatCurl(method, url, safe, body);
}

function bindAuth(box, auth) {
  const typeSel = box.querySelector("[data-openapi-auth-type]");
  const nameIn = box.querySelector("[data-openapi-auth-name]");
  const valIn = box.querySelector("[data-openapi-auth-value]");
  const clearBtn = box.querySelector("[data-openapi-auth-clear]");
  if (!typeSel && !valIn) { return () => ""; }
  const sync = () => {
    const type = typeSel?.value || "none";
    if (type === "none") { auth.clear(); if (valIn) { valIn.value = ""; } return; }
    auth.set({ type, headerName: nameIn?.value || "X-API-Key", value: valIn?.value || "", persistSession: false });
  };
  typeSel?.addEventListener("change", sync);
  nameIn?.addEventListener("input", sync);
  valIn?.addEventListener("input", sync);
  clearBtn?.addEventListener("click", () => {
    auth.clear();
    if (typeSel) { typeSel.value = "none"; }
    if (valIn) { valIn.value = ""; }
  });
  return () => {
    const st = auth.get();
    if (st.type === "bearer") { return "Authorization"; }
    if (st.type === "apikey") { return st.headerName || "X-API-Key"; }
    return "";
  };
}

export function init(root) {
  const doc = root.ownerDocument || root, win = doc.defaultView;
  if (!win?.fetch) { return; }
  root.querySelectorAll("[data-openapi-try]").forEach((box, idx) => {
    if (box.dataset.openapiReady) { return; }
    box.dataset.openapiReady = "1";
    const d = box.dataset;
    const auth = createSessionAuth(win, d.authScope || `mt-openapi-auth-${idx}`);
    const authKey = bindAuth(box, auth);
    const btn = box.querySelector("[data-openapi-run]") || box.appendChild(Object.assign(doc.createElement("button"), { type: "button", textContent: d.labelRun || "Run" }));
    const cancelBtn = box.querySelector("[data-openapi-cancel]") || box.appendChild(Object.assign(doc.createElement("button"), { type: "button", className: "mt-api-cancel", textContent: d.labelCancel || "Cancel" }));
    cancelBtn.hidden = true;
    const copyBtn = box.querySelector("[data-openapi-copy]");
    const metaEl = box.querySelector("[data-openapi-meta]");
    const curlEl = box.querySelector("[data-openapi-curl]");
    const out = box.querySelector("[data-openapi-out]") || box.appendChild(Object.assign(doc.createElement("pre"), { className: "mt-openapi-out" }));
    out.setAttribute("aria-live", "polite"); out.setAttribute("dir", "ltr");
    let lastBody = "", activeCtrl = null, cancelled = false;
    cancelBtn.addEventListener("click", () => { cancelled = true; activeCtrl?.abort(); });
    copyBtn?.addEventListener("click", () => { if (lastBody) { win.navigator?.clipboard?.writeText?.(lastBody).catch?.(() => {}); } });

    btn.addEventListener("click", async () => {
      const method = String(d.method || "GET").toUpperCase();
      if (!ALLOWED_METHODS.has(method)) { out.textContent = `Blocked method: ${method}`; return; }
      const target = validateTarget(d.url || "", {
        sameOrigin: d.sameOrigin === "true" || d.sameOrigin === "",
        pageOrigin: win.location?.origin || "",
      });
      if (!target) { out.textContent = "Blocked URL: requires https:// without credentials (or same origin)"; return; }
      const hdrs = { ...(() => { try { return JSON.parse(d.headers || "{}"); } catch { return {}; } })(), ...auth.headers() };
      const st = auth.get();
      let reqUrl = target;
      if (st.type === "apikey-query" && st.value) {
        const u = new URL(target);
        u.searchParams.set(box.querySelector("[data-openapi-auth-name]")?.value || "api_key", st.value);
        reqUrl = u.href;
      }
      if (curlEl) { curlEl.textContent = redactCurl(method, target, hdrs, d.body || "", authKey()); }
      const ctrl = typeof AbortController === "function" ? new AbortController() : null;
      activeCtrl = ctrl; cancelled = false;
      btn.disabled = true; cancelBtn.hidden = false; out.textContent = "Running…";
      try {
        const res = await sendApiRequest(win, { method, url: reqUrl, headers: hdrs, body: d.body || "", timeoutMs: d.timeoutMs, maxBytes: d.maxBytes, signal: ctrl?.signal });
        lastBody = res.body;
        const size = res.body.length;
        const head = `${res.status} ${res.statusText || ""}`.trim();
        const tag = res.truncated ? " [truncated]" : "";
        if (metaEl) {
          metaEl.textContent = `${head} · ${res.durationMs}ms · ${size} B${tag}`;
          metaEl.dataset.statusClass = res.status >= 500 ? "5xx" : res.status >= 400 ? "4xx" : "2xx";
        }
        const parsed = !res.truncated && res.contentType.includes("json") ? safeJsonParse(res.body) : { ok: false };
        out.textContent = "";
        if (parsed.ok) {
          const summary = doc.createElement("div");
          summary.textContent = `${head} · ${res.durationMs}ms · ${size} B`;
          out.append(summary, renderJsonTree(doc, parsed.value));
        } else {
          const ct = res.contentType ? `\ncontent-type: ${res.contentType}` : "";
          out.textContent = `${head}${ct}\n\n${res.body}${tag ? `\n${tag.trim()}` : ""}`;
        }
      } catch (err) {
        out.textContent = err?.name === "AbortError" ? (cancelled ? "Request cancelled" : "Request timed out") : `Request failed: ${err?.message || "network error"}`;
      } finally {
        activeCtrl = null; cancelBtn.hidden = true; btn.disabled = false;
      }
    });
  });
}

if (typeof document !== "undefined") { init(document); }
