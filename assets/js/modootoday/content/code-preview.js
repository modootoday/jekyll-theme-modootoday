// Click-to-load sandboxed code preview facade (adr:modootoday/20261224084505).
// Zero <iframe> or network on load; sandbox="allow-scripts" (NEVER allow-same-origin); Trusted Types & strict CSP clean.
function readSource(box) {
  if (box.dataset.codePreviewSrc) { return box.dataset.codePreviewSrc; }
  const tpl = box.querySelector("template[data-code-preview-src]");
  if (tpl) { return tpl.content ? tpl.content.textContent || "" : tpl.textContent || ""; }
  const src = box.querySelector("[data-code-preview-source]");
  if (src) { return src.textContent || ""; }
  return box.querySelector("pre > code")?.textContent || "";
}

function wrapDoc(snippet) {
  const s = String(snippet || "");
  if (/^\s*(?:<!doctype|<html)/i.test(s)) { return s; }
  return `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"></head><body>${s}</body></html>`;
}

export function init(root) {
  const doc = root.ownerDocument || root;
  root.querySelectorAll("[data-code-preview]").forEach((box) => {
    if (box.dataset.codePreviewReady) { return; }
    box.dataset.codePreviewReady = "1";
    const runLabel = box.dataset.labelRun || "Run preview";
    const closeLabel = box.dataset.labelClose || "Close preview";
    const bar = box.querySelector("[data-code-preview-bar]") || box.appendChild(Object.assign(doc.createElement("div"), { className: "mt-code-preview-bar" }));
    const runBtn = box.querySelector("[data-code-preview-run]") || bar.appendChild(Object.assign(doc.createElement("button"), { type: "button", className: "mt-code-preview-run", textContent: runLabel }));
    const closeBtn = box.querySelector("[data-code-preview-close]") || bar.appendChild(Object.assign(doc.createElement("button"), { type: "button", className: "mt-code-preview-close", textContent: closeLabel }));
    closeBtn.hidden = true;
    let frame = null;

    const unload = () => {
      if (frame) { frame.remove(); frame = null; }
      closeBtn.hidden = true;
      runBtn.hidden = false;
      runBtn.focus?.();
    };

    const launch = () => {
      if (frame) { return; }
      const f = doc.createElement("iframe");
      f.className = "mt-code-preview-frame";
      f.setAttribute("sandbox", "allow-scripts");
      f.referrerPolicy = "no-referrer";
      f.title = box.dataset.title || "Code preview";
      f.srcdoc = wrapDoc(readSource(box));
      frame = f;
      box.append(f);
      runBtn.hidden = true;
      closeBtn.hidden = false;
      closeBtn.focus?.();
    };

    runBtn.addEventListener("click", launch);
    closeBtn.addEventListener("click", unload);
    box.addEventListener("keydown", (e) => {
      if (e.key === "Escape" && frame) {
        e.preventDefault();
        unload();
      }
    });
  });
}

init(document);
