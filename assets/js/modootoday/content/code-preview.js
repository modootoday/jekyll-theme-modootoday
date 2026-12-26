// Click-to-load sandboxed code preview (adr:modootoday/20261224084505). Zero iframe/network until Run; no allow-same-origin.
const INNER_CSP = '<meta http-equiv="Content-Security-Policy" content="default-src \'none\'; script-src \'unsafe-inline\'; style-src \'unsafe-inline\'">';
const P = new WeakMap();
const toHtml = (s, w) => {
  const tt = w?.trustedTypes;
  if (!tt?.createPolicy) return s;
  let p = P.get(tt);
  if (!p) { p = tt.createPolicy("modootoday-preview", { createHTML: (h) => h }); P.set(tt, p); }
  return p.createHTML(s);
};
const read = (b) => b.dataset.codePreviewSrc
  || b.querySelector("template[data-code-preview-src]")?.content?.textContent
  || b.querySelector("[data-code-preview-source],pre>code")?.textContent || "";
const wrap = (s) => {
  if (/^\s*(?:<!doctype|<html)/i.test(s)) {
    if (/<head[^>]*>/i.test(s)) return s.replace(/<head[^>]*>/i, (m) => `${m}${INNER_CSP}`);
    if (/<html[^>]*>/i.test(s)) return s.replace(/<html[^>]*>/i, (m) => `${m}<head>${INNER_CSP}</head>`);
    return s.replace(/<!doctype[^>]*>/i, (m) => `${m}<head>${INNER_CSP}</head>`);
  }
  return `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">${INNER_CSP}</head><body>${s}</body></html>`;
};

export function init(root) {
  const doc = root.ownerDocument || root, win = doc.defaultView;
  const mk = (tag, cls, p) => Object.assign(doc.createElement(tag), { className: cls, ...p });
  root.querySelectorAll("[data-code-preview]").forEach((box) => {
    if (box.dataset.codePreviewReady) return;
    box.dataset.codePreviewReady = "1";
    const d = box.dataset;
    const bar = box.querySelector("[data-code-preview-bar]") || box.appendChild(mk("div", "mt-code-preview-bar"));
    const run = box.querySelector("[data-code-preview-run]") || bar.appendChild(mk("button", "mt-code-preview-run", { type: "button", textContent: d.labelRun || "Run preview" }));
    const cls = box.querySelector("[data-code-preview-close]") || bar.appendChild(mk("button", "mt-code-preview-close", { type: "button", textContent: d.labelClose || "Close preview" }));
    cls.hidden = true;
    let frame = null;
    const unload = () => { frame?.remove(); frame = null; cls.hidden = true; run.hidden = false; run.focus?.(); };
    const launch = () => {
      if (frame) return;
      const html = toHtml(wrap(read(box)), win);
      frame = mk("iframe", "mt-code-preview-frame", { referrerPolicy: "no-referrer", title: d.title || "Code preview" });
      frame.setAttribute("sandbox", "allow-scripts");
      frame.srcdoc = html;
      box.append(frame); run.hidden = true; cls.hidden = false; cls.focus?.();
    };
    run.addEventListener("click", launch);
    cls.addEventListener("click", unload);
    box.addEventListener("keydown", (e) => { if (e.key === "Escape" && frame) { e.preventDefault(); unload(); } });
  });
}

init(document);
