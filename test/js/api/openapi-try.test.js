// Tests for OpenAPI v2 auth, JSON tree rendering, metrics, and cURL redaction (adr:modootoday/20261231050002).
import assert from "node:assert/strict";
import test from "node:test";
import { JSDOM } from "jsdom";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const { run } = require("../support/module.js");

test("openapi-try v2 sends ephemeral bearer auth, redacts cURL, renders JSON tree and metrics", async () => {
  const html = `<!doctype html><html><body>
    <div data-openapi-try data-method="GET" data-url="https://api.example.com/v1/user">
      <select data-openapi-auth-type><option value="none">None</option><option value="bearer">Bearer</option></select>
      <input data-openapi-auth-value value="" />
      <button type="button" data-openapi-auth-clear>Clear</button>
      <button type="button" data-openapi-run>Run</button>
      <span data-openapi-meta></span>
      <pre data-openapi-curl></pre>
      <div data-openapi-out></div>
    </div></body></html>`;
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  let seenAuth = null;
  w.fetch = async (_url, opts) => {
    seenAuth = opts.headers.Authorization;
    return {
      status: 200, statusText: "OK",
      headers: { get: (k) => (k === "content-type" ? "application/json" : null), forEach: (cb) => cb("application/json", "content-type") },
      text: async () => '{"ok":true,"nested":{"k":"<img src=x>"}}',
    };
  };
  await run("content/openapi-try.js", w);
  const sel = w.document.querySelector("[data-openapi-auth-type]");
  const val = w.document.querySelector("[data-openapi-auth-value]");
  sel.value = "bearer"; sel.dispatchEvent(new w.Event("change"));
  val.value = "secret-tok"; val.dispatchEvent(new w.Event("input"));
  w.document.querySelector("[data-openapi-run]").click();
  await new Promise((r) => setTimeout(r, 30));
  assert.equal(seenAuth, "Bearer secret-tok");
  assert.equal(w.sessionStorage.length, 0, "must stay memory-only by default");
  assert.match(w.document.querySelector("[data-openapi-curl]").textContent, /<redacted>/);
  assert.ok(!w.document.querySelector("[data-openapi-curl]").textContent.includes("secret-tok"));
  assert.match(w.document.querySelector("[data-openapi-meta]").textContent, /200 OK · \d+ms · \d+ B/);
  assert.equal(w.document.querySelector("[data-openapi-out] img"), null);

  w.document.querySelector("[data-openapi-auth-clear]").click();
  assert.equal(val.value, "");
});
