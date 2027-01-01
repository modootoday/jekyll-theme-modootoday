// jsdom tests for assets/js/modootoday/api/* (adr:modootoday/20261225014504).
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { load, run } = require("../support/module.js");

test("json-tree renders DOM-only collapsible nodes with zero HTML injection", async () => {
  const { renderJsonTree, safeJsonParse } = await load("api/json-tree.js");
  const doc = new JSDOM("<!doctype html><html><body></body></html>").window.document;
  const bad = safeJsonParse("{nope");
  assert.strictEqual(bad.ok, false);

  const tree = renderJsonTree(doc, {
    safe: "<script>alert(1)</script>",
    list: [1, true, null],
    nested: { a: { b: { c: "deep" } } },
  }, 3);
  assert.strictEqual(tree.querySelector("script"), null, "must render strings via textContent only");
  assert.ok(tree.querySelectorAll("details.mt-json-node").length >= 3);
  assert.match(tree.textContent, /<script>alert\(1\)<\/script>/);
  assert.match(tree.textContent, /Array\(3\)/);
  assert.match(tree.textContent, /1 keys/);
});

test("session-auth keeps credentials in memory or opt-in sessionStorage and clears on pagehide", async () => {
  const { createSessionAuth, authHeaders } = await load("api/session-auth.js");
  const w = new JSDOM("<!doctype html><html><body></body></html>", { url: "https://docs.example/" }).window;
  const auth = createSessionAuth(w, "test-scope");

  auth.set({ type: "bearer", value: "tok-123", persistSession: false });
  assert.deepStrictEqual(auth.headers(), { Authorization: "Bearer tok-123" });
  assert.strictEqual(w.sessionStorage.getItem("test-scope"), null);

  auth.set({ type: "apikey", headerName: "X-Custom-Key", value: "secret", persistSession: true });
  assert.deepStrictEqual(auth.headers(), { "X-Custom-Key": "secret" });
  assert.ok(w.sessionStorage.getItem("test-scope"));

  assert.deepStrictEqual(authHeaders({ type: "apikey", headerName: "Cookie", value: "x" }), {});
  assert.deepStrictEqual(authHeaders({ type: "bearer", value: "a\nb" }), {});

  w.dispatchEvent(new w.Event("pagehide"));
  assert.deepStrictEqual(auth.headers(), {});
  assert.strictEqual(w.sessionStorage.getItem("test-scope"), null);
});

test("http-client enforces HTTPS, blocks forbidden headers, and shell-escapes cURL", async () => {
  const { validateApiUrl, safeHeaders, formatCurl, shQuote } = await load("api/http-client.js");
  assert.strictEqual(validateApiUrl("https://api.example.com/v1"), "https://api.example.com/v1");
  assert.strictEqual(validateApiUrl("http://api.example.com/v1"), null);
  assert.strictEqual(validateApiUrl("https://u:p@api.example.com/v1"), null);
  assert.deepStrictEqual(safeHeaders({ Accept: "application/json", Cookie: "a=b", "Sec-Fetch-Site": "same", Bad: "x\ny" }), { Accept: "application/json" });
  const { sendApiRequest } = await load("api/http-client.js");
  const mockWin = {
    setTimeout, clearTimeout,
    fetch: async () => ({
      status: 200, statusText: "OK",
      headers: { get: (k) => (k === "content-type" ? "application/json" : null), forEach: (cb) => { cb("application/json", "Content-Type"); cb("abc", "X-Trace-Id"); } },
      text: async () => "{}",
    }),
  };
  const res = await sendApiRequest(mockWin, { method: "GET", url: "https://api.example.com/v1" });
  assert.deepStrictEqual(res.headers, [["Content-Type", "application/json"], ["X-Trace-Id", "abc"]]);
  assert.deepStrictEqual(res.headersMap, { "content-type": "application/json", "x-trace-id": "abc" });
  assert.strictEqual(shQuote("a'b"), "'a'\"'\"'b'");
  const curl = formatCurl("POST", "https://api.example.com/v1/it's", { Accept: "application/json" }, '{"k":"v"}');
  assert.match(curl, /curl -X POST 'https:\/\/api\.example\.com\/v1\/it'"'"'s'/);
  assert.match(curl, /-H 'Accept: application\/json'/);
  assert.match(curl, /-d '\{"k":"v"\}'/);
});

test("api-playground runs click-to-send with JSON check, session auth, headers, duration, tree, and cURL", async () => {
  const html = '<!doctype html><html><body><div data-api-playground data-method="POST" data-url="https://api.example.com/v1/items" data-content-type="application/json">' +
    '<select data-api-auth-type><option value="none">None</option><option value="bearer">Bearer</option></select>' +
    '<input data-api-auth-value value="my-tok">' +
    '<textarea data-api-body>{"name":"widget"}</textarea>' +
    '<button type="button" data-api-run>Send</button>' +
    '<pre data-api-curl></pre><div data-api-status></div><ul data-api-res-headers></ul><div data-api-out></div>' +
    '</div></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  let seen = null;
  w.fetch = async (url, opts) => {
    seen = { url, opts };
    return {
      status: 201,
      statusText: "Created",
      headers: {
        get: (k) => (k === "content-type" ? "application/json" : null),
        forEach: (cb) => { cb("application/json", "content-type"); cb("req-1", "x-request-id"); },
      },
      text: async () => JSON.stringify({ id: "w_1", note: "<b>safe</b>" }),
    };
  };

  await run("api/playground.js", w);
  assert.strictEqual(seen, null, "zero requests on load");

  const sel = w.document.querySelector("[data-api-auth-type]");
  sel.value = "bearer";
  sel.dispatchEvent(new w.Event("change"));
  w.document.querySelector("[data-api-body]").value = "{bad json";
  w.document.querySelector("[data-api-run]").click();
  await new Promise((r) => setTimeout(r, 15));
  assert.strictEqual(seen, null, "invalid JSON must stop before fetch");
  assert.match(w.document.querySelector("[data-api-status]").textContent, /Invalid JSON body/);

  w.document.querySelector("[data-api-body]").value = '{"name":"widget"}';
  w.document.querySelector("[data-api-run]").click();
  await new Promise((r) => setTimeout(r, 20));
  assert.strictEqual(seen.url, "https://api.example.com/v1/items");
  assert.strictEqual(seen.opts.credentials, "omit");
  assert.strictEqual(seen.opts.headers.Authorization, "Bearer my-tok");
  assert.match(w.document.querySelector("[data-api-curl]").textContent, /curl -X POST/);
  assert.match(w.document.querySelector("[data-api-status]").textContent, /201 Created \(\d+ms\)/);
  assert.match(w.document.querySelector("[data-api-res-headers]").textContent, /x-request-id: req-1/);
  assert.strictEqual(w.document.querySelector("[data-api-out] b"), null);
  assert.ok(w.document.querySelector("[data-api-out] .mt-json-tree"));

  sel.value = "none";
  sel.dispatchEvent(new w.Event("change"));
  assert.strictEqual(w.document.querySelector("[data-api-auth-value]").value, "");
});

test("graphql-try posts HTTPS JSON query+variables with streaming cap and DOM-only JSON tree", async () => {
  const { buildGraphQLPayload } = await load("api/graphql-try.js");
  assert.ok(buildGraphQLPayload("").error);
  assert.ok(buildGraphQLPayload("{ ok }", "[1,2]").error);
  assert.deepStrictEqual(JSON.parse(buildGraphQLPayload("{ ok }", '{"limit":5}').body), { query: "{ ok }", variables: { limit: 5 } });

  const html = '<!doctype html><html><body><div data-graphql-try data-endpoint="https://api.example.com/graphql">' +
    '<textarea data-graphql-query>query { widgets { id } }</textarea>' +
    '<textarea data-graphql-variables>{"limit":2}</textarea>' +
    '<button type="button" data-graphql-run>Execute</button>' +
    '<div data-graphql-status></div><div data-graphql-out></div></div></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  let seen = null;
  w.fetch = async (url, opts) => {
    seen = { url, opts };
    return {
      status: 200,
      statusText: "OK",
      headers: { get: () => "application/json", forEach: () => {} },
      body: {
        getReader: () => {
          const enc = new TextEncoder().encode(JSON.stringify({ data: { widgets: [{ id: "1" }] } }));
          let done = false;
          return {
            read: async () => (done ? { done: true } : ((done = true), { done: false, value: enc })),
            cancel: async () => {},
            releaseLock: () => {},
          };
        },
      },
    };
  };

  await run("api/graphql-try.js", w);
  assert.strictEqual(seen, null);
  w.document.querySelector("[data-graphql-run]").click();
  await new Promise((r) => setTimeout(r, 20));
  assert.strictEqual(seen.opts.method, "POST");
  assert.deepStrictEqual(JSON.parse(seen.opts.body), { query: "query { widgets { id } }", variables: { limit: 2 } });
  assert.match(w.document.querySelector("[data-graphql-status]").textContent, /200 OK \(\d+ms\)/);
  assert.ok(w.document.querySelector("[data-graphql-out] .mt-json-tree"));
  assert.match(w.document.querySelector("[data-graphql-out]").textContent, /widgets/);
});

test("api-playground sets declarative WebMCP attributes only when data-webmcp is present", async () => {
  const on = new JSDOM('<!doctype html><html><body><div data-api-playground data-webmcp><form></form></div></body></html>', { url: "https://docs.example/" }).window;
  on.fetch = async () => ({ status: 200, statusText: "OK", headers: { get: () => "", forEach: () => {} }, text: async () => "{}" });
  await run("api/playground.js", on);
  assert.strictEqual(on.document.querySelector("form").getAttribute("toolname"), "api_request");
  assert.ok(on.document.querySelector("form").getAttribute("tooldescription"));

  const off = new JSDOM('<!doctype html><html><body><div data-api-playground><form></form></div></body></html>', { url: "https://docs.example/" }).window;
  off.fetch = on.fetch;
  await run("api/playground.js", off);
  assert.strictEqual(off.document.querySelector("form").getAttribute("toolname"), null);
});
