// Unit tests for script/mcp/worker-mcp.mjs (adr:modootoday/20261224135001).
const test = require("node:test");
const assert = require("node:assert");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "../../..");

function makeMockAssets() {
  const files = {
    "/llms.txt": ["# Demo", "- [Home](/index.md): Home page", "- [Guide](/guide/index.md): Setup guide"].join("\n"),
    "/search.json": JSON.stringify([
      { title: "Install", parent: "Guide", url: "/guide/", lang: "en", text: "Install the theme gem and build." },
    ]),
    "/ko/search.json": JSON.stringify([
      { title: "설치", parent: "가이드", url: "/ko/guide/", lang: "ko", text: "테마 설치 안내." },
    ]),
    "/guide/index.md": "# Guide\n\nMarkdown twin body.\n",
    "/guide/": "<!doctype html><html><body>Guide HTML</body></html>",
    "/assets/site.css": "body{}",
  };
  return {
    async fetch(req) {
      const p = new URL(req.url).pathname;
      if (!Object.hasOwn(files, p)) { return new Response("Not Found", { status: 404 }); }
      const ct = p.endsWith(".json") ? "application/json" : p.endsWith(".md") ? "text/markdown" : p.endsWith(".css") ? "text/css" : "text/html";
      return new Response(files[p], { status: 200, headers: { "content-type": ct } });
    },
  };
}

test("worker-mcp handles Streamable HTTP MCP 2026-07-28 / 2025-03-26 methods and tools", async () => {
  const { default: worker } = await import(path.join(ROOT, "script/mcp/worker-mcp.mjs"));
  const env = { SITE_ORIGIN: "https://example.com", ALLOWED_ORIGINS: "https://client.example", ASSETS: makeMockAssets() };
  const post = (body, headers = {}) => worker.fetch(new Request("https://example.com/mcp", {
    method: "POST",
    headers: { "content-type": "application/json", ...headers },
    body: JSON.stringify(body),
  }), env);

  const init = await (await post({ jsonrpc: "2.0", id: 1, method: "initialize" })).json();
  assert.strictEqual(init.result.protocolVersion, "2026-07-28");

  const list = await (await post({ jsonrpc: "2.0", id: 2, method: "tools/list" })).json();
  assert.deepStrictEqual(list.result.tools.map((t) => t.name), ["search_docs", "list_pages", "get_page", "get_outline", "search_by_tag", "get_api_endpoint"]);

  const search = await (await post({ jsonrpc: "2.0", id: 3, method: "tools/call", params: { name: "search_docs", arguments: { query: "gem" } } })).json();
  assert.strictEqual(JSON.parse(search.result.content[0].text)[0].url, "/guide/");

  const pages = await (await post({ jsonrpc: "2.0", id: 4, method: "tools/call", params: { name: "list_pages", arguments: { prefix: "/guide" } } })).json();
  assert.strictEqual(JSON.parse(pages.result.content[0].text).length, 1);

  const twin = await (await post({ jsonrpc: "2.0", id: 5, method: "tools/call", params: { name: "get_page", arguments: { path: "/guide/" } } })).json();
  assert.match(twin.result.content[0].text, /Markdown twin body/);

  const badPath = await (await post({ jsonrpc: "2.0", id: 6, method: "tools/call", params: { name: "get_page", arguments: { path: "/%2e%2e/secret.md" } } })).json();
  assert.strictEqual(badPath.result.isError, true);

  const notif = await post({ jsonrpc: "2.0", method: "notifications/initialized" });
  assert.strictEqual(notif.status, 202);
});

test("worker-mcp enforces Origin, method, Content-Type, body cap, and path guards", async () => {
  const { default: worker, safePath } = await import(path.join(ROOT, "script/mcp/worker-mcp.mjs"));
  const env = { SITE_ORIGIN: "https://example.com", ALLOWED_ORIGINS: "https://ok.example", ASSETS: makeMockAssets() };

  assert.strictEqual(safePath("/../etc/passwd"), null);
  assert.strictEqual(safePath("/%2e%2e/secret"), null);
  assert.strictEqual(safePath("//evil.example/x"), null);
  assert.strictEqual(safePath("/a\\b"), null);
  assert.strictEqual(safePath("/guide/"), "/guide/");

  const badOrigin = await worker.fetch(new Request("https://example.com/mcp", {
    method: "POST", headers: { "content-type": "application/json", origin: "https://evil.example" }, body: "{}",
  }), env);
  assert.strictEqual(badOrigin.status, 403);

  const badType = await worker.fetch(new Request("https://example.com/mcp", {
    method: "POST", headers: { "content-type": "text/plain" }, body: "{}",
  }), env);
  assert.strictEqual(badType.status, 415);

  const badMethod = await worker.fetch(new Request("https://example.com/mcp", { method: "DELETE" }), env);
  assert.strictEqual(badMethod.status, 405);

  const tooBig = await worker.fetch(new Request("https://example.com/mcp", {
    method: "POST", headers: { "content-type": "application/json" }, body: "x".repeat(17000),
  }), env);
  assert.strictEqual(tooBig.status, 413);

  const utf8Big = await worker.fetch(new Request("https://example.com/mcp", {
    method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ q: "가".repeat(6000) }),
  }), env);
  assert.strictEqual(utf8Big.status, 413);

  const unsetOpt = await worker.fetch(new Request("https://example.com/mcp", {
    method: "OPTIONS", headers: { origin: "https://evil.example" },
  }), { SITE_ORIGIN: "https://example.com", ASSETS: makeMockAssets() });
  assert.strictEqual(unsetOpt.status, 403);
  assert.strictEqual(unsetOpt.headers.get("access-control-allow-origin"), null);
});

test("worker-mcp negotiates Accept: text/markdown with Vary and Link discovery headers", async () => {
  const { default: worker } = await import(path.join(ROOT, "script/mcp/worker-mcp.mjs"));
  const env = { SITE_ORIGIN: "https://example.com", ASSETS: makeMockAssets() };

  const md = await worker.fetch(new Request("https://example.com/guide/", { headers: { accept: "text/markdown" } }), env);
  assert.strictEqual(md.status, 200);
  assert.match(md.headers.get("content-type"), /^text\/markdown/);
  assert.strictEqual(md.headers.get("vary"), "Accept");
  assert.match(md.headers.get("link"), /rel="alternate"; type="text\/markdown"/);
  assert.match(md.headers.get("link"), /\/llms\.txt/);
  assert.match(await md.text(), /Markdown twin body/);

  const enc = await worker.fetch(new Request("https://example.com/a%3B%2C%3E%22b/", { headers: { accept: "text/html" } }), env);
  assert.doesNotMatch(enc.headers.get("link"), /<[^>]*[;,"]/);

  const html = await worker.fetch(new Request("https://example.com/guide/", { headers: { accept: "text/html" } }), env);
  assert.strictEqual(html.status, 200);
  assert.strictEqual(html.headers.get("vary"), "Accept");
  assert.match(html.headers.get("link"), /\/guide\/index\.md/);

  const css = await worker.fetch(new Request("https://example.com/assets/site.css", { headers: { accept: "text/markdown" } }), env);
  assert.strictEqual(css.status, 200);
  assert.match(css.headers.get("content-type"), /^text\/css/);
});
