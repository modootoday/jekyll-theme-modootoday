// jsdom tests for assets/js/modootoday/print/print.js and menu.js button keyboard navigation.
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { run } = require("../support/module.js");

const TWIN_OFF = '<details class="mt-menu mt-page-actions" data-mt-print-pending aria-hidden="true"><summary>Page actions</summary><ul>' +
  '<li hidden><button type="button" data-mt-print-act><span data-nosnippet>Print / Save as PDF</span></button></li></ul></details>';

const TWIN_ON = '<details class="mt-menu mt-page-actions" data-mt-twin="/guide/index.md"><summary>Page actions</summary><ul>' +
  '<li hidden><button type="button" data-mt-act="copy"><span data-nosnippet>Copy page</span></button></li>' +
  '<li><a href="/guide/index.md" type="text/markdown"><span data-nosnippet>View as Markdown</span></a></li>' +
  '<li hidden><button type="button" data-mt-print-act><span data-nosnippet>Print / Save as PDF</span></button></li></ul></details>';

const makeDom = (body, opts = {}) =>
  new JSDOM(`<!doctype html><html lang="${opts.lang || "en"}"${opts.dir ? ` dir="${opts.dir}"` : ""}><body>${body}</body></html>`, {
    url: "https://x.test/guide/",
  }).window;

test("print.js reveals twin-less menu and button, closes menu, and calls print() synchronously", async () => {
  const w = makeDom(TWIN_OFF);
  let calls = 0;
  let openDuringPrint = null;
  const menu = w.document.querySelector("details");
  const btn = w.document.querySelector("[data-mt-print-act]");
  w.print = () => {
    calls += 1;
    openDuringPrint = menu.open;
  };
  await run("print/print.js", w);
  assert.strictEqual(menu.hasAttribute("data-mt-print-pending"), false);
  assert.strictEqual(menu.hasAttribute("aria-hidden"), false);
  assert.strictEqual(menu.hidden, false);
  assert.strictEqual(btn.closest("li").hidden, false);
  menu.open = true;
  btn.click();
  assert.strictEqual(calls, 1);
  assert.strictEqual(openDuringPrint, false);
  assert.strictEqual(menu.open, false);
});

test("print.js stays hidden when window.print is unavailable", async () => {
  const w = makeDom(TWIN_OFF);
  Object.defineProperty(w, "print", { value: undefined, configurable: true });
  await run("print/print.js", w);
  const menu = w.document.querySelector("details");
  assert.strictEqual(menu.hasAttribute("data-mt-print-pending"), true);
  assert.strictEqual(menu.getAttribute("aria-hidden"), "true");
  assert.strictEqual(w.document.querySelector("[data-mt-print-act]").closest("li").hidden, true);
});

test("print.js unhides print item inside twin-present menu without touching twin items", async () => {
  const w = makeDom(TWIN_ON, { lang: "ar", dir: "rtl" });
  let calls = 0;
  w.print = () => { calls += 1; };
  await run("print/print.js", w);
  const menu = w.document.querySelector("details");
  const copyLi = w.document.querySelector('[data-mt-act="copy"]').closest("li");
  const printBtn = w.document.querySelector("[data-mt-print-act]");
  assert.strictEqual(menu.hidden, false);
  assert.strictEqual(copyLi.hidden, true);
  assert.strictEqual(printBtn.closest("li").hidden, false);
  printBtn.click();
  assert.strictEqual(calls, 1);
});

test("menu.js navigates across links and visible buttons, skipping hidden items", async () => {
  const w = makeDom(TWIN_ON);
  w.print = () => {};
  await run("print/print.js", w);
  await run("chrome/menu.js", w);
  const menu = w.document.querySelector("details");
  const summary = menu.querySelector("summary");
  const link = menu.querySelector("ul a");
  const printBtn = menu.querySelector("[data-mt-print-act]");
  const key = (el, k) => el.dispatchEvent(new w.KeyboardEvent("keydown", { key: k, bubbles: true }));

  summary.focus();
  key(summary, "ArrowDown");
  assert.strictEqual(menu.open, true);
  assert.strictEqual(w.document.activeElement, link);
  key(link, "ArrowDown");
  assert.strictEqual(w.document.activeElement, printBtn);
  key(printBtn, "ArrowDown");
  assert.strictEqual(w.document.activeElement, link, "wraps past hidden copy button");
  key(link, "End");
  assert.strictEqual(w.document.activeElement, printBtn);
  key(printBtn, "Home");
  assert.strictEqual(w.document.activeElement, link);
  key(link, "ArrowUp");
  assert.strictEqual(w.document.activeElement, printBtn);
  key(printBtn, "Escape");
  assert.strictEqual(menu.open, false);
  assert.strictEqual(w.document.activeElement, summary);
});
