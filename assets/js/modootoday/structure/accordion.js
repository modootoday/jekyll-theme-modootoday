// Accordion (APG disclosure) for c: accordion sections; plain headings without JS.
// data-accordion-exclusive="true" keeps one panel open per section; a group string shares across sections.
export function init(root) {
  const doc = root.ownerDocument || root;
  const items = [];
  let n = 0;
  root.querySelectorAll('[data-c="accordion"] > h3').forEach((h) => {
    const sec = h.parentElement;
    const ex = sec?.getAttribute("data-accordion-exclusive");
    const id = "mt-acc-" + ++n;
    const panel = Object.assign(doc.createElement("div"), { className: "mt-accordion-panel", id, hidden: true });
    while (h.nextSibling && !/^H[23]$/.test(h.nextSibling.tagName)) {
      panel.append(h.nextSibling);
    }
    h.after(panel);
    const b = Object.assign(doc.createElement("button"), { type: "button", className: "mt-accordion-trigger" });
    b.setAttribute("aria-expanded", "false");
    b.setAttribute("aria-controls", id);
    b.append(...h.childNodes);
    h.append(b);
    const entry = { b, panel, sec, ex: ex && ex !== "false" ? ex : null };
    items.push(entry);
    b.onclick = () => {
      const open = b.getAttribute("aria-expanded") != "true";
      if (open && entry.ex) {
        items.forEach((o) => {
          if (o === entry || !o.ex) return;
          if (entry.ex === "true" ? o.sec === entry.sec : o.ex === entry.ex) {
            o.b.setAttribute("aria-expanded", "false");
            o.panel.hidden = true;
          }
        });
      }
      b.setAttribute("aria-expanded", open);
      panel.hidden = !open;
    };
  });
}

init(document);
