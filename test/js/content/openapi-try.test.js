// jsdom tests for assets/js/modootoday/content/openapi-try.js (adr:modootoday/20261224084502).
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { load, run } = require("../support/module.js");

test("validateTarget enforces https://, no credentials, no control chars, and optional same-origin", async () => {
  const { validateTarget } = await load("content/openapi-try.js");
  assert.strictEqual(validateTarget("https://api.example.com/v1/items"), "https://api.example.com/v1/items");
  assert.strictEqual(validateTarget("http://api.example.com/v1/items"), null);
  assert.strictEqual(validateTarget("https://user:pass@api.example.com/"), null);
  assert.strictEqual(validateTarget("https://api.example.com/\r\nbad"), null);
  assert.strictEqual(validateTarget("https://other.example/x", { sameOrigin: true, pageOrigin: "https://site.example" }), null);
  assert.strictEqual(validateTarget("https://site.example/api", { sameOrigin: true, pageOrigin: "https://site.example" }), "https://site.example/api");
});

test("openapi-try performs zero requests on load and runs safely on click with textContent only", async () => {
  const html = '<!doctype html><html><body><div class="mt-openapi-try" data-openapi-try data-method="POST" data-url="https://api.example.com/items" ' +
    'data-body=\'{"a":1}\' data-headers=\'{"Accept":"application/json","Cookie":"bad=1","X-Bad":"a\\nb"}\' data-max-bytes="16">' +
    '<button type="button" data-openapi-run>Run</button><pre data-openapi-out></pre></div></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  let calls = [];
  w.fetch = async (url, opts) => {
    calls.push({ url, opts });
    return { status: 200, statusText: "OK", headers: { get: (k) => (k === "content-type" ? "application/json" : null) }, text: async () => "<b>0123456789abcdefXYZ</b>" };
  };
  await run("content/openapi-try.js", w);
  assert.strictEqual(calls.length, 0);

  w.document.querySelector("[data-openapi-run]").click();
  await new Promise((r) => setTimeout(r, 20));
  assert.strictEqual(calls.length, 1);
  assert.strictEqual(calls[0].opts.method, "POST");
  assert.strictEqual(calls[0].opts.credentials, "omit");
  assert.deepStrictEqual(calls[0].opts.headers, { Accept: "application/json" });
  const out = w.document.querySelector("[data-openapi-out]");
  assert.strictEqual(out.querySelector("b"), null, "response must be rendered via textContent only");
  assert.match(out.textContent, /200 OK/);
  assert.match(out.textContent, /\[truncated\]/);
});

test("openapi-try blocks insecure URLs and invalid methods without calling fetch", async () => {
  const html = '<!doctype html><html><body>' +
    '<div id="a" data-openapi-try data-method="GET" data-url="http://insecure.example/x"></div>' +
    '<div id="b" data-openapi-try data-method="TRACE" data-url="https://api.example.com/x"></div>' +
    '<div id="c" data-openapi-try data-method="GET" data-url="https://other.example/x" data-same-origin="true"></div>' +
    '<div id="d" data-openapi-try data-method="GET" data-url="https://other.example/x" data-same-origin="false"></div>' +
    '</body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  let fetched = 0;
  w.fetch = async () => { fetched++; return { status: 200, statusText: "OK", headers: { get: () => "" }, text: async () => "ok" }; };
  await run("content/openapi-try.js", w);
  w.document.querySelector("#a button").click();
  w.document.querySelector("#b button").click();
  w.document.querySelector("#c button").click();
  w.document.querySelector("#d button").click();
  await new Promise((r) => setTimeout(r, 20));
  assert.strictEqual(fetched, 1, "only data-same-origin='false' cross-origin request should proceed");
  assert.match(w.document.querySelector("#a pre").textContent, /Blocked URL/);
  assert.match(w.document.querySelector("#b pre").textContent, /Blocked method/);
  assert.match(w.document.querySelector("#c pre").textContent, /Blocked URL/);
  assert.match(w.document.querySelector("#d pre").textContent, /200 OK/);
});
