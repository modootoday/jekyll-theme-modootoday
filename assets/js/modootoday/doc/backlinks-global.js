// Dynamic site-wide backlinks graph (modootoday.backlinks_graph: global).
// createElementNS SVG only; zero innerHTML or inline style mutations; strict CSP + Trusted Types safe.
const SVG_NS = "http://www.w3.org/2000/svg";
const UNSAFE_URL = /^\s*(?:javascript|data|vbscript):/i;
export const MAX_GLOBAL_NODES = 120;

const svgEl = (doc, tag, attrs = {}) => {
  const node = doc.createElementNS(SVG_NS, tag);
  Object.entries(attrs).forEach(([k, v]) => node.setAttribute(k, String(v)));
  return node;
};
const safeUrl = (raw) => { const s = String(raw || "").trim(); return s && !UNSAFE_URL.test(s) ? s : ""; };
const shortLabel = (text) => {
  const s = String(text || "").trim();
  const segs = typeof Intl !== "undefined" && Intl.Segmenter
    ? [...new Intl.Segmenter(undefined, { granularity: "grapheme" }).segment(s)].map((x) => x.segment)
    : [...s];
  return segs.length > 20 ? `${segs.slice(0, 19).join("").trimEnd()}…` : s;
};

export function parseGlobalPayload(mount) {
  let parsed = null;
  if (mount.dataset.mtBlGlobal) {
    try { parsed = JSON.parse(mount.dataset.mtBlGlobal); } catch (_) { parsed = null; }
  }
  let nodes = [], edges = [], overflow = 0;
  if (parsed && Array.isArray(parsed.nodes)) {
    const seen = new Map(), remap = new Map();
    parsed.nodes.forEach((raw, oldIdx) => {
      const url = safeUrl(raw && raw.url);
      if (!url) { return; }
      if (!seen.has(url)) {
        seen.set(url, seen.size);
        nodes.push({ url, title: String((raw && (raw.title || raw.url)) || "").trim() || url });
      }
      remap.set(oldIdx, seen.get(url));
    });
    const extra = Math.max(0, nodes.length - MAX_GLOBAL_NODES);
    nodes = nodes.slice(0, MAX_GLOBAL_NODES);
    overflow = (Number.isInteger(parsed.overflow) && parsed.overflow > 0 ? parsed.overflow : 0) + extra;
    if (Array.isArray(parsed.edges)) {
      edges = parsed.edges
        .filter((e) => Array.isArray(e) && e.length >= 2)
        .map((e) => [remap.get(e[0]), remap.get(e[1])])
        .filter(([s, d]) => Number.isInteger(s) && Number.isInteger(d) && s !== d && s < nodes.length && d < nodes.length);
    }
  } else {
    const nav = mount.closest(".mt-backlinks") || mount.parentElement, seen = new Set();
    (nav ? [...nav.querySelectorAll(".mt-backlinks-list a[href]")] : []).forEach((a) => {
      const url = safeUrl(a.getAttribute("href"));
      if (!url || seen.has(url)) { return; }
      seen.add(url);
      nodes.push({ url, title: (a.textContent || "").trim() || url });
    });
    overflow = Math.max(0, nodes.length - MAX_GLOBAL_NODES);
    nodes = nodes.slice(0, MAX_GLOBAL_NODES);
  }
  return { nodes, edges, overflow };
}

export function layoutGlobalNodes(nodes, cx = 320, cy = 200) {
  const count = nodes.length, golden = Math.PI * (3 - Math.sqrt(5));
  return nodes.map((n, i) => {
    const r = count <= 1 ? 0 : Math.sqrt((i + 0.5) / count) * 165, angle = i * golden;
    return {
      url: n.url, title: n.title || n.url,
      x: Math.round((cx + Math.cos(angle) * r * 1.45) * 10) / 10,
      y: Math.round((cy + Math.sin(angle) * r) * 10) / 10,
    };
  });
}

export function mountGlobal(mount) {
  if (!mount || mount.dataset.mtBlGlobalReady) { return; }
  mount.dataset.mtBlGlobalReady = "1";
  const doc = mount.ownerDocument, { nodes, edges, overflow } = parseGlobalPayload(mount);
  if (nodes.length === 0) { return; }

  const laid = layoutGlobalNodes(nodes, 320, 200);
  const graphTpl = mount.dataset.labelGraph || "Global graph for [name]";
  const moreTpl = mount.dataset.labelMore || "+[n] more";
  const filter = doc.createElement("input");
  filter.type = "search";
  filter.className = "mt-bl-filter";
  filter.placeholder = mount.dataset.labelFilterPlaceholder || "Filter pages…";
  filter.setAttribute("aria-label", mount.dataset.labelFilterAria || "Filter graph pages");

  const svg = svgEl(doc, "svg", {
    viewBox: "0 0 640 400", class: "mt-bl-svg mt-bl-svg-global",
    role: "group", "aria-label": graphTpl.replace("[name]", mount.dataset.mtBlTitle || doc.title || "Site"),
  });
  const edgesG = svgEl(doc, "g", { class: "mt-bl-edges", "aria-hidden": "true" });
  const edgeEls = edges.map(([s, d]) => {
    const line = svgEl(doc, "line", { x1: laid[s].x, y1: laid[s].y, x2: laid[d].x, y2: laid[d].y, class: "mt-bl-edge" });
    edgesG.append(line);
    return { el: line, s, d };
  });
  const nodesG = svgEl(doc, "g", { class: "mt-bl-nodes" });
  const list = doc.createElement("ul");
  list.className = "mt-bl-global-list";
  const nodeEls = laid.map((n) => {
    const a = svgEl(doc, "a", { href: n.url, class: "mt-bl-node-link" });
    a.append(svgEl(doc, "circle", { cx: n.x, cy: n.y, r: 5, class: "mt-bl-node" }));
    const t = svgEl(doc, "title"); t.textContent = n.title;
    const label = svgEl(doc, "text", { x: n.x, y: n.y + 14, "text-anchor": "middle", class: "mt-bl-label" });
    label.textContent = shortLabel(n.title);
    a.append(t, label);
    nodesG.append(a);
    const li = doc.createElement("li"), link = doc.createElement("a");
    link.href = n.url; link.textContent = n.title;
    li.append(link); list.append(li);
    return { a, li, key: `${n.title} ${n.url}`.toLowerCase() };
  });
  svg.append(edgesG, nodesG);

  filter.addEventListener("input", () => {
    const q = filter.value.trim().toLowerCase();
    const visible = nodeEls.map((item) => {
      const ok = !q || item.key.includes(q);
      item.a.classList.toggle("mt-bl-filtered", !ok);
      item.li.hidden = !ok;
      return ok;
    });
    edgeEls.forEach(({ el, s, d }) => el.classList.toggle("mt-bl-filtered", !(visible[s] && visible[d])));
  });

  mount.append(filter, svg, list);
  if (overflow > 0) {
    const more = doc.createElement("p");
    more.className = "mt-bl-more";
    more.textContent = moreTpl.replace("[n]", String(overflow));
    mount.append(more);
  }
}
