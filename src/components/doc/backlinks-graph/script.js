// Opt-in deterministic radial backlinks graph (modootoday.backlinks_graph, adr:modootoday/20261225233503).
// Builds SVG via createElementNS only; zero innerHTML or inline style mutations; keeps HTML list intact.
const SVG_NS = "http://www.w3.org/2000/svg";
export const MAX_NODES = 24;

export function layoutNodes(items, cx = 240, cy = 160, radius = 112) {
  const sorted = [...items].sort((a, b) => a.href.localeCompare(b.href));
  const shown = sorted.slice(0, MAX_NODES);
  const overflow = Math.max(0, sorted.length - MAX_NODES);
  const nodes = shown.map((item, idx) => {
    const angle = (Math.PI * 2 * idx) / shown.length - Math.PI / 2;
    return {
      href: item.href,
      label: item.label,
      x: Math.round((cx + Math.cos(angle) * radius) * 10) / 10,
      y: Math.round((cy + Math.sin(angle) * radius) * 10) / 10,
    };
  });
  return { nodes, overflow };
}

function el(doc, tag, attrs = {}) {
  const node = doc.createElementNS(SVG_NS, tag);
  Object.entries(attrs).forEach(([k, v]) => node.setAttribute(k, String(v)));
  return node;
}

function shortLabel(text) {
  const s = String(text || "").trim();
  const segs = typeof Intl !== "undefined" && Intl.Segmenter
    ? [...new Intl.Segmenter(undefined, { granularity: "grapheme" }).segment(s)].map((x) => x.segment)
    : [...s];
  return segs.length > 22 ? `${segs.slice(0, 21).join("").trimEnd()}…` : s;
}

export function init(root) {
  const doc = root.ownerDocument || root;
  root.querySelectorAll("[data-mt-bl-graph]").forEach((mount) => {
    if (mount.dataset.mtBlGraphReady) { return; }
    mount.dataset.mtBlGraphReady = "1";
    if (mount.dataset.mtBlMode === "global") {
      import("./backlinks-global.js").then((m) => m.mountGlobal(mount)).catch(() => {});
      return;
    }
    const nav = mount.closest(".mt-backlinks") || mount.parentElement;
    const links = nav ? [...nav.querySelectorAll(".mt-backlinks-list a[href]")] : [];
    const items = links.map((a) => ({ href: a.getAttribute("href") || "", label: (a.textContent || "").trim() || a.getAttribute("href") || "" }))
      .filter((i) => i.href && !/^\s*(?:javascript|data|vbscript):/i.test(i.href));
    if (items.length === 0) { return; }

    const cx = 240, cy = 160, radius = 112;
    const { nodes, overflow } = layoutNodes(items, cx, cy, radius);
    const centerTitle = mount.dataset.mtBlTitle || doc.title || "Page";
    const graphTpl = mount.dataset.labelGraph || "Backlinks graph for [name]";
    const moreTpl = mount.dataset.labelMore || "+[n] more";

    const svg = el(doc, "svg", {
      viewBox: "0 0 480 320",
      class: "mt-bl-svg",
      role: "group",
      "aria-label": graphTpl.replace("[name]", centerTitle),
    });

    const edgesG = el(doc, "g", { class: "mt-bl-edges", "aria-hidden": "true" });
    nodes.forEach((n) => edgesG.append(el(doc, "line", { x1: cx, y1: cy, x2: n.x, y2: n.y, class: "mt-bl-edge" })));
    svg.append(edgesG);

    const nodesG = el(doc, "g", { class: "mt-bl-nodes" });
    nodes.forEach((n) => {
      const a = el(doc, "a", { href: n.href, class: "mt-bl-node-link" });
      a.append(el(doc, "circle", { cx: n.x, cy: n.y, r: 6, class: "mt-bl-node" }));
      const title = el(doc, "title");
      title.textContent = n.label;
      a.append(title);
      const yOff = n.y < cy ? n.y - 12 : n.y + 20;
      const text = el(doc, "text", { x: n.x, y: yOff, "text-anchor": "middle", class: "mt-bl-label" });
      text.textContent = shortLabel(n.label);
      a.append(text);
      nodesG.append(a);
    });
    svg.append(nodesG);

    const centerG = el(doc, "g", { class: "mt-bl-center-group" });
    centerG.append(el(doc, "circle", { cx, cy, r: 11, class: "mt-bl-center" }));
    const cLabel = el(doc, "text", { x: cx, y: cy + 26, "text-anchor": "middle", class: "mt-bl-center-label" });
    cLabel.textContent = shortLabel(centerTitle);
    centerG.append(cLabel);
    svg.append(centerG);

    mount.append(svg);
    if (overflow > 0) {
      const more = doc.createElement("p");
      more.className = "mt-bl-more";
      more.textContent = moreTpl.replace("[n]", String(overflow));
      mount.append(more);
    }
  });
}

init(document);
