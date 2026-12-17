// jsdom test for synced and remembered tabs in assets/js/modootoday/structure/tabs.js (adr:modootoday/20261217045130).
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { run } = require("../support/module.js");

const group = (names, attrs = "") => `<section data-tabs${attrs}>` + names.map((n) => `<h3>${n}</h3><pre><code>${n}</code></pre>`).join("") + "</section>";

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
  return { dom, d, groups, picked, key };
}

test("groups with the same names switch together, in any order", async () => {
  const { groups, picked } = await load(group(["macOS", "Linux"]) + group(["Linux", "macOS"]) + group(["macOS", "Windows"]));
  groups[0][1].click();
  assert.deepStrictEqual(picked(), ["Linux", "Linux", "macOS"]);
});

test("the keyboard syncs too, and only the focused tab takes focus", async () => {
  const { d, groups, picked, key } = await load(group(["A", "B"]) + group(["A", "B"]));
  groups[1][0].focus();
  key(groups[1][0], "End");
  assert.deepStrictEqual(picked(), ["B", "B"]);
  assert.strictEqual(d.activeElement, groups[1][1]);
  assert.strictEqual(groups[0][1].tabIndex, 0);
  assert.strictEqual(groups[0][0].tabIndex, -1);
});

test("an explicit group key syncs different name sets by name", async () => {
  const { groups, picked } = await load(group(["npm", "pnpm"], ' data-tabs-group="pm"') + group(["npm", "pnpm", "yarn"], ' data-tabs-group="pm"') + group(["npm", "pnpm"], ' data-tabs-group="other"'));
  groups[1][1].click();
  assert.deepStrictEqual(picked(), ["pnpm", "pnpm", "npm"]);
  groups[1][2].click();
  assert.deepStrictEqual(picked(), ["pnpm", "yarn", "npm"], "a group without the name keeps its tab");
});

test("the choice is stored under the key and restored on the next page", async () => {
  const one = await load(group(["macOS", "Linux"]));
  one.groups[0][1].click();
  const stored = Object.fromEntries(Object.keys(one.dom.window.localStorage).map((k) => [k, one.dom.window.localStorage.getItem(k)]));
  assert.deepStrictEqual(stored, { "mt-tabs:Linux\u001fmacOS": "Linux" });
  const two = await load(group(["Linux", "macOS"]), { saved: stored });
  assert.deepStrictEqual(two.picked(), ["Linux"]);
  const panels = two.groups[0].map((t) => two.d.getElementById(t.getAttribute("aria-controls")).hidden);
  assert.deepStrictEqual(panels, [false, true]);
});

test("a stored name the group lacks falls back to the first tab", async () => {
  const { picked } = await load(group(["A", "B"], ' data-tabs-group="k"'), { saved: { "mt-tabs:k": "Z" } });
  assert.deepStrictEqual(picked(), ["A"]);
});

test("tabs_sync page syncs without storage; false keeps groups apart", async () => {
  const page = await load(group(["A", "B"], ' data-tabs-sync="page"') + group(["A", "B"], ' data-tabs-sync="page"'), { saved: { "mt-tabs:A\u001fB": "B" } });
  assert.deepStrictEqual(page.picked(), ["A", "A"], "page mode ignores the stored pick");
  page.groups[0][1].click();
  assert.deepStrictEqual(page.picked(), ["B", "B"]);
  assert.strictEqual(page.dom.window.localStorage.getItem("mt-tabs:A\u001fB"), "B", "unchanged from the seed");
  page.dom.window.localStorage.clear();
  page.groups[0][0].click();
  assert.strictEqual(page.dom.window.localStorage.length, 0);
  const off = await load(group(["A", "B"], ' data-tabs-sync="false"') + group(["A", "B"], ' data-tabs-sync="false"'));
  off.groups[0][1].click();
  assert.deepStrictEqual(off.picked(), ["B", "A"]);
});

test("without storage (opaque origin) tabs still sync on the page", async () => {
  const { groups, picked } = await load(group(["A", "B"]) + group(["A", "B"]), { url: "about:blank" });
  groups[0][1].click();
  assert.deepStrictEqual(picked(), ["B", "B"]);
});
