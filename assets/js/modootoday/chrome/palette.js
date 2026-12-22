// Opt-in Cmd/Ctrl+K command palette (modootoday.search.palette: true). Lazily imported by chrome/search-keys.js.
// Native <dialog>, WAI-ARIA 1.2 combobox/listbox, strict CSP, Trusted Types clean (no HTML sinks).
let state;

function build(doc, box) {
  const el = (t, c) => Object.assign(doc.createElement(t), { className: c || "" });
  const label = box.querySelector("input")?.getAttribute("aria-label") || "Search";
  const dlg = el("dialog", "mt-palette");
  dlg.setAttribute("aria-label", label);
  const input = Object.assign(el("input", "mt-palette-input"), { type: "search", autocomplete: "off", placeholder: label });
  Object.entries({ role: "combobox", "aria-autocomplete": "list", "aria-expanded": "false", "aria-controls": "mt-palette-list", "aria-label": label })
    .forEach(([k, v]) => input.setAttribute(k, v));
  const list = Object.assign(el("ul", "mt-palette-list"), { id: "mt-palette-list" });
  list.setAttribute("role", "listbox");
  const panel = el("div", "mt-palette-panel");
  panel.append(input, list);
  dlg.append(panel);
  doc.body.append(dlg);
  let active = -1;
  let seq = 0;
  const options = () => [...list.querySelectorAll('[role="option"]')];
  const setActive = (idx) => {
    const opts = options();
    opts.forEach((o, i) => o.setAttribute("aria-selected", String(i === idx)));
    active = idx;
    if (idx >= 0 && opts[idx]) {
      input.setAttribute("aria-activedescendant", opts[idx].id);
      opts[idx].scrollIntoView?.({ block: "nearest" });
    } else {
      input.removeAttribute("aria-activedescendant");
    }
  };
  const render = (q) => {
    const id = ++seq;
    const run = box.mtQuery ? box.mtQuery(q) : Promise.resolve([]);
    run.then((hits) => {
      if (id !== seq) { return; }
      list.textContent = "";
      hits.forEach((p, i) => {
        const li = Object.assign(el("li", "mt-palette-item"), { id: `mt-palette-opt-${i}` });
        li.setAttribute("role", "option");
        li.setAttribute("aria-selected", "false");
        const a = el("a", "mt-palette-link");
        a.href = p.url;
        a.tabIndex = -1;
        const title = el("span", "mt-palette-title");
        title.textContent = p.parent ? `${p.parent} · ${p.title}` : p.title;
        a.append(title);
        if (p.snippet) {
          const snip = el("span", "mt-palette-snippet");
          snip.textContent = p.snippet;
          a.append(snip);
        }
        li.append(a);
        li.addEventListener("pointerenter", () => setActive(i));
        list.append(li);
      });
      input.setAttribute("aria-expanded", String(hits.length > 0));
      setActive(hits.length ? 0 : -1);
    });
  };
  const close = () => {
    if (dlg.open) {
      if (dlg.close) { dlg.close(); } else { dlg.removeAttribute("open"); }
    }
    state?.prev?.focus?.();
  };
  input.addEventListener("input", () => render(input.value));
  input.addEventListener("keydown", (e) => {
    const opts = options();
    if (e.key === "Escape") {
      e.preventDefault();
      close();
    } else if (e.key === "ArrowDown" && opts.length) {
      e.preventDefault();
      setActive((active + 1) % opts.length);
    } else if (e.key === "ArrowUp" && opts.length) {
      e.preventDefault();
      setActive((active - 1 + opts.length) % opts.length);
    } else if (e.key === "Enter" && active >= 0 && opts[active]) {
      e.preventDefault();
      opts[active].querySelector("a")?.click();
    }
  });
  dlg.addEventListener("click", (e) => { if (e.target === dlg) { close(); } });
  dlg.addEventListener("cancel", (e) => { e.preventDefault(); close(); });
  return { dlg, input, list, render, close };
}

export function open(root, box) {
  const doc = root.ownerDocument || root;
  if (!box) { return; }
  if (!state || state.doc !== doc || state.box !== box) {
    state = { doc, box, prev: null, ...build(doc, box) };
  }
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
  if (!state || state.doc !== doc || state.box !== box) {
    state = { doc, box, prev: null, ...build(doc, box) };
  }
}
