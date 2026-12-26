// jsdom tests for assets/js/modootoday/doc/backlinks-graph.js (adr:modootoday/20261225233503).
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { load, run } = require("../support/module.js");

test("backlinks-graph layout is deterministic and caps at 24 nodes with overflow count", async () => {
  const { layoutNodes, MAX_NODES } = await load("doc/backlinks-graph.js");
  assert.strictEqual(MAX_NODES, 24);
  const items = Array.from({ length: 27 }, (_, i) => ({ href: `/p/${String(i).padStart(2, "0")}/`, label: `Page ${i}` }));
  const r1 = layoutNodes([...items].reverse());
  const r2 = layoutNodes(items);
  assert.deepStrictEqual(r1, r2);
  assert.strictEqual(r1.nodes.length, 24);
  assert.strictEqual(r1.overflow, 3);
});

test("backlinks-graph renders SVG via createElementNS, keeps HTML list intact, and sets no inline style", async () => {
  const links = Array.from({ length: 26 }, (_, i) => `<li><a href="/n/${i}/">Note ${i}</a></li>`).join("");
  const html = `<!doctype html><html><body><nav class="mt-backlinks"><h2 id="mt-backlinks-title">Backlinks</h2>` +
    `<div class="mt-bl-graph" data-mt-bl-graph data-mt-bl-title="Center"></div>` +
    `<ul class="mt-backlinks-list">${links}</ul></nav></body></html>`;
  const w = new JSDOM(html, { url: "https://docs.example/center/" }).window;
  await run("doc/backlinks-graph.js", w);

  const svg = w.document.querySelector(".mt-bl-graph svg");
  assert.ok(svg);
  assert.strictEqual(svg.getAttribute("role"), "group");
  assert.strictEqual(svg.querySelectorAll(".mt-bl-node-link").length, 24);
  assert.strictEqual(svg.querySelectorAll(".mt-bl-edge").length, 24);
  assert.strictEqual(svg.getAttribute("style"), null);
  assert.strictEqual(w.document.querySelector(".mt-bl-more").textContent, "+2 more");
  assert.strictEqual(w.document.querySelectorAll(".mt-backlinks-list li").length, 26);
});
