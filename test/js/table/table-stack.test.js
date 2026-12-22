// jsdom tests for assets/js/modootoday/data/table-stack.js: roles and column labels of stack and dl tables, and
// tables that stack below 40rem by their shape. Run: npm test
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { run: load } = require("../support/module.js");

const HEAD = "<thead><tr><th>Key</th><th>Type</th><th>Default</th><th>Description</th></tr></thead>";
const BODY = "<tbody><tr><td><code>badges</code></td><td>boolean</td><td>true</td><td>Status badges</td></tr></tbody>";
const HEAD3 = "<thead><tr><th>Key</th><th>Default</th><th>Effect</th></tr></thead>";
const BODY3 = "<tbody><tr><td><code>navigation.badges</code></td><td>true</td><td>Status badges</td></tr></tbody>";

// jsdom has no layout: data-w is a wrapper's scrollWidth (clientWidth 100).
async function run(body, phone) {
  const w = new JSDOM(`<!doctype html><html><body><main class="mt-main">${body}</main></body></html>`, { runScripts: "outside-only" }).window;
  for (const el of w.document.querySelectorAll("[data-w]")) {
    Object.defineProperty(el, "scrollWidth", { value: +el.dataset.w });
    Object.defineProperty(el, "clientWidth", { value: 100 });
  }
  if (phone) {
    w.matchMedia = () => phone;
  }
  await load("data/table-stack.js", w);
  return w.document;
}

const media = (matches) => ({ matches, addEventListener(type, fn) {
  this.fire = () => fn({ matches: true });
} });

test("stack and dl tables get explicit roles, header labels on body cells, and the labelled flag", async () => {
  const d = await run(`<div class="mt-table"><table class="mt-table--stack">${HEAD}${BODY}</table></div>` +
    '<div class="mt-table"><table class="mt-table--dl"><tbody><tr><th scope="row">Key</th><td>Value</td></tr></tbody></table></div>');
  const [stack, dl] = d.querySelectorAll("table");
  assert.strictEqual(stack.getAttribute("role"), "table");
  assert.strictEqual(stack.hasAttribute("data-mt-labelled"), true);
  assert.deepStrictEqual([...stack.querySelectorAll("tbody td")].map((c) => c.dataset.label), ["Key", "Type", "Default", "Description"]);
  assert.deepStrictEqual([...stack.querySelectorAll("thead, tr, th")].map((e) => e.getAttribute("role")),
    ["rowgroup", "row", "columnheader", "columnheader", "columnheader", "columnheader", "row"]);
  assert.strictEqual(stack.querySelector("td").getAttribute("role"), "cell");
  assert.strictEqual(dl.querySelector("th").getAttribute("role"), "rowheader");
  assert.strictEqual(dl.querySelector("td").hasAttribute("data-label"), false, "no header row, no labels");
});

test("a plain table gets no roles or labels", async () => {
  const d = await run(`<div class="mt-table" data-w="300"><table>${HEAD3}${BODY3}</table></div>`);
  assert.strictEqual(d.querySelector("table").hasAttribute("role"), false);
  assert.strictEqual(d.querySelector("td").hasAttribute("data-label"), false);
});

test("below 40rem a table stacks by its shape: 3+ columns always, 2 columns only when the region scrolls", async () => {
  const two = "<thead><tr><th>Key</th><th>Effect</th></tr></thead><tbody><tr><td><code>badges</code></td><td>Status</td></tr></tbody>";
  const d = await run(`<div class="mt-table" data-w="300"><table id="wide">${HEAD3}${BODY3}</table></div>` +
    `<div class="mt-table" data-w="100"><table id="fits">${HEAD3}${BODY3}</table></div>` +
    `<div class="mt-table" data-w="100"><table id="four">${HEAD}${BODY}</table></div>` +
    `<div class="mt-table" data-w="300"><table id="two-wide">${two}</table></div>` +
    `<div class="mt-table" data-w="101"><table id="two-edge">${two}</table></div>` +
    `<div class="mt-table" data-w="100"><table id="two-fits">${two}</table></div>` +
    `<div class="mt-table" data-w="300"><table id="fixed" class="mt-table--fixed">${HEAD3}${BODY3}</table></div>`, media(true));
  const stacked = (id) => d.getElementById(id).matches(".mt-table--stack[data-mt-labelled][role=table]");
  assert.deepStrictEqual(["wide", "fits", "four", "two-wide", "two-edge", "two-fits", "fixed"].map(stacked), [true, true, true, true, true, false, false]);
  assert.deepStrictEqual([...d.querySelectorAll("#wide td")].map((c) => c.dataset.label), ["Key", "Default", "Effect"]);
});

test("a wide window stacks nothing until it narrows below 40rem", async () => {
  const phone = media(false);
  const d = await run(`<div class="mt-table" data-w="300"><table>${HEAD3}${BODY3}</table></div>`, phone);
  assert.strictEqual(d.querySelector("table").hasAttribute("data-mt-labelled"), false);
  phone.fire();
  assert.strictEqual(d.querySelector("table").classList.contains("mt-table--stack"), true);
});

test("columns count by colspan, and a table in a closed details is measured when it opens", async () => {
  const span = "<thead><tr><th>Key</th><th colspan=\"2\">Value</th></tr></thead><tbody><tr><td>a</td><td>b</td><td>c</td></tr></tbody>";
  const two = "<thead><tr><th>Key</th><th>Effect</th></tr></thead><tbody><tr><td><code>badges</code></td><td>Status</td></tr></tbody>";
  const d = await run(`<div class="mt-table" data-w="100"><table id="span">${span}</table></div>` +
    `<details id="d"><div class="mt-table" id="wrap"><table id="late">${two}</table></div></details>`, media(true));
  assert.strictEqual(d.getElementById("span").classList.contains("mt-table--stack"), true, "two cells spanning three columns");
  const late = d.getElementById("late");
  assert.strictEqual(late.classList.contains("mt-table--stack"), false, "closed: no width to judge");
  const wrap = d.getElementById("wrap");
  Object.defineProperty(wrap, "scrollWidth", { value: 300 });
  Object.defineProperty(wrap, "clientWidth", { value: 100 });
  const det = d.getElementById("d");
  det.open = true;
  det.dispatchEvent(new d.defaultView.Event("toggle"));
  assert.strictEqual(late.classList.contains("mt-table--stack"), true);
});


test("a header spanning columns labels each of them, and later cells keep their own header", async () => {
  const row = "<tbody><tr><th>r</th><td>a</td><td>b</td></tr><tr><td colspan=\"2\">ab</td><td>c</td></tr></tbody>";
  const d = await run('<div class="mt-table"><table id="kv" class="mt-table--stack"><thead><tr><th>Key</th><th colspan="2">Value</th>' +
    `</tr></thead>${row}</table></div><div class="mt-table"><table id="ab" class="mt-table--stack"><thead><tr><th colspan="2">A</th>` +
    `<th>B</th></tr></thead>${row}</table></div>`);
  const labels = (id) => [...d.querySelectorAll(`#${id} tbody td`)].map((c) => c.dataset.label);
  assert.deepStrictEqual(labels("kv"), ["Value", "Value", "Key", "Value"]);
  assert.deepStrictEqual(labels("ab"), ["A", "B", "A", "B"]);
});
