// Opt-in GraphQL query try-it helper (adr:modootoday/20261225014504). HTTPS-only POST JSON, Abort, DOM-only tree.
import { clampNum, sendApiRequest, validateApiUrl } from "./http-client.js";
import { renderJsonTree, safeJsonParse } from "./json-tree.js";
import { createSessionAuth } from "./session-auth.js";

const clearEl = (el) => { while (el.firstChild) { el.removeChild(el.firstChild); } };

export function buildGraphQLPayload(query, variablesRaw = "", labels = {}) {
  const q = String(query || "").trim();
  if (!q) { return { error: labels.queryRequired || "Query is required." }; }
  if (!variablesRaw || !String(variablesRaw).trim()) { return { body: JSON.stringify({ query: q }) }; }
  const parsed = safeJsonParse(String(variablesRaw));
  if (!parsed.ok || !parsed.value || typeof parsed.value !== "object" || Array.isArray(parsed.value)) {
    return { error: `Invalid variables JSON: ${parsed.error || "expected object"}` };
  }
  return { body: JSON.stringify({ query: q, variables: parsed.value }) };
}

export function init(root) {
  const doc = root.ownerDocument || root, win = doc.defaultView;
  if (!win?.fetch) { return; }
  root.querySelectorAll("[data-graphql-try]").forEach((box, idx) => {
    if (box.dataset.graphqlReady) { return; }
    box.dataset.graphqlReady = "1";
    const d = box.dataset;
    const auth = createSessionAuth(win, d.authScope || `mt-gql-auth-${idx}`);
    const valIn = box.querySelector("[data-graphql-token]");
    const persistCb = box.querySelector("[data-graphql-persist]");
    const restored = auth.loadFromSession();
    if (restored.persistSession && restored.type === "bearer") {
      if (valIn) { valIn.value = restored.value; }
      if (persistCb) { persistCb.checked = true; }
    }
    const syncAuth = () => {
      const v = valIn?.value || "";
      if (!v) { auth.clear(); } else { auth.set({ type: "bearer", value: v, persistSession: Boolean(persistCb?.checked) }); }
    };
    valIn?.addEventListener("input", syncAuth);
    persistCb?.addEventListener("change", syncAuth);
    const btn = box.querySelector("[data-graphql-run]") || box.appendChild(Object.assign(doc.createElement("button"), { type: "button", textContent: d.labelExecute || "Execute" }));
    const cancelBtn = box.querySelector("[data-graphql-cancel]") || box.appendChild(Object.assign(doc.createElement("button"), { type: "button", className: "mt-api-cancel", textContent: d.labelCancel || "Cancel" }));
    cancelBtn.hidden = true;
    const queryEl = box.querySelector("[data-graphql-query]");
    const varsEl = box.querySelector("[data-graphql-variables]");
    const statusEl = box.querySelector("[data-graphql-status]") || box.appendChild(Object.assign(doc.createElement("div"), { className: "mt-graphql-status" }));
    const outEl = box.querySelector("[data-graphql-out]") || box.appendChild(Object.assign(doc.createElement("div"), { className: "mt-graphql-out" }));
    statusEl.setAttribute("role", "status"); statusEl.setAttribute("aria-live", "polite");
    outEl.setAttribute("dir", "ltr");
    let ctrl = null, cancelled = false;
    cancelBtn.addEventListener("click", () => { cancelled = true; ctrl?.abort(); });

    btn.addEventListener("click", async () => {
      const url = validateApiUrl(d.endpoint || d.url || "", { sameOrigin: d.sameOrigin === "true", pageOrigin: win.location?.origin || "" });
      if (!url) { statusEl.textContent = d.labelBlockedUrl || "Blocked URL: requires https:// without userinfo."; return; }
      const built = buildGraphQLPayload(queryEl?.value || d.query || "", varsEl?.value || d.variables || "", { queryRequired: d.labelQueryRequired });
      if (built.error) { statusEl.textContent = built.error; return; }
      ctrl = typeof AbortController === "function" ? new AbortController() : null;
      cancelled = false;
      const timer = ctrl ? win.setTimeout(() => ctrl?.abort(), clampNum(d.timeoutMs, 10000, 30000)) : null;
      btn.disabled = true; cancelBtn.hidden = false;
      statusEl.textContent = d.labelExecuting || "Executing…";
      clearEl(outEl);
      try {
        const res = await sendApiRequest(win, {
          method: "POST", url,
          headers: { "Content-Type": "application/json", Accept: "application/json", ...auth.headers() },
          body: built.body, timeoutMs: d.timeoutMs, maxBytes: d.maxBytes, signal: ctrl?.signal,
        });
        statusEl.textContent = `${res.status} ${res.statusText} (${res.durationMs}ms)${res.truncated ? " [truncated]" : ""}`.trim();
        const parsed = safeJsonParse(res.body);
        if (parsed.ok) { outEl.appendChild(renderJsonTree(doc, parsed.value)); }
        else { const pre = doc.createElement("pre"); pre.textContent = res.body; outEl.appendChild(pre); }
      } catch (err) {
        statusEl.textContent = err?.name === "AbortError" ? (cancelled ? (d.labelCancelled || "Request cancelled.") : (d.labelTimeout || "Request timed out.")) : `${d.labelFailed || "Request failed."}: ${err?.message || "network error"}`;
      } finally {
        if (timer != null) { win.clearTimeout(timer); }
        ctrl = null; cancelBtn.hidden = true; btn.disabled = false;
      }
    });
  });
}

init(document);
