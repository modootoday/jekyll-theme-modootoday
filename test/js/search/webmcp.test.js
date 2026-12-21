// jsdom tests for WebMCP error handling, blank queries, declarative-only agentInvoked, and shard fallback. Run: npm test
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { run } = require("../support/module.js");

const DOCS = [{ title: "Guide", url: "/guide/", lang: "en", text: "Static search guide." }];

test("webmcp registerTool failure resets state and execute handles null/blank queries", async () => {
  let calls = 0;
  let captured;
  const w = new JSDOM("<!doctype html><html><body></body></html>", { url: "https://x.test/" }).window;
  const mc = {
    registerTool(tool) {
      calls++;
      if (calls === 1) throw new Error("denied");
      captured = tool;
    },
  };
  const { register } = await import("../../../assets/js/modootoday/chrome/webmcp.js");
  const runQ = async (q) => ({ content: [{ type: "text", text: q }] });
  assert.strictEqual(register({ doc: { modelContext: mc }, runQ }), false);
  const doc = { modelContext: mc };
  const ac = new w.AbortController();
  const form = w.document.createElement("form");
  const formInput = w.document.createElement("input");
  formInput.value = "guide";
  assert.strictEqual(register({ doc, form, formInput, runQ, signal: ac.signal }), true);
  assert.strictEqual(doc.mtWebmcpRegistered, undefined);
  assert.strictEqual(register({ doc, runQ }), false);
  ac.abort();
  let abortedCalled = false;
  const aev = new w.Event("submit", { cancelable: true });
  aev.agentInvoked = true;
  aev.respondWith = () => { abortedCalled = true; };
  form.dispatchEvent(aev);
  assert.strictEqual(abortedCalled, false);
  assert.deepStrictEqual(await captured.execute(null), { content: [{ type: "text", text: "[]" }] });
  assert.deepStrictEqual(await captured.execute({ query: "   " }), { content: [{ type: "text", text: "[]" }] });
  assert.deepStrictEqual(await captured.execute({ query: "guide" }), { content: [{ type: "text", text: "guide" }] });
});

test("search.js falls back from failing language shard to root search.json and handles declarative-only agentInvoked", async () => {
  const html = '<!doctype html><html lang="ko"><body><search class="mt-search" data-index="/ko/search.json" data-webmcp hidden>' +
    '<input type="search"><ul class="mt-search-results"></ul></search>' +
    '<form class="mt-search-form"><input id="q" type="search" value="guide"></form></body></html>';
  const w = new JSDOM(html, { url: "https://x.test/ko/" }).window;
  const seen = [];
  w.fetch = async (url) => {
    seen.push(url);
    if (url === "/ko/search.json") return { ok: false, status: 404, json: async () => [] };
    return { ok: true, status: 200, json: async () => DOCS };
  };
  await run("chrome/search.js", w);
  await new Promise((r) => setTimeout(r, 20));
  assert.deepStrictEqual(seen, ["/ko/search.json", "/search.json"]);

  // Declarative-only agentInvoked without doc.modelContext.registerTool.
  const form = w.document.querySelector(".mt-search-form");
  const ev = new w.Event("submit", { cancelable: true });
  let promised;
  ev.agentInvoked = true;
  ev.respondWith = (p) => { promised = p; };
  form.dispatchEvent(ev);
  const res = await promised;
  assert.strictEqual(ev.defaultPrevented, true);
  assert.strictEqual(JSON.parse(res.content[0].text)[0].title, "Guide");

  // Blank agent query returns [].
  const blank = await w.document.querySelector(".mt-search").mtSearchAgent("   ");
  assert.strictEqual(blank.content[0].text, "[]");
});

test("search-keys + search.js fire respondWith exactly once for declarative-only webmcp and ignore agentInvoked when disabled", async () => {
  const mk = async (attrs) => {
    const html = `<!doctype html><html lang="en"><body><search class="mt-search" data-index="/search.json"${attrs} hidden>` +
      `<input type="search"><ul class="mt-search-results"></ul></search>` +
      `<form class="mt-search-form"><input type="search" value="guide"></form></body></html>`;
    const w = new JSDOM(html, { url: "https://x.test/" }).window;
    w.fetch = async () => ({ ok: true, status: 200, json: async () => DOCS });
    await run("chrome/search-keys.js", w);
    const form = w.document.querySelector(".mt-search-form");
    form.dispatchEvent(new w.FocusEvent("focusin", { bubbles: true }));
    await new Promise((r) => setTimeout(r, 30));
    let calls = 0;
    const ev = new w.Event("submit", { cancelable: true });
    ev.agentInvoked = true;
    ev.respondWith = () => { calls++; };
    form.dispatchEvent(ev);
    return { calls, prevented: ev.defaultPrevented };
  };
  const on = await mk(" data-webmcp");
  assert.strictEqual(on.prevented, true);
  assert.strictEqual(on.calls, 1);
  const off = await mk("");
  assert.strictEqual(off.prevented, false);
  assert.strictEqual(off.calls, 0);
});
