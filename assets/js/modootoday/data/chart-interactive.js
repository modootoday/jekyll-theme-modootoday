// Opt-in click-to-load interactive SVG chart facade (adr:modootoday/20261225014506). Zero CDN, eval, or innerHTML.
import { tableData } from "./chart-table.js";

const SVG_NS = "http://www.w3.org/2000/svg";
const PALETTE = ["var(--mt-primary, #2563eb)", "#059669", "#d97706", "#dc2626", "#7c3aed", "#0891b2"];

function svgEl(doc, tag, attrs = {}) {
  const el = doc.createElementNS(SVG_NS, tag);
  for (const [k, v] of Object.entries(attrs)) { el.setAttribute(k, String(v)); }
  return el;
}

export function chartBounds(data, visible) {
  let min = 0, max = 0;
  data.series.forEach((s, si) => {
    if (!visible.has(si)) { return; }
    for (const v of s.values) {
      if (!Number.isFinite(v)) { continue; }
      if (v > max) { max = v; }
      if (v < min) { min = v; }
    }
  });
  return { min, max: max > min ? max : min + 1 };
}

function renderSvgChart(doc, data, visible, onTip) {
  const width = 480, height = 220, pad = 28;
  const plotW = width - pad * 2, plotH = height - pad * 2;
  const { min, max } = chartBounds(data, visible);
  const span = max - min || 1;
  const yOf = (v) => height - pad - ((v - min) / span) * plotH;
  const yZero = yOf(Math.min(Math.max(0, min), max));
  const svg = svgEl(doc, "svg", { viewBox: `0 0 ${width} ${height}`, class: "mt-chart-svg", role: "group", "aria-label": data.series.map((s) => s.name).join(", ") });
  svg.appendChild(svgEl(doc, "line", { x1: pad, y1: yZero.toFixed(1), x2: width - pad, y2: yZero.toFixed(1), stroke: "currentColor", "stroke-opacity": "0.35" }));
  const active = data.series.map((s, si) => ({ s, si })).filter(({ si }) => visible.has(si));
  const groups = Math.max(1, data.labels.length);
  const groupW = plotW / groups;
  const barW = Math.max(4, Math.min(28, (groupW * 0.8) / Math.max(1, active.length)));
  data.labels.forEach((label, li) => {
    const gx = pad + li * groupW + groupW * 0.1;
    active.forEach(({ s, si }, ai) => {
      const val = Number.isFinite(s.values[li]) ? s.values[li] : 0;
      const yv = yOf(val), y = Math.min(yv, yZero), bh = Math.abs(yZero - yv);
      const rect = svgEl(doc, "rect", {
        x: (gx + ai * barW).toFixed(1), y: y.toFixed(1),
        width: Math.max(2, barW - 2).toFixed(1), height: bh.toFixed(1),
        fill: PALETTE[si % PALETTE.length], tabindex: "0", role: "graphics-symbol",
        "aria-label": `${s.name}, ${label}: ${val}`,
      });
      const show = () => onTip(`${s.name} — ${label}: ${val}`);
      rect.addEventListener("mouseenter", show);
      rect.addEventListener("focus", show);
      rect.addEventListener("click", show);
      svg.appendChild(rect);
    });
  });
  return svg;
}

export function init(root) {
  const doc = root.ownerDocument || root;
  root.querySelectorAll("[data-mt-chart-interactive]").forEach((fig) => {
    if (fig.dataset.mtChartIntReady) { return; }
    fig.dataset.mtChartIntReady = "1";
    const d = fig.dataset;
    const table = fig.querySelector("table");
    const btn = fig.querySelector("[data-mt-chart-load]") || fig.appendChild(Object.assign(doc.createElement("button"), { type: "button", textContent: d.labelLoad || "Interactive view" }));
    const stage = fig.querySelector("[data-mt-chart-stage]") || fig.appendChild(Object.assign(doc.createElement("div"), { className: "mt-chart-stage" }));
    const tip = fig.querySelector("[data-mt-chart-tip]") || fig.appendChild(Object.assign(doc.createElement("div"), { className: "mt-chart-tip" }));
    tip.setAttribute("role", "status");
    tip.setAttribute("aria-live", "polite");

    btn.addEventListener("click", () => {
      const data = table ? tableData(table) : null;
      if (!data || !data.labels.length || !data.series.length) {
        tip.textContent = d.labelEmpty || "No numeric chart data available.";
        return;
      }
      const visible = new Set(data.series.map((_, i) => i));
      const setTip = (msg) => { tip.textContent = msg; };
      const draw = () => {
        while (stage.firstChild) { stage.removeChild(stage.firstChild); }
        const toggles = doc.createElement("div");
        toggles.className = "mt-chart-legend";
        data.series.forEach((s, i) => {
          const t = doc.createElement("button");
          t.type = "button";
          t.textContent = s.name;
          t.setAttribute("aria-pressed", visible.has(i) ? "true" : "false");
          t.addEventListener("click", () => {
            if (visible.has(i) && visible.size > 1) { visible.delete(i); } else { visible.add(i); }
            draw();
          });
          toggles.appendChild(t);
        });
        const reset = doc.createElement("button");
        reset.type = "button";
        reset.className = "mt-chart-reset";
        reset.textContent = d.labelReset || "Reset";
        reset.addEventListener("click", () => { data.series.forEach((_, i) => visible.add(i)); draw(); setTip(d.labelLoaded || "Interactive chart loaded. Focus or select a bar for values."); });
        toggles.appendChild(reset);
        stage.appendChild(toggles);
        stage.appendChild(renderSvgChart(doc, data, visible, setTip));
      };
      draw();
      btn.disabled = true;
      setTip(d.labelLoaded || "Interactive chart loaded. Focus or select a bar for values.");
    });
  });
}

init(document);
