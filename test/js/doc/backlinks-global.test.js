// jsdom tests for assets/js/modootoday/doc/backlinks-global.js (adr:modootoday/20261227203501).
const test = require("node:test");
const assert = require("node:assert/strict");
const { JSDOM } = require("jsdom");
const { load } = require("../support/module.js");

test("backlinks-global caps nodes at 120, drops unsafe URLs, and computes overflow", async () => {
  const { MAX_GLOBAL_NODES, parseGlobalPayload } = await load("doc/backlinks-global.js");
  const nodes = Array.from({ length: 125 }, (_, i) => ({ url: `/p/${i}/`, title: `Page ${i}` }));
  nodes.push({ url: "javascript:alert(1)", title: "Bad" });
  const dom = new JSDOM(`<div data-mt-bl-global='${JSON.stringify({ nodes, edges: [[0, 1], [1, 124]] })}'></div>`);
  const mount = dom.window.document.querySelector("div");
  const parsed = parseGlobalPayload(mount);
  assert.equal(MAX_GLOBAL_NODES, 120);
  assert.equal(parsed.nodes.length, 120);
  assert.equal(parsed.overflow, 5);
  assert.deepEqual(parsed.edges, [[0, 1]]);
});

test("backlinks-global renders SVG via createElementNS, fallback list, and live filter with zero inline styles", async () => {
  const { mountGlobal } = await load("doc/backlinks-global.js");
  const payload = {
    nodes: [
      { url: "/alpha/", title: "Alpha Guide" },
      { url: "/beta/", title: "Beta API" },
      { url: "/gamma/", title: "Gamma Note" },
    ],
    edges: [[0, 1], [1, 2]],
    overflow: 2,
  };
  const dom = new JSDOM(`<!doctype html><html><body><div class="mt-bl-graph" data-mt-bl-graph data-mt-bl-mode="global" data-mt-bl-title="Site" data-mt-bl-global='${JSON.stringify(payload)}'></div></body></html>`);
  const doc = dom.window.document;
  const mount = doc.querySelector(".mt-bl-graph");
  mountGlobal(mount);

  const svg = mount.querySelector("svg.mt-bl-svg-global");
  assert.ok(svg);
  assert.equal(svg.getAttribute("style"), null);
  assert.equal(svg.querySelectorAll(".mt-bl-node-link").length, 3);
  assert.equal(svg.querySelectorAll(".mt-bl-edge").length, 2);
  assert.equal(mount.querySelectorAll(".mt-bl-global-list li").length, 3);
  assert.equal(mount.querySelector(".mt-bl-more").textContent, "+2 more");

  const filter = mount.querySelector("input.mt-bl-filter");
  assert.equal(filter.placeholder, "Filter pages…");
  assert.equal(filter.getAttribute("aria-label"), "Filter graph pages");
  filter.value = "alpha";
  filter.dispatchEvent(new dom.window.Event("input"));
  const nodes = [...svg.querySelectorAll(".mt-bl-node-link")];
  assert.equal(nodes[0].classList.contains("mt-bl-filtered"), false);
  assert.equal(nodes[1].classList.contains("mt-bl-filtered"), true);
  assert.equal(nodes[2].classList.contains("mt-bl-filtered"), true);
  assert.equal(mount.querySelectorAll(".mt-bl-global-list li")[0].hidden, false);
  assert.equal(mount.querySelectorAll(".mt-bl-global-list li")[1].hidden, true);
  assert.equal(svg.querySelectorAll(".mt-bl-edge")[0].classList.contains("mt-bl-filtered"), true);
});

test("backlinks-global reads localized filter placeholder and aria-label", async () => {
  const { mountGlobal } = await load("doc/backlinks-global.js");
  const payload = { nodes: [{ url: "/a/", title: "Alpha" }], edges: [] };
  const dom = new JSDOM(`<!doctype html><html><body><div class="mt-bl-graph" data-mt-bl-graph data-mt-bl-mode="global" data-mt-bl-title="사이트" data-label-filter-placeholder="페이지 필터…" data-label-filter-aria="그래프 페이지 필터" data-mt-bl-global='${JSON.stringify(payload)}'></div></body></html>`);
  const mount = dom.window.document.querySelector(".mt-bl-graph");
  mountGlobal(mount);

  const filter = mount.querySelector("input.mt-bl-filter");
  assert.equal(filter.placeholder, "페이지 필터…");
  assert.equal(filter.getAttribute("aria-label"), "그래프 페이지 필터");
});

test("layoutGlobalNodes is deterministic", async () => {
  const { layoutGlobalNodes } = await load("doc/backlinks-global.js");
  const input = [{ url: "/a/", title: "A" }, { url: "/b/", title: "B" }];
  assert.deepEqual(layoutGlobalNodes(input), layoutGlobalNodes(input));
});
