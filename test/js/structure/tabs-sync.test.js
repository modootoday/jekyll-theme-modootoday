// jsdom test for synced and remembered tabs in assets/js/modootoday/structure/tabs.js (adr:modootoday/20261217045130):
// group: always syncs on the page, tabs_sync: page adds matching names, true adds storage scoped by the site's base path.
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { run } = require("../support/module.js");

const group = (names, attrs = "") => `<section data-tabs${attrs}>` + names.map((n) => `<h3>${n}</h3><pre><code>${n}</code></pre>`).join("") + "</section>";
const KEEP = ' data-tabs-sync="true" data-tabs-scope="/docs"';

async function load(body, { url = "https://example.test/", saved } = {}) {
  const dom = new JSDOM(`<!doctype html><html><body>${body}</body></html>`, { url, runScripts: "outside-only" });
  if (saved) {
    Object.entries(saved).forEach(([k, v]) => dom.window.localStorage.setItem(k, v));
  }
  await run("structure/tabs.js", dom.window);
  const d = dom.window.document;
  const groups = [...d.querySelectorAll("[role=tablist]")].map((l) => [...l.querySelectorAll("[role=tab]")]);
  const picked = () => groups.map((g) => g.find((t) => t.getAttribute("aria-selected") == "true").textContent);
  const key = (el, k) => el.dispatchEvent(new dom.window.KeyboardEvent("keydown", { key: k, bubbles: true }));
  const stored = () => Object.fromEntries(Object.keys(dom.window.localStorage).map((k) => [k, dom.window.localStorage.getItem(k)]));
  return { dom, d, groups, picked, key, stored };
}

test("by default groups with the same names stay apart and nothing is stored", async () => {
  const { groups, picked, stored } = await load(group(["macOS", "Linux"]) + group(["macOS", "Linux"]));
  groups[0][1].click();
  assert.deepStrictEqual(picked(), ["Linux", "macOS"]);
  assert.deepStrictEqual(stored(), {});
});

test("an explicit group key syncs on the page by default, by name, without storage", async () => {
  const { groups, picked, stored } = await load(group(["npm", "pnpm"], ' data-tabs-group="pm"') + group(["npm", "pnpm", "yarn"], ' data-tabs-group="pm"') + group(["npm", "pnpm"], ' data-tabs-group="other"'));
  groups[1][1].click();
  assert.deepStrictEqual(picked(), ["pnpm", "pnpm", "npm"]);
  groups[1][2].click();
  assert.deepStrictEqual(picked(), ["pnpm", "yarn", "npm"], "a group without the name keeps its tab");
  assert.deepStrictEqual(stored(), {});
});

test("tabs_sync page adds matching names, in any order, and the keyboard syncs too", async () => {
  const s = ' data-tabs-sync="page"';
  const { d, groups, picked, key, stored } = await load(group(["macOS", "Linux"], s) + group(["Linux", "macOS"], s) + group(["macOS", "Windows"], s));
  groups[0][1].click();
  assert.deepStrictEqual(picked(), ["Linux", "Linux", "macOS"]);
  groups[1][0].focus();
  key(groups[1][0], "End");
  assert.deepStrictEqual(picked(), ["macOS", "macOS", "macOS"]);
  assert.strictEqual(d.activeElement, groups[1][1]);
  assert.strictEqual(groups[0][0].tabIndex, 0);
  assert.deepStrictEqual(stored(), {});
});

test("tabs_sync true stores the pick under the site's base path and restores it", async () => {
  const one = await load(group(["macOS", "Linux"], KEEP));
  one.groups[0][1].click();
  assert.deepStrictEqual(one.stored(), { "mt-tabs:/docs:Linux\u001fmacOS": "Linux" });
  const two = await load(group(["Linux", "macOS"], KEEP), { saved: one.stored() });
  assert.deepStrictEqual(two.picked(), ["Linux"]);
  const panels = two.groups[0].map((t) => two.d.getElementById(t.getAttribute("aria-controls")).hidden);
  assert.deepStrictEqual(panels, [false, true]);
  const other = await load(group(["macOS", "Linux"], ' data-tabs-sync="true" data-tabs-scope="/blog"'), { saved: one.stored() });
  assert.deepStrictEqual(other.picked(), ["macOS"], "another project site on the origin keeps its own pick");
});

test("a stored name the group lacks falls back to the first tab", async () => {
  const { picked } = await load(group(["A", "B"], ' data-tabs-group="k"' + KEEP), { saved: { "mt-tabs:/docs:k": "Z" } });
  assert.deepStrictEqual(picked(), ["A"]);
});

test("without storage (opaque origin) tabs still sync on the page", async () => {
  const { groups, picked } = await load(group(["A", "B"], KEEP) + group(["A", "B"], KEEP), { url: "about:blank" });
  groups[0][1].click();
  assert.deepStrictEqual(picked(), ["B", "B"]);
});
