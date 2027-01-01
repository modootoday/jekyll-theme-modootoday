// jsdom tests for assets/js/modootoday/ai/ask.js (adr:modootoday/20261225014504).
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { load, run } = require("../support/module.js");

test("ask validateEndpoint and validateCitationUrl enforce HTTPS, no userinfo, and safe origins", async () => {
  const { validateEndpoint, validateCitationUrl, buildAskPayload } = await load("ai/ask.js");
  assert.strictEqual(validateEndpoint("https://ask.example.com/v1/query"), "https://ask.example.com/v1/query");
  assert.strictEqual(validateEndpoint("http://ask.example.com/v1/query"), null);
  assert.strictEqual(validateEndpoint("https://user:pass@ask.example.com/v1"), null);
  assert.strictEqual(validateEndpoint("https://ask.example.com/\r\nbad"), null);
  assert.strictEqual(validateEndpoint("https://other.example/q", { sameOrigin: true, pageOrigin: "https://docs.example" }), null);

  assert.deepStrictEqual(validateCitationUrl("/guide/", "https://docs.example"), { href: "/guide/", external: false });
  assert.deepStrictEqual(validateCitationUrl("https://docs.example/api/", "https://docs.example"), { href: "https://docs.example/api/", external: false });
  assert.deepStrictEqual(validateCitationUrl("https://ref.example.org/spec", "https://docs.example"), { href: "https://ref.example.org/spec", external: true });
  for (const bad of ["javascript:alert(1)", "data:text/html,hi", "http://insecure.example/", "https://u:p@ok.example/", "//evil.example/x", "/a\\b", "https://ok.example/\nbad"]) {
    assert.strictEqual(validateCitationUrl(bad, "https://docs.example"), null, bad);
  }

  const payload = buildAskPayload("search config", [
    { title: "Config", url: "/config/", heading: "Search", snippet: "Configure search options.", lang: "en" },
    { title: "Other", url: "/other/", heading: "Intro", snippet: "Unrelated topic.", lang: "en" },
  ], { model: "my-model", maxChunks: 1 });
  assert.strictEqual(payload.model, "my-model");
  assert.strictEqual(payload.chunks.length, 1);
  assert.strictEqual(payload.chunks[0].url, "/config/");
});

test("ask performs zero network on load, fetches chunks lazily, renders textContent + safe citations only", async () => {
  const html = '<!doctype html><html><body><div data-mt-ask data-endpoint="https://ask.example.com/api" ' +
    'data-chunks-url="/search-chunks.json" data-model="docs-v1" data-max-chunks="2">' +
    '<form><input data-mt-ask-input value="install guide"><button type="submit" data-mt-ask-submit>Ask</button></form>' +
    '<div data-mt-ask-status></div><div data-mt-ask-answer></div><ul data-mt-ask-citations></ul></div></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  const calls = [];
  w.fetch = async (url, opts) => {
    calls.push({ url, opts });
    if (url === "/search-chunks.json") {
      return {
        ok: true,
        status: 200,
        headers: { get: () => "application/json" },
        text: async () => JSON.stringify([{ title: "Install", url: "/install/", heading: "Guide", snippet: "Install guide steps", lang: "en" }]),
      };
    }
    return {
      ok: true,
      status: 200,
      headers: { get: () => "application/json" },
      text: async () => JSON.stringify({
        answer: "<img src=x onerror=alert(1)>Follow the install guide.",
        citations: [
          { title: "Install", url: "/install/" },
          { title: "External", url: "https://spec.example.org/doc" },
          { title: "Evil JS", url: "javascript:alert(1)" },
          { title: "Insecure", url: "http://bad.example/" },
        ],
      }),
    };
  };

  await run("ai/ask.js", w);
  assert.strictEqual(calls.length, 0, "zero network before user submit");
  assert.strictEqual(w.document.querySelector("[data-mt-ask-status]").getAttribute("role"), "status");

  w.document.querySelector("form").dispatchEvent(new w.Event("submit", { bubbles: true, cancelable: true }));
  await new Promise((r) => setTimeout(r, 25));

  assert.strictEqual(calls.length, 2);
  assert.strictEqual(calls[0].url, "/search-chunks.json");
  assert.strictEqual(calls[1].url, "https://ask.example.com/api");
  assert.strictEqual(calls[1].opts.method, "POST");
  assert.strictEqual(calls[1].opts.credentials, "omit");
  const sent = JSON.parse(calls[1].opts.body);
  assert.strictEqual(sent.model, "docs-v1");
  assert.strictEqual(sent.chunks.length, 1);

  const ans = w.document.querySelector("[data-mt-ask-answer]");
  assert.strictEqual(ans.querySelector("img"), null, "must never parse HTML in answer");
  assert.match(ans.textContent, /Follow the install guide/);

  const links = [...w.document.querySelectorAll("[data-mt-ask-citations] a")];
  assert.strictEqual(links.length, 2);
  assert.strictEqual(links[0].getAttribute("href"), "/install/");
  assert.strictEqual(links[0].getAttribute("rel"), null);
  assert.strictEqual(links[1].getAttribute("href"), "https://spec.example.org/doc");
  assert.strictEqual(links[1].getAttribute("rel"), "noopener noreferrer");
  assert.strictEqual(w.document.querySelector("[data-mt-ask-status]").textContent, "Answer ready.");
});

test("ask blocks bad endpoints, enforces timeout and response byte cap via role=status", async () => {
  const html = '<!doctype html><html><body>' +
    '<div id="bad" data-mt-ask data-endpoint="http://insecure.example/api"><input data-mt-ask-input value="hi"><button data-mt-ask-submit>Ask</button><div data-mt-ask-status></div></div>' +
    '<div id="big" data-mt-ask data-endpoint="https://ask.example.com/big" data-max-bytes="16"><input data-mt-ask-input value="hi"><button data-mt-ask-submit>Ask</button><div data-mt-ask-status></div></div>' +
    '<div id="slow" data-mt-ask data-endpoint="https://ask.example.com/slow" data-timeout-ms="20"><input data-mt-ask-input value="hi"><button data-mt-ask-submit>Ask</button><div data-mt-ask-status></div></div>' +
    '</body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  let count = 0;
  w.fetch = async (url, opts) => {
    count++;
    if (url.endsWith("/big")) {
      return { ok: true, status: 200, headers: { get: () => "100" }, text: async () => "x".repeat(100) };
    }
    return new Promise((_, reject) => {
      opts.signal.addEventListener("abort", () => {
        const err = new Error("aborted");
        err.name = "AbortError";
        reject(err);
      });
    });
  };
  await run("ai/ask.js", w);
  w.document.querySelector("#bad button").click();
  w.document.querySelector("#big button").click();
  w.document.querySelector("#slow button").click();
  await new Promise((r) => setTimeout(r, 80));

  assert.strictEqual(count, 2, "insecure endpoint must not call fetch");
  assert.match(w.document.querySelector("#bad [data-mt-ask-status]").textContent, /Blocked endpoint/);
  assert.match(w.document.querySelector("#big [data-mt-ask-status]").textContent, /exceeded 16 bytes/);
  assert.match(w.document.querySelector("#slow [data-mt-ask-status]").textContent, /timed out/);
});

test("ai/client.js loadChunks enforces relative path, traversal, ctrl, and byte cap guards", async () => {
  const { loadChunks, executeAsk, validateEndpoint } = await load("ai/client.js");
  assert.strictEqual(validateEndpoint("https://evil.example/api", { sameOrigin: true, pageOrigin: "" }), null);
  let hits = 0;
  const okFetch = async () => {
    hits++;
    return { ok: true, headers: { get: () => null }, text: async () => '[{"title":"Doc","url":"/doc/","snippet":"hi"}]' };
  };
  for (const bad of ["https://evil.example/chunks.json", "//evil.example/c.json", "/a\\b.json", "/a/../secret.json", "/docs/%2e%2e/secret.json", "/ok\n.json", ""]) {
    assert.strictEqual(await loadChunks(okFetch, bad), null, bad);
  }
  assert.strictEqual(hits, 0, "unsafe chunk URLs must never invoke fetch");
  const overFetch = async () => ({ ok: true, headers: { get: (k) => (k === "content-length" ? "999999" : null) }, body: { cancel: async () => {} } });
  assert.strictEqual(await loadChunks(overFetch, "/search-chunks.json", { maxBytes: 524288 }), null);
  const loaded = await loadChunks(okFetch, "/search-chunks.json");
  assert.strictEqual(loaded.length, 1);
  assert.strictEqual(hits, 1);

  const ac = new AbortController();
  const win = {
    setTimeout, clearTimeout,
    fetch: async (_u, opts) => new Promise((_, rej) => opts.signal.addEventListener("abort", () => {
      const e = new Error("aborted"); e.name = "AbortError"; rej(e);
    })),
  };
  setTimeout(() => ac.abort(), 10);
  const aborted = await executeAsk(win, { endpoint: "https://ask.example/v1", query: "q", signal: ac.signal, timeoutMs: 500 });
  assert.strictEqual(aborted.ok, false);
  assert.strictEqual(aborted.aborted, true);
  assert.strictEqual(aborted.timedOut, false);
});
