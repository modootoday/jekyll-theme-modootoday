// jsdom tests for assets/js/modootoday/chrome/search-keys.js: it shows the box at once and imports chrome/search.js only on
// first use (focus, / or Ctrl+K), so a visit that never searches loads no search code. Run: npm test
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { run } = require("../support/module.js");

const INDEX = [{ title: "Install", url: "/install/", lang: "en", text: "Add the gem." }];

async function page() {
  const html = '<!doctype html><html lang="en"><body><p id="p">x</p><a id="after" href="#">after</a><search class="mt-search" data-index="/search.json" hidden>' +
    '<input type="search"><ul class="mt-search-results"></ul></search></body></html>';
  const w = new JSDOM(html, { url: "https://x.test/" }).window;
  let fetched = 0;
  w.fetch = async () => {
    fetched++;
    return { json: async () => JSON.parse(JSON.stringify(INDEX)) };
  };
  await run("chrome/search-keys.js", w);
  const box = w.document.querySelector(".mt-search");
  const input = box.querySelector("input");
  const settle = () => new Promise((r) => setTimeout(r, 20));
  return { w, box, input, settle, fetched: () => fetched };
}

test("the box shows at once; search.js and the index wait for the first focus", async () => {
  const { box, input, settle, fetched } = await page();
  assert.strictEqual(box.hidden, false);
  assert.strictEqual(box.mtRender, undefined);
  assert.strictEqual(fetched(), 0);
  input.dispatchEvent(new input.ownerDocument.defaultView.FocusEvent("focus"));
  await settle();
  assert.strictEqual(typeof box.mtRender, "function");
  assert.strictEqual(fetched(), 1);
  input.value = "install";
  input.dispatchEvent(new input.ownerDocument.defaultView.Event("input"));
  await settle();
  assert.deepStrictEqual([...box.querySelectorAll(".mt-search-title")].map((e) => e.textContent), ["Install"]);
});

test("/ outside a field focuses the box and starts the search; Esc clears it", async () => {
  const { w, box, input, settle } = await page();
  w.document.getElementById("p").dispatchEvent(new w.KeyboardEvent("keydown", { key: "/", bubbles: true }));
  await settle();
  assert.strictEqual(w.document.activeElement, input);
  assert.strictEqual(typeof box.mtRender, "function");
  input.value = "install";
  input.dispatchEvent(new w.Event("input"));
  await settle();
  input.dispatchEvent(new w.KeyboardEvent("keydown", { key: "Escape", bubbles: true }));
  assert.strictEqual(input.value, "");
  assert.strictEqual(box.querySelectorAll("li").length, 0);
});

test("Tab out of the box closes the results, and focus back in shows them again", async () => {
  const { w, box, input } = await page();
  const out = box.querySelector("ul");
  const after = w.document.getElementById("after");
  input.dispatchEvent(new w.FocusEvent("focusout", { bubbles: true, relatedTarget: after }));
  assert.strictEqual(out.hidden, true);
  input.dispatchEvent(new w.FocusEvent("focusin", { bubbles: true }));
  assert.strictEqual(out.hidden, false);
  input.dispatchEvent(new w.FocusEvent("focusout", { bubbles: true, relatedTarget: null }));
  assert.strictEqual(out.hidden, false, "a click elsewhere leaves the list for a link that takes no focus");
});

test("?q= hydrates and renders live results on a search page form", async () => {
  const html = '<!doctype html><html lang="en"><body><search class="mt-search" data-index="/search.json" hidden>' +
    '<input type="search"><ul class="mt-search-results"></ul></search>' +
    '<form class="mt-search-form" action="https://duckduckgo.com/"><input id="mt-search-q" type="search" name="q"></form></body></html>';
  const w = new JSDOM(html, { url: "https://x.test/search/?q=install" }).window;
  w.fetch = async () => ({ json: async () => JSON.parse(JSON.stringify(INDEX)) });
  await run("chrome/search-keys.js", w);
  await new Promise((r) => setTimeout(r, 40));
  const formInput = w.document.getElementById("mt-search-q");
  assert.strictEqual(formInput.value, "install");
  assert.deepStrictEqual(
    [...w.document.querySelectorAll(".mt-search-page-results .mt-search-title")].map((e) => e.textContent),
    ["Install"],
  );
});

test("/ is left alone when another handler took it, an IME composes, or it is typed in a shadow DOM field", async () => {
  const { w, input } = await page();
  const p = w.document.getElementById("p");
  const taken = new w.KeyboardEvent("keydown", { key: "/", bubbles: true, cancelable: true });
  p.addEventListener("keydown", (e) => e.preventDefault(), { once: true });
  p.dispatchEvent(taken);
  assert.notStrictEqual(w.document.activeElement, input);
  p.dispatchEvent(new w.KeyboardEvent("keydown", { key: "/", bubbles: true, isComposing: true }));
  assert.notStrictEqual(w.document.activeElement, input);
  const host = w.document.createElement("div");
  w.document.body.append(host);
  const field = host.attachShadow({ mode: "open" }).appendChild(w.document.createElement("input"));
  field.dispatchEvent(new w.KeyboardEvent("keydown", { key: "/", bubbles: true, composed: true }));
  assert.notStrictEqual(w.document.activeElement, input, "typing / in a field inside a shadow root");
  p.dispatchEvent(new w.KeyboardEvent("keydown", { key: "/", bubbles: true }));
  assert.strictEqual(w.document.activeElement, input);
});

test("webmcp registers search_site on document.modelContext only and handles agentInvoked", async () => {
  const html = '<!doctype html><html lang="en"><body><search class="mt-search" data-index="/search.json" data-webmcp hidden>' +
    '<input type="search"><ul class="mt-search-results"></ul></search>' +
    '<form class="mt-search-form" action="https://duckduckgo.com/"><input id="mt-search-q" type="search" name="q" value="install"></form></body></html>';
  const w = new JSDOM(html, { url: "https://x.test/search/" }).window;
  let tool;
  w.document.modelContext = { registerTool: (t) => { tool = t; } };
  let legacyCalled = false;
  Object.defineProperty(w.navigator, "modelContext", { value: { registerTool: () => { legacyCalled = true; } }, configurable: true });
  w.fetch = async () => ({ json: async () => JSON.parse(JSON.stringify(INDEX)) });
  await run("chrome/search-keys.js", w);
  await new Promise((r) => setTimeout(r, 40));
  assert.strictEqual(legacyCalled, false);
  assert.strictEqual(tool.name, "search_site");
  assert.strictEqual(tool.annotations.readOnlyHint, true);
  const res = await tool.execute({ query: "install" });
  const hits = JSON.parse(res.content[0].text);
  assert.strictEqual(hits[0].url, "/install/");
  let promised;
  const ev = new w.Event("submit", { bubbles: true, cancelable: true });
  ev.agentInvoked = true;
  ev.respondWith = (p) => { promised = p; };
  w.document.querySelector(".mt-search-form").dispatchEvent(ev);
  assert.strictEqual(ev.defaultPrevented, true);
  const formHits = JSON.parse((await promised).content[0].text);
  assert.strictEqual(formHits[0].title, "Install");
});
