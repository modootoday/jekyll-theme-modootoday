// jsdom test for exclusive disclosure groups in assets/js/modootoday/structure/accordion.js (adr:modootoday/20261220181503).
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { run } = require("../support/module.js");

const acc = (names, attrs = "") =>
  `<section data-c="accordion"${attrs}>` +
  names.map((n) => `<h3>${n}</h3><p>Body ${n}</p>`).join("") +
  "</section>";

async function load(body) {
  const dom = new JSDOM(`<!doctype html><html><body>${body}</body></html>`, { runScripts: "outside-only" });
  await run("structure/accordion.js", dom.window);
  const d = dom.window.document;
  const triggers = [...d.querySelectorAll("button.mt-accordion-trigger")];
  const open = () => triggers.map((b) => b.getAttribute("aria-expanded") === "true");
  const hidden = () => triggers.map((b) => d.getElementById(b.getAttribute("aria-controls")).hidden);
  return { triggers, open, hidden };
}

test("default accordions allow multiple panels open simultaneously", async () => {
  const { triggers, open, hidden } = await load(acc(["A", "B"]));
  triggers[0].click();
  triggers[1].click();
  assert.deepStrictEqual(open(), [true, true]);
  assert.deepStrictEqual(hidden(), [false, false]);
});

test("data-accordion-exclusive='true' scopes mutual exclusion to its section", async () => {
  const { triggers, open, hidden } = await load(
    acc(["A", "B"], ' data-accordion-exclusive="true"') +
      acc(["C", "D"], ' data-accordion-exclusive="true"')
  );
  triggers[0].click();
  triggers[2].click();
  assert.deepStrictEqual(open(), [true, false, true, false]);
  triggers[1].click();
  assert.deepStrictEqual(open(), [false, true, true, false]);
  assert.deepStrictEqual(hidden(), [true, false, false, true]);
});

test("named exclusive group coordinates across accordion sections without touching others", async () => {
  const { triggers, open } = await load(
    acc(["A", "B"], ' data-accordion-exclusive="shared"') +
      acc(["C"], ' data-accordion-exclusive="shared"') +
      acc(["D"], ' data-accordion-exclusive="other"') +
      acc(["E"], ' data-accordion-exclusive="false"')
  );
  triggers[0].click();
  triggers[3].click();
  triggers[4].click();
  assert.deepStrictEqual(open(), [true, false, false, true, true]);
  triggers[2].click();
  assert.deepStrictEqual(open(), [false, false, true, true, true]);
  triggers[2].click();
  assert.deepStrictEqual(open(), [false, false, false, true, true]);
});
