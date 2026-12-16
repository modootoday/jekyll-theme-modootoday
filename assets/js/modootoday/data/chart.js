// Draws each figure.mt-chart table with the site's Chart.js (loaded first by render/chart.html) and folds the table
// into a details element. Without Chart.js, or under forced colours, the table stays the chart.
import { tableData } from "./chart-table.js";
import { onThemeChange } from "../theme/current.js";

const DASH = [[], [6, 3], [2, 2], [8, 3, 2, 3]];
const fill = (s, v) => s.replace(/\[(\w+)\]/g, (m, k) => v[k] ?? m);

// Any CSS color (color-mix() too) reads back as #rrggbb from one canvas pixel; without a 2D context (jsdom) it passes.
let px;
const hex = (c) => {
  px ??= document.createElement("canvas").getContext?.("2d", { willReadFrequently: true });
  if (!px || !c) return c;
  px.clearRect(0, 0, 1, 1);
  px.fillStyle = c;
  px.fillRect(0, 0, 1, 1);
  return "#" + [...px.getImageData(0, 0, 1, 1).data.slice(0, 3)].map((v) => v.toString(16).padStart(2, "0")).join("");
};

// Colours are the hooks chart.css resolves on the figure for the current scheme; area fills a #rrggbb hook at 20%.
export function chartConfig(fig, data, still) {
  const cs = getComputedStyle(fig);
  const hook = (n) => hex(cs.getPropertyValue(`--mt-chart-s${n}`).trim());
  const color = (i) => hook((i % 8) + 1);
  const type = fig.dataset.type;
  const opts = fig.dataset.opts || "";
  const round = /pie|doughnut/.test(type);
  const rtl = cs.direction == "rtl";
  const datasets = data.series.map((s, i) => ({
    label: s.name,
    data: s.values,
    borderColor: color(i),
    backgroundColor: round ? data.labels.map((_, j) => color(j)) : type == "area" ? color(i).replace(/^#\w{6}$/, "$&33") : color(i),
    borderWidth: round ? 0 : 2,
    fill: type == "area",
    borderDash: DASH[i % 4],
  }));
  const ticks = { color: hook("t") };
  const grid = { color: hook("g") };
  const axis = { stacked: opts.includes("stacked"), grid, border: grid, ticks };
  // A line series legend key is a short stroke in its dash pattern; a dashed box outline reads as noise. Point-style
  // keys take the point's style, so the series' dash and width are put back on each key.
  const keys = (chart) => chart.constructor.defaults.plugins.legend.labels.generateLabels(chart).map((k) => ({ ...k, lineDash: DASH[k.datasetIndex % 4], lineWidth: 2 }));
  const labels = round || type == "bar" ? ticks : { ...ticks, usePointStyle: true, pointStyle: "line", pointStyleWidth: 28, generateLabels: keys };
  const horiz = opts.includes("horizontal");
  const options = { maintainAspectRatio: false, indexAxis: horiz ? "y" : "x", plugins: { legend: { rtl, labels }, tooltip: { rtl } } };
  options.scales = round ? {} : { x: axis, y: horiz ? { ...axis, ticks: { ...ticks, autoSkip: false } } : { ...axis } };
  if (still) {
    options.animation = false;
  }
  return { type: round || type == "bar" ? type : "line", data: { labels: data.labels, datasets }, options };
}

export function init(root) {
  const doc = root.ownerDocument || root;
  const win = doc.defaultView || {};
  const query = (q) => win.matchMedia && win.matchMedia(q).matches;
  if (typeof win.Chart != "function" || query("(forced-colors: active)")) {
    return;
  }
  const drawn = [];
  const ds = doc.documentElement.dataset;
  // A chart is drawn as it nears the viewport: each draw lays out the whole page, which on a long page blocks input.
  const later = new Map();
  const io = win.IntersectionObserver && new win.IntersectionObserver((es) => es.forEach((e) => {
    if (e.isIntersecting) {
      io.unobserve(e.target);
      later.get(e.target)();
    }
  }), { rootMargin: "200px" });
  const named = new Map();
  for (const fig of root.querySelectorAll("figure.mt-chart")) {
    const box = fig.querySelector(".mt-chart-canvas");
    const holder = fig.querySelector(".mt-chart-data");
    const table = holder && holder.querySelector("table");
    const data = table && tableData(table);
    if (!box || !data || !data.series.length) {
      continue;
    }
    if ((fig.dataset.opts || "").includes("horizontal")) {
      const n = data.labels.length;
      if (n > 20) box.dataset.mtSize = "xl";
      else if (n > 13) box.dataset.mtSize = "lg";
      else if (n > 8) box.dataset.mtSize = "md";
    }
    const canvas = doc.createElement("canvas");
    const cap = fig.querySelector("figcaption");
    canvas.setAttribute("role", "img");
    const name = cap ? cap.textContent.trim() : data.series.map((s) => s.name).join(", ");
    canvas.setAttribute("aria-label", name);
    box.append(canvas);
    box.hidden = false;
    const details = doc.createElement("details");
    details.append(doc.createElement("summary"), ...holder.childNodes);
    details.firstChild.textContent = holder.dataset.label;
    holder.append(details);
    named.set(details.firstChild, fill(ds.mtRegionNamed || "[label], [name]", { label: holder.dataset.label, name }));
    const draw = (still) => new win.Chart(canvas, chartConfig(fig, data, still || query("(prefers-reduced-motion: reduce)")));
    const item = { draw };
    drawn.push(item);
    later.set(box, () => (item.chart = draw()));
    if (io) {
      io.observe(box);
    } else {
      later.get(box)();
    }
  }
  // Each disclosure is named after its chart, so two charts on a page do not read as the same toggle.
  const count = {};
  const seen = {};
  named.forEach((n) => (count[n] = (count[n] || 0) + 1));
  named.forEach((n, summary) => {
    seen[n] = (seen[n] || 0) + 1;
    summary.setAttribute("aria-label", count[n] > 1 ? fill(ds.mtRegionNth || "[name] [n]", { name: n, n: seen[n] }) : n);
  });
  onThemeChange(() => drawn.forEach((d) => {
    if (d.chart) {
      d.chart.destroy();
      d.chart = d.draw(true);
    }
  }));
}

init(document);
