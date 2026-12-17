// section[data-tabs]: h3 + code pairs become APG tabs; all visible without JS.
// Groups with the same data-tabs-group, or else the same tab names, switch together (adr:modootoday/20261217045130), and
// the choice is kept in localStorage unless data-tabs-sync is "page" or "false".
const select = (tabs, n) => tabs.forEach((t) => {
  const on = t == n;
  t.ariaSelected = on;
  t.tabIndex = on ? 0 : -1;
  t._panel.hidden = !on;
});

const KEYS = { ArrowRight: (i, d) => i + d, ArrowLeft: (i, d) => i - d, Home: () => 0, End: (i, d, n) => n - 1 };
const PREFIX = "mt-tabs:";

// Storage can be missing or throw (privacy modes, opaque origins, a full quota): the tabs then sync on this page only.
function stored(doc, key, name) {
  try {
    const s = doc.defaultView.localStorage;
    return name ? s.setItem(PREFIX + key, name) : s.getItem(PREFIX + key);
  } catch (e) {
    return null;
  }
}

const named = (tabs, name) => tabs.find((t) => t.textContent == name);

// Selects b and the tab of that name in each group with its key; b keeps its place on screen as panels above it resize.
function choose(doc, groups, tabs, b) {
  const peers = tabs._key ? groups.get(tabs._key) : [tabs];
  const top = b.getBoundingClientRect().top;
  peers.forEach((g) => {
    const t = g == tabs ? b : named(g, b.textContent);
    if (t) {
      select(g, t);
    }
  });
  const shift = b.getBoundingClientRect().top - top;
  if (shift && peers.length > 1) {
    doc.defaultView.scrollBy(0, shift);
  }
  if (tabs._keep) {
    stored(doc, tabs._key, b.textContent);
  }
}

function tabify(doc, sec, g, groups) {
  const heads = [...sec.querySelectorAll(":scope > h3")].filter((h) => h.nextElementSibling?.matches(".highlighter-rouge, pre"));
  if (heads.length < 2) {
    return;
  }
  const list = Object.assign(doc.createElement("div"), { role: "tablist", ariaLabel: sec.dataset.tabsLabel || "Options" });
  const tabs = [];
  heads[0].before(list);
  heads.forEach((h, i) => {
    const panel = h.nextElementSibling;
    const base = `mt-tabs-${g}-${h.id || i}`;
    const b = Object.assign(doc.createElement("button"), { type: "button", role: "tab", id: base + "-tab", textContent: h.textContent, _panel: panel });
    panel.id ||= base + "-panel";
    Object.assign(panel, { role: "tabpanel", tabIndex: 0 }).setAttribute("aria-labelledby", b.id);
    b.setAttribute("aria-controls", panel.id);
    b.onclick = () => choose(doc, groups, tabs, b);
    h.hidden = true;
    list.append(b);
    tabs.push(b);
  });
  const sync = sec.dataset.tabsSync;
  if (sync != "false") {
    tabs._key = sec.dataset.tabsGroup || tabs.map((t) => t.textContent).sort().join("\u001f");
    tabs._keep = sync != "page";
    groups.set(tabs._key, [...(groups.get(tabs._key) || []), tabs]);
  }
  const saved = tabs._keep && stored(doc, tabs._key);
  select(tabs, (saved && named(tabs, saved)) || tabs[0]);
  list.addEventListener("keydown", (e) => {
    const i = tabs.indexOf(doc.activeElement);
    const d = list.closest("[dir]")?.dir == "rtl" ? -1 : 1;
    const L = tabs.length;
    if (i < 0 || !KEYS[e.key]) {
      return;
    }
    e.preventDefault();
    const t = tabs[(KEYS[e.key](i, d, L) + L) % L];
    choose(doc, groups, tabs, t);
    t.focus();
  });
}

export function init(root) {
  const doc = root.ownerDocument || root;
  const groups = new Map();
  root.querySelectorAll("section[data-tabs]").forEach((sec, g) => tabify(doc, sec, g, groups));
}

init(document);
