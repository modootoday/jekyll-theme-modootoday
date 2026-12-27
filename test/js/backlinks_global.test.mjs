import test from "node:test";
import assert from "node:assert/strict";
import { createRequire } from "node:module";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const require = createRequire(import.meta.url);
const { JSDOM } = require("jsdom");
const __dirname = path.dirname(fileURLToPath(import.meta.url));
const GLOBAL_URL = pathToFileURL(path.join(__dirname, "../../assets/js/modootoday/doc/backlinks-global.js")).href;
const { MAX_GLOBAL_NODES, parseGlobalPayload, layoutGlobalNodes, mountGlobal } = await import(GLOBAL_URL);

test("backlinks-global caps nodes at 120, drops unsafe URLs, and computes overflow", () => {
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

test("backlinks-global renders SVG via createElementNS, fallback list, and live filter with zero inline styles", () => {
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

test("layoutGlobalNodes is deterministic", () => {
  const input = [{ url: "/a/", title: "A" }, { url: "/b/", title: "B" }];
  assert.deepEqual(layoutGlobalNodes(input), layoutGlobalNodes(input));
});
