// Unit tests for assets/js/modootoday/chrome/search/pagefind.js (adr:modootoday/20261224084504).
const test = require("node:test");
const assert = require("node:assert");
const { load } = require("../support/module.js");

test("resolvePagefindPath scopes to baseurl and blocks unsafe explicit paths", async () => {
  const { resolvePagefindPath } = await load("chrome/search/pagefind.js");
  assert.strictEqual(resolvePagefindPath("/search.json"), "/pagefind/pagefind.js");
  assert.strictEqual(resolvePagefindPath("/docs/ko/search.json"), "/docs/pagefind/pagefind.js");
  assert.strictEqual(resolvePagefindPath("/search.json", "/custom/pf.js"), "/custom/pf.js");
  assert.strictEqual(resolvePagefindPath("/search.json", "//evil.example/pf.js"), null);
  assert.strictEqual(resolvePagefindPath("/search.json", "https://evil.example/pf.js"), null);
  assert.strictEqual(resolvePagefindPath("/search.json", "/../secret.js"), null);
  assert.strictEqual(resolvePagefindPath("/search.json", "/%2e%2e/secret.js"), null);
  assert.strictEqual(resolvePagefindPath("/search.json", "/%252e%252e/secret.js"), null);
  assert.strictEqual(resolvePagefindPath("/search.json", "/%2f/evil.example/pf.js"), null);
  assert.strictEqual(resolvePagefindPath("/search.json", "/%E0%A4%A.js"), null);
  assert.strictEqual(resolvePagefindPath("/search.json", "/a\nb.js"), null);
});

test("createPagefind normalizes results to plain text and degrades cleanly on error", async () => {
  const { createPagefind } = await load("chrome/search/pagefind.js");
  let initCalls = 0;
  const pf = createPagefind({
    index: "/docs/search.json",
    importer: async (u) => {
      assert.strictEqual(u, "/docs/pagefind/pagefind.js");
      return {
        init: async () => { initCalls++; },
        search: async (q) => ({
          results: [
            { data: async () => ({ url: "/docs/install/", meta: { title: "<b>Install</b> &amp; Setup", lang: "en" }, excerpt: "Run <mark>bundle</mark> &lt;cmd&gt;." }) },
          ],
        }),
      };
    },
  });
  const hits = await pf.search("bundle", 5);
  assert.strictEqual(initCalls, 1);
  assert.deepStrictEqual(hits, [{ title: "Install & Setup", parent: "", url: "/docs/install/", lang: "en", snippet: "Run bundle <cmd>." }]);
  assert.deepStrictEqual(await pf.search("   "), []);

  const failing = createPagefind({ importer: async () => { throw new Error("missing index"); } });
  assert.deepStrictEqual(await failing.search("anything"), []);
});
