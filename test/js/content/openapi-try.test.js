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

test("openapi-try renders server dropdown, substitutes encoded path/query params, and toggles Body/Headers safely", async () => {
  const servers = JSON.stringify(["https://prod.example.com/v1", "https://staging.example.com/v1", "http://bad.example.com"]);
  const params = JSON.stringify([
    { name: "id", in: "path", required: true, example: "w/1" },
    { name: "q", in: "query", required: false, example: "a b" },
  ]);
  const html = `<!doctype html><html><body><div data-openapi-try data-method="GET" data-url="https://prod.example.com/v1/widgets/{id}" ` +
    `data-servers='${servers}' data-path-template="/widgets/{id}" data-params='${params}'>` +
    `<button type="button" data-openapi-run>Run</button><button type="button" data-openapi-cancel>Cancel</button>` +
    `<pre data-openapi-curl></pre><pre data-openapi-out></pre></div></body></html>`;
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  const seen = [];
  w.fetch = async (url, opts) => {
    seen.push({ url, opts });
    return {
      status: 200, statusText: "OK",
      headers: {
        get: (k) => (k === "content-type" ? "application/json" : null),
        forEach: (cb) => { cb("application/json", "Content-Type"); cb("<script>bad</script>", "X-Echo"); },
      },
      text: async () => '{"ok":true}',
    };
  };
  await run("content/openapi-try.js", w);
  const srv = w.document.querySelector("[data-openapi-server]");
  assert.ok(srv, "server selector renders for >= 2 valid https servers");
  assert.strictEqual(srv.options.length, 2, "insecure http:// server must be filtered out");
  srv.value = "https://staging.example.com/v1";

  w.document.querySelector("[data-openapi-run]").click();
  await new Promise((r) => setTimeout(r, 25));
  assert.strictEqual(seen.length, 1);
  assert.strictEqual(seen[0].url, "https://staging.example.com/v1/widgets/w%2F1?q=a+b");

  const hdrTab = w.document.querySelector('[data-openapi-tab="headers"]');
  const bodyTab = w.document.querySelector('[data-openapi-tab="body"]');
  hdrTab.click();
  assert.strictEqual(hdrTab.getAttribute("aria-pressed"), "true");
  assert.strictEqual(w.document.querySelector("[data-openapi-out]").hidden, true);
  const hdrList = w.document.querySelector("[data-openapi-res-headers]");
  assert.strictEqual(hdrList.hidden, false);
  assert.strictEqual(hdrList.querySelector("script"), null, "headers must use textContent only");
  assert.match(hdrList.textContent, /x-echo: <script>bad<\/script>/);
  bodyTab.click();
  assert.strictEqual(w.document.querySelector("[data-openapi-out]").hidden, false);
});

test("openapi-try omits server dropdown for single server and distinguishes cancelled vs timed out", async () => {
  const html = `<!doctype html><html><body>` +
    `<div id="s" data-openapi-try data-method="GET" data-url="https://api.example.com/ping" data-servers='["https://api.example.com"]'>` +
    `<button type="button" data-openapi-run>Run</button><button type="button" data-openapi-cancel>Cancel</button><pre data-openapi-out></pre></div>` +
    `<div id="t" data-openapi-try data-method="GET" data-url="https://api.example.com/slow" data-timeout-ms="20">` +
    `<button type="button" data-openapi-run>Run</button><button type="button" data-openapi-cancel>Cancel</button><pre data-openapi-out></pre></div>` +
    `</body></html>`;
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  w.fetch = async (_u, opts) => new Promise((_, rej) => opts.signal.addEventListener("abort", () => {
    const e = new Error("aborted"); e.name = "AbortError"; rej(e);
  }));
  await run("content/openapi-try.js", w);
  assert.strictEqual(w.document.querySelector("#s [data-openapi-server]"), null);
  w.document.querySelector("#s [data-openapi-run]").click();
  w.document.querySelector("#s [data-openapi-cancel]").click();
  w.document.querySelector("#t [data-openapi-run]").click();
  await new Promise((r) => setTimeout(r, 60));
  assert.match(w.document.querySelector("#s pre").textContent, /cancelled/i);
  assert.match(w.document.querySelector("#t pre").textContent, /timed out/i);
});

test("openapi-try auto-mounts auth bar, redacts apikey-query in cURL, sends header params and edited body", async () => {
  const params = JSON.stringify([
    { name: "X-Trace", in: "header", required: false, example: "tr-1" },
    { name: "Cookie", in: "header", required: false, example: "bad=1" },
  ]);
  const auth = JSON.stringify({ type: "apikey-query", name: "api_key" });
  const html = `<!doctype html><html><body><div data-openapi-try data-method="POST" data-url="https://api.example.com/v1/items" ` +
    `data-summary="Create item" data-body='{"name":"old"}' data-params='${params}' data-auth='${auth}'>` +
    `<button type="button" data-openapi-run>Run</button><pre data-openapi-curl></pre><pre data-openapi-out></pre></div></body></html>`;
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  const seen = [];
  w.fetch = async (url, opts) => {
    seen.push({ url, opts });
    return { status: 201, statusText: "Created", headers: { get: () => "application/json", forEach: (cb) => cb("application/json", "content-type") }, text: async () => '{"id":1}' };
  };
  await run("content/openapi-try.js", w);
  assert.match(w.document.querySelector("[data-openapi-summary]").textContent, /POST — Create item/);
  assert.strictEqual(w.document.querySelector('[data-openapi-param-name="Cookie"]'), null);
  const valIn = w.document.querySelector("[data-openapi-auth-value]");
  valIn.value = "topsecret";
  valIn.dispatchEvent(new w.Event("input"));
  w.document.querySelector("[data-openapi-body]").value = '{"name":"edited"}';
  w.document.querySelector("[data-openapi-run]").click();
  await new Promise((r) => setTimeout(r, 30));
  assert.strictEqual(seen.length, 1);
  assert.strictEqual(seen[0].url, "https://api.example.com/v1/items?api_key=topsecret");
  assert.strictEqual(seen[0].opts.headers["X-Trace"], "tr-1");
  assert.strictEqual(seen[0].opts.body, '{"name":"edited"}');
  const curlTxt = w.document.querySelector("[data-openapi-curl]").textContent;
  assert.ok(!curlTxt.includes("topsecret"), "cURL preview must redact query API key");
  assert.match(curlTxt, /api_key=%3Credacted%3E|api_key=<redacted>/);
  assert.strictEqual(w.document.querySelector("[data-openapi-copy]").hidden, false);
});
