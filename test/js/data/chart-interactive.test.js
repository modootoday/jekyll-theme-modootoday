// jsdom tests for assets/js/modootoday/data/chart-interactive.js (adr:modootoday/20261225014506).
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { load, run } = require("../support/module.js");

test("chartBounds returns min/max across visible series with safe floor of 1", async () => {
  const { chartBounds } = await load("data/chart-interactive.js");
  const data = { series: [{ name: "A", values: [-10, 20] }, { name: "B", values: [5, 100] }] };
  assert.deepStrictEqual(chartBounds(data, new Set([0])), { min: -10, max: 20 });
  assert.deepStrictEqual(chartBounds(data, new Set([0, 1])), { min: -10, max: 100 });
  assert.deepStrictEqual(chartBounds({ series: [{ name: "Z", values: [0, 0] }] }, new Set([0])), { min: 0, max: 1 });
});

test("chart-interactive stays lazy until click, renders pure SVG bars, toggles series, and updates tooltip", async () => {
  const html = '<!doctype html><html><body><figure data-mt-chart-interactive>' +
    '<table><thead><tr><th>Month</th><th>Visits</th><th>Clicks</th></tr></thead>' +
    '<tbody><tr><td>Jan</td><td>100</td><td>20</td></tr><tr><td>Feb</td><td>150</td><td>35</td></tr></tbody></table>' +
    '<button type="button" data-mt-chart-load>Interactive view</button>' +
    '<div data-mt-chart-stage></div><div data-mt-chart-tip></div></figure></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  await run("data/chart-interactive.js", w);

  assert.strictEqual(w.document.querySelector("svg"), null, "must not render SVG before click");
  assert.strictEqual(w.document.querySelector("[data-mt-chart-tip]").getAttribute("role"), "status");

  w.document.querySelector("[data-mt-chart-load]").click();
  const svg = w.document.querySelector("svg.mt-chart-svg");
  assert.ok(svg);
  assert.strictEqual(svg.querySelectorAll("rect").length, 4);

  const firstBar = svg.querySelector("rect");
  firstBar.dispatchEvent(new w.Event("focus"));
  assert.match(w.document.querySelector("[data-mt-chart-tip]").textContent, /Visits.*Jan.*100/);

  const toggles = [...w.document.querySelectorAll(".mt-chart-legend button:not(.mt-chart-reset)")];
  assert.strictEqual(toggles.length, 2);
  toggles[1].click();
  assert.strictEqual(w.document.querySelectorAll("svg rect").length, 2);
  assert.strictEqual(w.document.querySelectorAll(".mt-chart-legend button:not(.mt-chart-reset)")[1].getAttribute("aria-pressed"), "false");

  // Guard keeps at least one series visible.
  w.document.querySelectorAll(".mt-chart-legend button:not(.mt-chart-reset)")[0].click();
  assert.strictEqual(w.document.querySelectorAll("svg rect").length, 2);

  // Reset restores all series.
  w.document.querySelector(".mt-chart-reset").click();
  assert.strictEqual(w.document.querySelectorAll("svg rect").length, 4);
});

test("chart-interactive reports empty state cleanly without throwing", async () => {
  const html = '<!doctype html><html><body><figure data-mt-chart-interactive>' +
    '<table><thead><tr><th>Empty</th></tr></thead><tbody></tbody></table>' +
    '<button type="button" data-mt-chart-load>Interactive view</button>' +
    '<div data-mt-chart-tip></div></figure></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  await run("data/chart-interactive.js", w);
  w.document.querySelector("[data-mt-chart-load]").click();
  assert.match(w.document.querySelector("[data-mt-chart-tip]").textContent, /No numeric chart data/);
});
