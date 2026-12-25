// jsdom tests for assets/js/modootoday/doc/link-preview.js (adr:modootoday/20261225233503).
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { load, run } = require("../support/module.js");

test("link-preview helpers normalize paths, reject external URLs, and trim excerpts", async () => {
  const { normalizePath, internalTarget, excerptOf, indexFromPayload } = await load("doc/link-preview.js");
  assert.strictEqual(normalizePath("/docs/intro/?a=1#top"), "/docs/intro");
  assert.strictEqual(normalizePath("/"), "/");
  const w = new JSDOM('<!doctype html><a id="in" href="/docs/a/"></a><a id="ex" href="https://other.example/x"></a>', { url: "https://docs.example/docs/b/" }).window;
  assert.strictEqual(internalTarget(w.document.querySelector("#in"), "https://docs.example"), "/docs/a");
  assert.strictEqual(internalTarget(w.document.querySelector("#ex"), "https://docs.example"), null);
  assert.ok(excerptOf({ description: "x".repeat(240) }).length <= 180);
  const map = indexFromPayload([{ url: "/docs/a/", title: "Alpha", description: "Desc" }]);
  assert.strictEqual(map.get("/docs/a").title, "Alpha");
});

test("link-preview lazily fetches search.json once, renders textContent safely, and dismisses on Escape", async () => {
  let fetches = 0;
  const html = '<!doctype html><html><body><article class="mt-doc" data-mt-link-preview data-mt-search-url="/search.json">' +
    '<p><a id="a" href="/docs/alpha/">Alpha</a> <a id="ext" href="https://other.example/">Ext</a></p></article></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/docs/home/" }).window;
  w.fetch = async () => {
    fetches += 1;
    return {
      ok: true,
      json: async () => [{ url: "/docs/alpha/", title: "Alpha <b>Guide</b>", description: "Safe excerpt", section: "Docs" }]
    };
  };
  await run("doc/link-preview.js", w);
  assert.strictEqual(fetches, 0, "zero fetches before hover/focus");

  const card = w.document.querySelector(".mt-link-preview");
  assert.ok(card);
  assert.strictEqual(card.getAttribute("popover"), "manual");
  assert.strictEqual(card.hidden, true);
  assert.strictEqual(card.getAttribute("style"), null);

  // External link does not trigger fetch.
  w.document.querySelector("#ext").dispatchEvent(new w.MouseEvent("mouseover", { bubbles: true }));
  await new Promise((r) => setTimeout(r, 10));
  assert.strictEqual(fetches, 0);

  // Internal link fetches once and renders textContent safely.
  w.document.querySelector("#a").dispatchEvent(new w.MouseEvent("focusin", { bubbles: true }));
  await new Promise((r) => setTimeout(r, 10));
  assert.strictEqual(fetches, 1);
  assert.strictEqual(card.hidden, false);
  assert.strictEqual(card.querySelector(".mt-link-preview-title").textContent, "Alpha <b>Guide</b>");
  assert.strictEqual(card.querySelector("b"), null);
  assert.strictEqual(card.querySelector(".mt-link-preview-section").textContent, "Docs");
  assert.strictEqual(card.getAttribute("style"), null);

  // Escape dismisses.
  w.document.dispatchEvent(new w.KeyboardEvent("keydown", { key: "Escape" }));
  assert.strictEqual(card.hidden, true);

  // Second focus reuses cached index.
  w.document.querySelector("#a").dispatchEvent(new w.MouseEvent("focusin", { bubbles: true }));
  await new Promise((r) => setTimeout(r, 10));
  assert.strictEqual(fetches, 1);
});
