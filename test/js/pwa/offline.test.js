// jsdom tests for assets/js/modootoday/pwa/offline.js: the offline page lists kept pages with titles as text,
// and the page-actions button (data-mt-offline-act) toggles saving/removing the current page. Run: npm test
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { load } = require("../support/module.js");

const BODY = '<section data-mt-offline hidden><h2>Pages</h2><ul></ul></section>';
const LINK = '<link rel="manifest" href="/docs/manifest.webmanifest" data-mt-sw="/docs/sw.js" data-mt-scope="/docs/">';
const ACT = '<details class="mt-menu mt-page-actions"><summary>Page actions</summary><ul>' +
  '<li hidden><button type="button" data-mt-offline-act aria-pressed="false" data-mt-offline-save="Make available offline" ' +
  'data-mt-offline-saved="Saved for offline reading" data-mt-offline-remove="Remove offline copy" ' +
  'data-mt-offline-removed="Removed offline copy"><span>Make available offline</span></button></li></ul></details>';

// caches: cache name => {url: html}.
function fakeCaches(caches) {
  const open = async (name) => {
    caches[name] ||= {};
    return {
      keys: async () => Object.keys(caches[name]).map((url) => ({ url })),
      match: async (req) => {
        const k = typeof req === "string" ? req : req.url;
        return k in caches[name] ? new Response(caches[name][k]) : undefined;
      },
      put: async (req, res) => {
        caches[name][typeof req === "string" ? req : req.url] = await res.text();
      },
      delete: async (req) => delete caches[name][typeof req === "string" ? req : req.url],
    };
  };
  return { keys: async () => Object.keys(caches), open };
}

async function page(caches, head = LINK) {
  const w = new JSDOM(`<!doctype html><html><head>${head}</head><body>${BODY}</body></html>`, { url: "https://x.test/docs/offline/" }).window;
  w.caches = fakeCaches(caches);
  await (await load("pwa/offline.js")).init(w.document);
  return w.document.querySelector("[data-mt-offline]");
}

test("lists the kept pages of this scope with their titles as text", async () => {
  const box = await page({
    "mt:/docs/:pages:1-a": {
      "https://x.test/docs/a/": "<title>Guide &lt;b&gt;</title><p>x</p>",
      "https://x.test/docs/b.html": "<p>no title</p>",
      "https://x.test/docs/offline/": "<title>Offline</title>",
      "https://x.test/docs/ko/offline/": "<title>오프라인</title>",
      "https://x.test/docs/assets/site.css": "body{}",
      "https://x.test/docs/c/": '<title><img src=x onerror="alert(1)"></title>',
    },
    "mt:/docs/:assets:1": { "https://x.test/docs/assets/css/modootoday.css": "" },
    "mt:/other/:pages:1": { "https://x.test/other/": "<title>Other</title>" },
  });
  assert.strictEqual(box.hidden, false);
  const items = [...box.querySelectorAll("li a")].map((a) => [a.getAttribute("href"), a.textContent]);
  assert.deepStrictEqual(items, [["https://x.test/docs/a/", "Guide <b>"], ["https://x.test/docs/b.html", "/docs/b.html"],
    ["https://x.test/docs/c/", '<img src=x onerror="alert(1)">']]);
  assert.strictEqual(box.querySelector("img"), null);
});

test("stays hidden with nothing kept or without the manifest link", async () => {
  assert.strictEqual((await page({ "mt:/docs/:pages:1": {} })).hidden, true);
  assert.strictEqual((await page({ "mt:/docs/:pages:1": { "https://x.test/docs/a/": "<title>A</title>" } }, "")).hidden, true);
});

// Every kept page is on this site, so its " · <site name>" title suffix is dropped; a title that is only the site name stays.
test("drops the site name the kept titles end with", async () => {
  const og = (name) => `<meta property="og:site_name" content="${name}">`;
  const box = await page({
    "mt:/docs/:pages:1": {
      "https://x.test/docs/a/": `<title>Guide · Docs</title>${og("Docs")}`,
      "https://x.test/docs/": `<title>Docs</title>${og("Docs")}`,
      "https://x.test/docs/ko/a/": `<title>안내 · 문서</title>${og("문서")}`,
      "https://x.test/docs/b/": "<title>Mid · Docs · Other</title>",
    },
  });
  assert.deepStrictEqual([...box.querySelectorAll("li a")].map((a) => a.textContent), ["Guide", "Docs", "안내", "Mid · Docs · Other"]);
});

test("offline save button stays hidden without service worker or caches", async () => {
  const w = new JSDOM(`<!doctype html><html><head>${LINK}</head><body>${ACT}</body></html>`, { url: "https://x.test/docs/guide/" }).window;
  w.caches = fakeCaches({ "mt:/docs/:pages:1": {} });
  await (await load("pwa/offline.js")).init(w.document);
  assert.strictEqual(w.document.querySelector("li").hidden, true);
});

test("offline save button saves page + same-origin subresources and removes on second click", async () => {
  const store = { "mt:/docs/:pages:1": {}, "mt:/docs/:assets:1": {}, "mt:/docs/:media": {} };
  const w = new JSDOM(`<!doctype html><html><head>${LINK}</head><body>${ACT}</body></html>`, { url: "https://x.test/docs/guide/#sec" }).window;
  w.caches = fakeCaches(store);
  Object.defineProperty(w.navigator, "serviceWorker", { value: { ready: Promise.resolve({}) }, configurable: true });
  Object.defineProperty(w, "performance", {
    value: {
      getEntriesByType: () => [
        { name: "https://x.test/docs/assets/css/modootoday.css" },
        { name: "https://x.test/docs/assets/logo.png" },
        { name: "https://x.test/docs/guide/index.md" },
        { name: "https://cdn.example/other.js" },
      ],
    },
    configurable: true,
  });
  w.fetch = async (url) => new Response(`body:${url}`, { status: 200 });
  await (await load("pwa/offline.js")).init(w.document);
  const btn = w.document.querySelector("[data-mt-offline-act]");
  const live = w.document.querySelector('[role="status"]');
  assert.strictEqual(btn.parentElement.hidden, false);
  assert.strictEqual(btn.getAttribute("aria-pressed"), "false");

  btn.click();
  await new Promise((r) => setTimeout(r, 20));
  assert.strictEqual(btn.getAttribute("aria-pressed"), "true");
  assert.strictEqual(btn.textContent, "Remove offline copy");
  assert.strictEqual(live.textContent, "Saved for offline reading");
  assert.ok("https://x.test/docs/guide/" in store["mt:/docs/:pages:1"]);
  assert.ok("https://x.test/docs/assets/css/modootoday.css" in store["mt:/docs/:assets:1"]);
  assert.ok("https://x.test/docs/assets/logo.png" in store["mt:/docs/:media"]);
  assert.ok(!("https://x.test/docs/guide/index.md" in store["mt:/docs/:pages:1"]));
  assert.ok(!("https://cdn.example/other.js" in store["mt:/docs/:pages:1"]));

  btn.click();
  await new Promise((r) => setTimeout(r, 20));
  assert.strictEqual(btn.getAttribute("aria-pressed"), "false");
  assert.strictEqual(btn.textContent, "Make available offline");
  assert.strictEqual(live.textContent, "Removed offline copy");
  assert.ok(!("https://x.test/docs/guide/" in store["mt:/docs/:pages:1"]));
});

test("skips initiatorType fetch, handles failed fetch, and avoids ephemeral saved cache", async () => {
  const store = { "mt:/docs/:pages:1": {} };
  const fetched = [];
  const w = new JSDOM(`<!doctype html><html><head>${LINK}</head><body>${ACT}</body></html>`, { url: "https://x.test/docs/guide/" }).window;
  w.caches = fakeCaches(store);
  Object.defineProperty(w.navigator, "serviceWorker", { value: { ready: Promise.resolve({}) }, configurable: true });
  Object.defineProperty(w, "performance", {
    value: { getEntriesByType: () => [{ name: "https://x.test/docs/api/secret.json", initiatorType: "fetch" }] },
    configurable: true,
  });
  w.fetch = async (url) => { fetched.push(url); return new Response("ok", { status: 200 }); };
  await (await load("pwa/offline.js")).init(w.document);
  const btn = w.document.querySelector("[data-mt-offline-act]");
  btn.click();
  await new Promise((r) => setTimeout(r, 20));
  assert.deepStrictEqual(fetched, ["https://x.test/docs/guide/"]);
  assert.ok(!("https://x.test/docs/api/secret.json" in store["mt:/docs/:pages:1"]));

  // Failed fetch unlocks button and keeps saved=false
  const store2 = { "mt:/docs/:pages:1": {} };
  const w2 = new JSDOM(`<!doctype html><html><head>${LINK}</head><body>${ACT}</body></html>`, { url: "https://x.test/docs/fail/" }).window;
  w2.caches = fakeCaches(store2);
  Object.defineProperty(w2.navigator, "serviceWorker", { value: { ready: Promise.resolve({}) }, configurable: true });
  w2.fetch = async () => { throw new Error("offline"); };
  await (await load("pwa/offline.js")).init(w2.document);
  const btn2 = w2.document.querySelector("[data-mt-offline-act]");
  btn2.click();
  await new Promise((r) => setTimeout(r, 20));
  assert.strictEqual(btn2.disabled, false);
  assert.strictEqual(btn2.getAttribute("aria-pressed"), "false");

  // Missing worker cache does not create ephemeral mt:<scope>:pages:saved
  const store3 = {};
  const w3 = new JSDOM(`<!doctype html><html><head>${LINK}</head><body>${ACT}</body></html>`, { url: "https://x.test/docs/nocache/" }).window;
  w3.caches = fakeCaches(store3);
  Object.defineProperty(w3.navigator, "serviceWorker", { value: { ready: Promise.reject(new Error("no sw")) }, configurable: true });
  w3.fetch = async () => new Response("ok", { status: 200 });
  await (await load("pwa/offline.js")).init(w3.document);
  const btn3 = w3.document.querySelector("[data-mt-offline-act]");
  btn3.click();
  await new Promise((r) => setTimeout(r, 20));
  assert.strictEqual(btn3.disabled, false);
  assert.strictEqual(btn3.getAttribute("aria-pressed"), "false");
  assert.deepStrictEqual(Object.keys(store3), []);
});

test("listOffline skips evicted null cache.match entries", async () => {
  const w = new JSDOM(`<!doctype html><html><head>${LINK}</head><body>${BODY}</body></html>`, { url: "https://x.test/docs/offline/" }).window;
  w.caches = {
    keys: async () => ["mt:/docs/:pages:1"],
    open: async () => ({
      keys: async () => [{ url: "https://x.test/docs/evicted/" }],
      match: async () => undefined,
    }),
  };
  await (await load("pwa/offline.js")).init(w.document);
  assert.strictEqual(w.document.querySelector("[data-mt-offline]").hidden, true);
});
