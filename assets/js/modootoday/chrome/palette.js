// Opt-in Cmd/Ctrl+K command palette (modootoday.search.palette: true). Lazily imported by chrome/search-keys.js.
// Native <dialog>, WAI-ARIA 1.2 combobox/listbox, strict CSP, Trusted Types clean (no HTML sinks).
let state;

export function highlightNodes(doc, text, query) {
  const frag = doc.createDocumentFragment(), src = String(text || ""), needle = String(query || "").trim().toLowerCase();
  if (!needle) { frag.append(doc.createTextNode(src)); return frag; }
  const lower = src.toLowerCase();
  let pos = 0;
  while (pos < src.length) {
    const idx = lower.indexOf(needle, pos);
    if (idx === -1) { frag.append(doc.createTextNode(src.slice(pos))); break; }
    if (idx > pos) { frag.append(doc.createTextNode(src.slice(pos, idx))); }
    const mark = doc.createElement("mark");
    mark.textContent = src.slice(idx, idx + needle.length);
    frag.append(mark);
    pos = idx + needle.length;
  }
  return frag;
}

export function discoverActions(doc, labels = {}) {
  const out = [], add = (sel, fallback, run) => { const el = doc.querySelector(sel); if (el) { out.push({ label: el.getAttribute("aria-label") || el.textContent.trim() || fallback, run: run || (() => el.click()) }); } };
  add(".mt-theme-toggle", labels.theme || "Toggle theme");
  add("[data-mt-act]", labels.copyMd || "Copy Markdown");
  if (doc.querySelector("[data-mt-print-act]")) { add("[data-mt-print-act]", labels.print || "Print / Save PDF"); }
  else if (typeof doc.defaultView?.print === "function") { out.push({ label: labels.print || "Print / Save PDF", run: () => doc.defaultView.print() }); }
  const langTpl = labels.language || "Language: [name]";
  doc.querySelectorAll(".mt-lang-menu a[hreflang], nav a[hreflang]").forEach((a) => {
    const href = a.getAttribute("href");
    if (out.length < 10 && href) { out.push({ label: langTpl.replace("[name]", a.textContent.trim() || a.getAttribute("hreflang")), href }); }
  });
  return out;
}

function build(doc, box) {
  const el = (t, c) => Object.assign(doc.createElement(t), { className: c || "" });
  const label = box.querySelector("input")?.getAttribute("aria-label") || "Search";
  const ds = box.dataset;
  const labels = { close: ds.labelClose || "Close", theme: ds.labelTheme, copyMd: ds.labelCopyMd, print: ds.labelPrint, language: ds.labelLanguage };
  const dlg = el("dialog", "mt-palette");
  dlg.setAttribute("aria-label", label);
  const head = el("div", "mt-palette-head");
  const input = Object.assign(el("input", "mt-palette-input"), { type: "search", autocomplete: "off", placeholder: label });
  [["role", "combobox"], ["aria-autocomplete", "list"], ["aria-expanded", "false"], ["aria-controls", "mt-palette-list"], ["aria-label", label]].forEach(([k, v]) => input.setAttribute(k, v));
  const closeBtn = Object.assign(el("button", "mt-palette-close"), { type: "button", textContent: labels.close });
  closeBtn.setAttribute("aria-label", labels.close);
  head.append(input, closeBtn);
  const list = Object.assign(el("ul", "mt-palette-list"), { id: "mt-palette-list" });
  list.setAttribute("role", "listbox");
  const panel = el("div", "mt-palette-panel");
  panel.append(head, list);
  dlg.append(panel);
  doc.body.append(dlg);
  let active = -1, seq = 0;
  const options = () => [...list.querySelectorAll('[role="option"]')];
  const setActive = (idx) => {
    const opts = options();
    opts.forEach((o, i) => o.setAttribute("aria-selected", String(i === idx)));
    active = idx;
    if (idx >= 0 && opts[idx]) { input.setAttribute("aria-activedescendant", opts[idx].id); opts[idx].scrollIntoView?.({ block: "nearest" }); }
    else { input.removeAttribute("aria-activedescendant"); }
  };
  const close = () => {
    if (dlg.open) { if (dlg.close) { dlg.close(); } else { dlg.removeAttribute("open"); } }
    state?.prev?.focus?.();
  };
  closeBtn.addEventListener("click", close);
  const addItem = (i, titleNode, snipNode, { href, onPick }) => {
    const li = el("li", "mt-palette-item");
    li.setAttribute("role", "presentation");
    const a = Object.assign(href ? el("a", "mt-palette-link") : el("button", "mt-palette-link"), { id: `mt-palette-opt-${i}` });
    if (href) { a.href = href; } else { a.type = "button"; }
    a.setAttribute("role", "option");
    a.setAttribute("aria-selected", "false");
    a.tabIndex = -1;
    a.append(titleNode);
    if (snipNode) { a.append(snipNode); }
    if (onPick) { a.addEventListener("click", (e) => { e.preventDefault(); close(); onPick(); }); }
    li.append(a);
    li.addEventListener("pointerenter", () => setActive(i));
    list.append(li);
  };
  const finish = (n) => { input.setAttribute("aria-expanded", String(n > 0)); setActive(n ? 0 : -1); };
  const render = (q) => {
    const id = ++seq, raw = String(q || "");
    if (!raw.trim() || raw.startsWith(">")) {
      list.textContent = "";
      const f = (raw.startsWith(">") ? raw.slice(1) : "").trim().toLowerCase();
      const items = discoverActions(doc, labels).filter((act) => !f || act.label.toLowerCase().includes(f));
      items.forEach((act, i) => { const t = el("span", "mt-palette-title"); t.textContent = act.label; addItem(i, t, null, act.href ? { href: act.href } : { onPick: act.run }); });
      finish(items.length);
      return;
    }
    (box.mtQuery ? box.mtQuery(raw) : Promise.resolve([])).then((hits) => {
      if (id !== seq) { return; }
      list.textContent = "";
      hits.forEach((p, i) => {
        const t = el("span", "mt-palette-title");
        t.textContent = p.parent ? `${p.parent} · ${p.title}` : p.title;
        let snip = null;
        if (p.snippet) { snip = el("span", "mt-palette-snippet"); snip.append(highlightNodes(doc, p.snippet, raw)); }
        addItem(i, t, snip, { href: p.url });
      });
      finish(hits.length);
    });
  };
  input.addEventListener("input", () => render(input.value));
  input.addEventListener("keydown", (e) => {
    const opts = options();
    if (e.key === "Escape") { e.preventDefault(); close(); }
    else if (e.key === "ArrowDown" && opts.length) { e.preventDefault(); setActive((active + 1) % opts.length); }
    else if (e.key === "ArrowUp" && opts.length) { e.preventDefault(); setActive((active - 1 + opts.length) % opts.length); }
    else if (e.key === "Enter" && active >= 0 && opts[active]) { e.preventDefault(); opts[active].click(); }
  });
  dlg.addEventListener("click", (e) => { if (e.target === dlg) { close(); } });
  dlg.addEventListener("cancel", (e) => { e.preventDefault(); close(); });
  if (ds.mtAskPalette !== undefined) {
    const tab = Object.assign(el("button", "mt-palette-ask-tab"), { type: "button", textContent: ds.labelAsk || "Ask AI" });
    tab.setAttribute("aria-pressed", "false");
    head.insertBefore(tab, closeBtn);
    let askApi = null, askOpen = false;
    const toggle = (on) => { askOpen = on; tab.setAttribute("aria-pressed", String(on)); list.hidden = on; askApi?.setVisible(on); };
    tab.addEventListener("click", () => {
      if (askApi) { toggle(!askOpen); return; }
      import("./palette-ask.js").then((m) => { askApi = m.mountPaletteAsk(doc, panel, box, input); toggle(true); }).catch(() => {});
    });
  }
  return { dlg, input, list, render, close };
}

export function open(root, box) {
  const doc = root.ownerDocument || root;
  if (!box) { return; }
  if (!state || state.doc !== doc || state.box !== box) { state = { doc, box, prev: null, ...build(doc, box) }; }
  if (!state.dlg.open) {
    state.prev = doc.activeElement;
    if (state.dlg.showModal) { state.dlg.showModal(); } else { state.dlg.setAttribute("open", ""); }
  }
  state.input.focus();
  state.input.select?.();
  state.render(state.input.value);
}

export function init(root) {
  const box = root.querySelector?.(".mt-search[data-palette]");
  if (!box) { return; }
  const doc = root.ownerDocument || root;
  if (!state || state.doc !== doc || state.box !== box) { state = { doc, box, prev: null, ...build(doc, box) }; }
}
