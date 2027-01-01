// Tests for lazy zero-result search query reporter (adr:modootoday/20270101070004).
const test = require("node:test");
const assert = require("node:assert/strict");
const path = require("node:path");
const { pathToFileURL } = require("node:url");

const ROOT = path.resolve(__dirname, "../../..");
const load = (rel) => import(pathToFileURL(path.join(ROOT, rel)).href);

function fakeWin() {
  let nextId = 1;
  const timers = new Map();
  const fetches = [];
  const win = {
    location: { search: "" },
    fetch(url, opts) {
      fetches.push({ url, opts });
      return Promise.resolve({ ok: true, json: () => Promise.resolve([]) });
    },
    setTimeout(fn) {
      const id = nextId++;
      timers.set(id, fn);
      return id;
    },
    clearTimeout(id) {
      timers.delete(id);
    },
    flushAll() {
      const fns = [...timers.values()];
      timers.clear();
      for (const fn of fns) { fn(); }
    },
    pendingCount() { return timers.size; },
    fetches,
  };
  return win;
}

function fakeSearchDom(win, dataset = {}, indexData = [{ title: "Home", url: "/", text: "alpha guide" }]) {
  const mkEl = (tag) => {
    const listeners = {};
    return {
      tagName: tag.toUpperCase(),
      className: "",
      textContent: "",
      value: "",
      dataset: {},
      children: [],
      hidden: true,
      append(...nodes) { this.children.push(...nodes); },
      addEventListener(type, fn) { (listeners[type] ||= []).push(fn); },
      hasAttribute(k) { return k in this.attrs; },
      attrs: {},
      querySelector() { return null; },
    };
  };
  const input = mkEl("input");
  const out = mkEl("ul");
  const box = mkEl("search");
  box.dataset = { index: "/search.json", ...dataset };
  box.querySelector = (sel) => (sel === "input" ? input : sel === "ul" ? out : null);
  const doc = {
    defaultView: win,
    documentElement: { lang: "en" },
    createElement: mkEl,
    querySelector: (sel) => (sel === ".mt-search" ? box : null),
  };
  box.ownerDocument = doc;
  const origFetch = win.fetch.bind(win);
  win.fetch = (url, opts) => {
    if (String(url).endsWith("/search.json")) {
      return Promise.resolve({ ok: true, json: () => Promise.resolve(indexData) });
    }
    return origFetch(url, opts);
  };
  return { doc, box, input, out };
}

test("safeZeroEndpoint allows valid relative and https URLs and rejects unsafe inputs", async () => {
  const { safeZeroEndpoint } = await load("assets/js/modootoday/chrome/search/zero.js");
  assert.equal(safeZeroEndpoint("/api/search-zero"), "/api/search-zero");
  assert.equal(safeZeroEndpoint("/api/zero?v=1"), "/api/zero?v=1");
  assert.equal(safeZeroEndpoint("https://analytics.example.com/zero"), "https://analytics.example.com/zero");
  for (const bad of [
    "", null, "http://analytics.example.com/zero", "javascript:alert(1)",
    "data:text/plain,x", "//evil.example/zero", "/api/../secret", "/api/a\\b",
    "/api/%2e%2e/secret", "/api/%5cevil", "/api/%ZZbad",
    "https://@example.com/zero", "https://:@example.com/zero",
    "https://user:pass@example.com/zero", "https://example.com/zero\nX: 1", "/api/has space",
  ]) {
    assert.equal(safeZeroEndpoint(bad), "", `expected rejection for ${JSON.stringify(bad)}`);
  }
});

test("createZeroReporter debounces, cancels, deduplicates, truncates at 80 chars, and caps at 32", async () => {
  const { createZeroReporter } = await load("assets/js/modootoday/chrome/search/zero.js");
  const win = fakeWin();
  const rep = createZeroReporter(win, "https://analytics.example.com/zero");
  rep.report("a");
  assert.equal(win.pendingCount(), 0);
  rep.report("missing");
  assert.equal(win.pendingCount(), 1);
  rep.cancel();
  win.flushAll();
  assert.equal(win.fetches.length, 0);

  const longQ = "z".repeat(120);
  rep.report(longQ);
  win.flushAll();
  assert.equal(win.fetches.length, 1);
  assert.equal(win.fetches[0].opts.method, "POST");
  assert.equal(win.fetches[0].opts.credentials, "omit");
  assert.equal(win.fetches[0].opts.keepalive, true);
  assert.deepEqual(JSON.parse(win.fetches[0].opts.body), { query: "z".repeat(80) });

  rep.report(longQ);
  win.flushAll();
  assert.equal(win.fetches.length, 1);

  for (let i = 0; i < 40; i++) {
    rep.report(`q-${i}`);
    win.flushAll();
  }
  assert.equal(win.fetches.length, 32);
});

test("search.js reports zero hits via box.mtQuery and sends nothing when unset", async () => {
  const prevDoc = globalThis.document;
  globalThis.document = { querySelector: () => null };
  let init;
  try {
    ({ init } = await load("assets/js/modootoday/chrome/search.js"));
  } finally {
    if (prevDoc === undefined) { delete globalThis.document; } else { globalThis.document = prevDoc; }
  }

  const winOff = fakeWin();
  const domOff = fakeSearchDom(winOff);
  init(domOff.doc);
  assert.deepEqual(await domOff.box.mtQuery("nomatch"), []);
  winOff.flushAll();
  assert.equal(winOff.fetches.length, 0);

  const winOn = fakeWin();
  const domOn = fakeSearchDom(winOn, { zeroEndpoint: "/api/zero" });
  init(domOn.doc);
  assert.deepEqual(await domOn.box.mtQuery("nomatch"), []);
  await new Promise((r) => setImmediate(r));
  await new Promise((r) => setImmediate(r));
  winOn.flushAll();
  assert.equal(winOn.fetches.length, 1);
  assert.equal(winOn.fetches[0].url, "/api/zero");
  assert.equal(winOn.fetches[0].opts.credentials, "omit");
  assert.deepEqual(JSON.parse(winOn.fetches[0].opts.body), { query: "nomatch" });
});
