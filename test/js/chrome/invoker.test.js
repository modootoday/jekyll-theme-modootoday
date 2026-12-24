// jsdom tests for assets/js/modootoday/chrome/invoker.js (adr:modootoday/20261224135005).
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { run } = require("../support/module.js");

test("invoker falls back for show-modal, close, and popover commands when native support is absent", async () => {
  const html = '<!doctype html><html><body>' +
    '<button id="open-dlg" commandfor="dlg" command="show-modal">Open</button>' +
    '<button id="close-dlg" commandfor="dlg" command="close">Close</button>' +
    '<dialog id="dlg"></dialog>' +
    '<button id="tog-pop" commandfor="pop" command="toggle-popover">Toggle</button>' +
    '<div id="pop"></div>' +
    '</body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  const dlg = w.document.getElementById("dlg");
  const pop = w.document.getElementById("pop");
  let events = [];
  dlg.open = false;
  dlg.showModal = () => { dlg.open = true; events.push("showModal"); };
  dlg.close = () => { dlg.open = false; events.push("close"); };
  pop.togglePopover = () => { events.push("togglePopover"); };

  await run("chrome/invoker.js", w);
  w.document.getElementById("open-dlg").click();
  w.document.getElementById("close-dlg").click();
  w.document.getElementById("tog-pop").click();
  assert.deepStrictEqual(events, ["showModal", "close", "togglePopover"]);
});

test("invoker is a no-op when native commandForElement exists and avoids double-firing popovertarget", async () => {
  const html = '<!doctype html><html><body>' +
    '<button id="b1" commandfor="d1" command="show-modal">Open</button><dialog id="d1"></dialog></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  Object.defineProperty(w.HTMLButtonElement.prototype, "commandForElement", { get: () => null, configurable: true });
  let called = 0;
  w.document.getElementById("d1").showModal = () => { called++; };
  await run("chrome/invoker.js", w);
  w.document.getElementById("b1").click();
  assert.strictEqual(called, 0);

  const w2 = new JSDOM('<!doctype html><html><body><button id="bp" commandfor="pp" command="show-popover" popovertarget="pp">Pop</button><div id="pp"></div></body></html>', { url: "https://docs.example/" }).window;
  Object.defineProperty(w2.HTMLElement.prototype, "popover", { get: () => "auto", configurable: true });
  let popCalled = 0;
  w2.document.getElementById("pp").showPopover = () => { popCalled++; };
  await run("chrome/invoker.js", w2);
  w2.document.getElementById("bp").click();
  assert.strictEqual(popCalled, 0, "native popovertarget handles the button");
});
