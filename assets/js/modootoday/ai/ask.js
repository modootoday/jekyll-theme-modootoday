// Opt-in click-to-load BYO Ask-AI facade (adr:modootoday/20261225014504). Zero initial network, DOM-only text nodes.
import { buildAskPayload, executeAsk, loadChunks, validateCitationUrl, validateEndpoint } from "./client.js";

export { buildAskPayload, validateCitationUrl, validateEndpoint };

function renderCitations(doc, listEl, citations, pageOrigin) {
  while (listEl.firstChild) { listEl.removeChild(listEl.firstChild); }
  for (const item of Array.isArray(citations) ? citations.slice(0, 20) : []) {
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
    const form = box.querySelector("form") || box, d = box.dataset;
    const input = box.querySelector("[data-mt-ask-input]") || box.querySelector("input, textarea");
    const btn = box.querySelector("[data-mt-ask-submit]") || box.querySelector("button");
    const cancelBtn = box.querySelector("[data-mt-ask-cancel]") || (btn ? btn.after(Object.assign(doc.createElement("button"), { type: "button", className: "mt-ask-cancel", textContent: d.labelCancel || "Cancel" })) : null) || box.querySelector(".mt-ask-cancel");
    if (cancelBtn) { cancelBtn.hidden = true; }
    const status = box.querySelector("[data-mt-ask-status]") || box.appendChild(Object.assign(doc.createElement("div"), { className: "mt-ask-status" }));
    const answer = box.querySelector("[data-mt-ask-answer]") || box.appendChild(Object.assign(doc.createElement("div"), { className: "mt-ask-answer" }));
    const cites = box.querySelector("[data-mt-ask-citations]") || box.appendChild(Object.assign(doc.createElement("ul"), { className: "mt-ask-citations" }));
    status.setAttribute("role", "status");
    status.setAttribute("aria-live", "polite");
    let cachedChunks = null, activeCtrl = null, cancelled = false;
    cancelBtn?.addEventListener("click", () => { cancelled = true; activeCtrl?.abort(); });
    const onSubmit = async (ev) => {
      if (ev?.preventDefault) { ev.preventDefault(); }
      const query = String(input?.value || "").trim();
      if (!query) { status.textContent = d.labelEmpty || "Enter a question."; return; }
      const pageOrigin = win.location?.origin || "";
      const endpoint = validateEndpoint(d.endpoint || "", { sameOrigin: d.sameOrigin === "true", pageOrigin });
      if (!endpoint) { status.textContent = d.labelBlocked || "Blocked endpoint: requires https:// without userinfo."; return; }
      const ctrl = typeof AbortController === "function" ? new AbortController() : null;
      activeCtrl = ctrl; cancelled = false;
      if (btn) { btn.disabled = true; }
      if (cancelBtn) { cancelBtn.hidden = false; }
      status.textContent = d.labelAsking || "Asking…";
      answer.textContent = "";
      renderCitations(doc, cites, [], pageOrigin);
      try {
        if (!cachedChunks && d.chunksUrl) {
          const loaded = await loadChunks((u, o) => win.fetch(u, o), d.chunksUrl, { signal: ctrl?.signal });
          if (loaded) { cachedChunks = loaded; }
        }
        const out = await executeAsk(win, {
          endpoint, query, chunks: cachedChunks || [], model: d.model || "", maxChunks: d.maxChunks,
          stream: d.stream === "true", timeoutMs: d.timeoutMs, maxBytes: d.maxBytes, signal: ctrl?.signal,
          onDelta: (c) => { answer.textContent += c; },
          onCitations: (cs) => renderCitations(doc, cites, cs, pageOrigin),
        });
        if (!out.ok) {
          if (out.status >= 400) { status.textContent = `${d.labelFailed || "Request failed."} (${out.status})`; }
          else if (out.aborted) { status.textContent = cancelled ? (d.labelCancelled || "Request cancelled.") : `Request timed out after ${out.timeoutMs}ms.`; }
          else { status.textContent = d.labelFailed || "Request failed."; }
          return;
        }
        status.textContent = out.overflow ? `Response exceeded ${out.maxBytes} bytes.` : (d.labelReady || "Answer ready.");
      } catch (err) {
        status.textContent = err?.name === "AbortError" ? (cancelled ? (d.labelCancelled || "Request cancelled.") : (d.labelFailed || "Request failed.")) : (d.labelFailed || "Request failed.");
      } finally {
        activeCtrl = null;
        if (cancelBtn) { cancelBtn.hidden = true; }
        if (btn) { btn.disabled = false; }
      }
    };
    input?.addEventListener("keydown", (e) => { if ((e.ctrlKey || e.metaKey) && e.key === "Enter") { onSubmit(e); } });
    if (form.tagName === "FORM") { form.addEventListener("submit", onSubmit); } else if (btn) { btn.addEventListener("click", onSubmit); }
  });
}

if (typeof document !== "undefined") { init(document); }
