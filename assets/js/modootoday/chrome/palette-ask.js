// Lazy-loaded Ask AI tab inside Cmd/Ctrl+K command palette (adr:modootoday/20261231050003).
// Mounted ONLY when data-mt-ask-palette is present on .mt-search; zero HTML sinks, textContent only.
import { buildAskPayload, validateCitationUrl, validateEndpoint } from "../ai/ask.js";
import { readAskStream } from "../ai/stream.js";

function allowedOrigins(raw) {
  if (!raw) { return []; }
  try {
    const arr = JSON.parse(raw);
    return Array.isArray(arr) ? arr.filter((s) => typeof s === "string" && s.startsWith("https://")).map((s) => { try { return new URL(s).origin; } catch { return ""; } }).filter(Boolean) : [];
  } catch { return []; }
}

function isAllowedCitation(raw, pageOrigin, origins) {
  const safe = validateCitationUrl(raw, pageOrigin);
  if (!safe) { return null; }
  if (!safe.external || !origins.length) { return safe; }
  try {
    const u = new URL(safe.href);
    return origins.includes(u.origin) ? safe : null;
  } catch { return null; }
}

export function mountPaletteAsk(doc, panel, box, input) {
  if (!panel || panel.querySelector(".mt-palette-ask")) { return null; }
  const win = doc.defaultView, d = box.dataset;
  const el = (t, c, txt) => {
    const n = doc.createElement(t);
    if (c) { n.className = c; }
    if (txt != null) { n.textContent = txt; }
    return n;
  };
  const wrap = el("div", "mt-palette-ask");
  wrap.setAttribute("role", "tabpanel");
  wrap.hidden = true;
  const askBtn = el("button", "mt-palette-ask-btn", d.labelAsk || "Ask AI");
  askBtn.type = "button";
  const cancelBtn = el("button", "mt-palette-ask-cancel", d.labelCancel || "Cancel");
  cancelBtn.type = "button"; cancelBtn.hidden = true;
  const status = el("div", "mt-palette-ask-status");
  status.setAttribute("role", "status"); status.setAttribute("aria-live", "polite");
  const answer = el("div", "mt-palette-ask-answer");
  const cites = el("ul", "mt-palette-ask-cites");
  const bar = el("div", "mt-palette-ask-bar");
  bar.append(askBtn, cancelBtn);
  wrap.append(bar, status, answer, cites);
  panel.append(wrap);

  let activeCtrl = null, cancelled = false;
  const origins = allowedOrigins(d.askAllowOrigins);
  const renderCites = (items, pageOrigin) => {
    cites.textContent = "";
    for (const item of Array.isArray(items) ? items.slice(0, 10) : []) {
      const safe = isAllowedCitation(item?.url || "", pageOrigin, origins);
      if (!safe) { continue; }
      const li = el("li"), a = el("a", "", String(item?.title || safe.href));
      a.setAttribute("href", safe.href);
      if (safe.external) { a.setAttribute("rel", "noopener noreferrer"); }
      li.append(a); cites.append(li);
    }
  };

  const runAsk = async () => {
    const query = String(input?.value || "").trim();
    if (!query) { status.textContent = d.labelAskEmpty || "Enter a question."; return; }
    const pageOrigin = win?.location?.origin || "";
    const endpoint = validateEndpoint(d.askEndpoint || "", { sameOrigin: d.askSameOrigin === "true", pageOrigin });
    if (!endpoint || !win?.fetch) { status.textContent = "Blocked endpoint: requires https:// without userinfo."; return; }
    const ctrl = typeof AbortController === "function" ? new AbortController() : null;
    const timeoutMs = Number(d.askTimeoutMs) > 0 ? Math.min(Number(d.askTimeoutMs), 30000) : 20000;
    const timer = ctrl && win?.setTimeout ? win.setTimeout(() => ctrl.abort(), timeoutMs) : null;
    activeCtrl = ctrl; cancelled = false;
    askBtn.disabled = true; cancelBtn.hidden = false;
    answer.textContent = ""; cites.textContent = "";
    status.textContent = d.labelAsking || "Asking…";
    try {
      const accept = d.askStream === "true" ? "text/event-stream, application/x-ndjson, application/json" : "application/json";
      const res = await win.fetch(endpoint, {
        method: "POST",
        headers: { "Content-Type": "application/json", Accept: accept },
        credentials: "omit",
        body: JSON.stringify(buildAskPayload(query, [])),
        signal: ctrl?.signal,
      });
      if (res.status >= 400) { status.textContent = `Request failed (${res.status}).`; return; }
      const out = await readAskStream(res, {
        maxBytes: Number(d.askMaxBytes) > 0 ? Math.min(Number(d.askMaxBytes), 262144) : 131072,
        onDelta: (chunk) => { answer.textContent += chunk; },
        onCitations: (list) => renderCites(list, pageOrigin),
      });
      status.textContent = out.overflow ? "Response exceeded byte limit." : (d.labelReady || "Answer ready.");
    } catch (err) {
      status.textContent = err?.name === "AbortError" ? (cancelled ? "Cancelled." : "Request timed out.") : "Request failed.";
    } finally {
      if (timer != null) { win.clearTimeout?.(timer); }
      activeCtrl = null; cancelBtn.hidden = true; askBtn.disabled = false;
    }
  };

  askBtn.addEventListener("click", runAsk);
  cancelBtn.addEventListener("click", () => { cancelled = true; activeCtrl?.abort(); });
  return { wrap, runAsk, setVisible: (on) => { wrap.hidden = !on; } };
}
