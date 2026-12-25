// Tests for script/mcp/docs-mcp.mjs (adr:modootoday/20261224084502).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { spawnSync } = require("node:child_process");

const ROOT = path.resolve(__dirname, "../../..");

function makeFixture() {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "mt-mcp-"));
  const site = path.join(dir, "site");
  fs.mkdirSync(path.join(site, "ko"), { recursive: true });
  fs.mkdirSync(path.join(site, "guide"), { recursive: true });
  fs.writeFileSync(path.join(site, "llms.txt"), "# Site\n- [Home](/index.md): Site home\n- [Guide](/guide/index.md): Setup steps\n");
  fs.writeFileSync(path.join(site, "search.json"), JSON.stringify([
    { title: "Install", parent: "Guides", url: "/guide/", lang: "en", text: "Install the theme gem cleanly." },
    { title: "Config", parent: "", url: "/config/", lang: "en", text: "Configure search and PWA." },
  ]));
  fs.writeFileSync(path.join(site, "ko/search.json"), JSON.stringify([
    { title: "설치", parent: "가이드", url: "/ko/guide/", lang: "ko", text: "테마를 설치합니다." },
  ]));
  fs.writeFileSync(path.join(site, "guide/index.md"), "# Guide\n\nHello from Markdown twin.\n");
  fs.writeFileSync(path.join(dir, "secret.md"), "TOP SECRET");
  fs.symlinkSync(path.join(dir, "secret.md"), path.join(site, "leak.md"));
  return { dir, site };
}

test("docs-mcp handles initialize, tools/list, search_docs, list_pages, and get_page safely", async () => {
  const { createServer } = await import(path.join(ROOT, "script/mcp/docs-mcp.mjs"));
  const { dir, site } = makeFixture();
  try {
    const handle = createServer(site);
    const init = handle({ jsonrpc: "2.0", id: 1, method: "initialize" });
    assert.strictEqual(init.result.serverInfo.name, "modootoday-docs-mcp");
    assert.strictEqual(handle({ jsonrpc: "2.0", method: "notifications/initialized" }), null);

    const list = handle({ jsonrpc: "2.0", id: 2, method: "tools/list" });
    assert.deepStrictEqual(list.result.tools.map((t) => t.name), ["search_docs", "list_pages", "get_page", "get_outline", "search_by_tag", "get_api_endpoint"]);

    const search = JSON.parse(handle({ jsonrpc: "2.0", id: 3, method: "tools/call", params: { name: "search_docs", arguments: { query: "gem" } } }).result.content[0].text);
    assert.strictEqual(search[0].url, "/guide/");

    const searchKo = JSON.parse(handle({ jsonrpc: "2.0", id: 4, method: "tools/call", params: { name: "search_docs", arguments: { query: "설치", lang: "ko" } } }).result.content[0].text);
    assert.strictEqual(searchKo[0].url, "/ko/guide/");

    const pages = JSON.parse(handle({ jsonrpc: "2.0", id: 5, method: "tools/call", params: { name: "list_pages", arguments: { prefix: "/guide" } } }).result.content[0].text);
    assert.strictEqual(pages.length, 1);
    assert.strictEqual(pages[0].title, "Guide");

    const page = handle({ jsonrpc: "2.0", id: 6, method: "tools/call", params: { name: "get_page", arguments: { path: "/guide/" } } });
    assert.match(page.result.content[0].text, /Hello from Markdown twin/);

    const trav = handle({ jsonrpc: "2.0", id: 7, method: "tools/call", params: { name: "get_page", arguments: { path: "../secret.md" } } });
    assert.strictEqual(trav.result.isError, true);

    const sym = handle({ jsonrpc: "2.0", id: 8, method: "tools/call", params: { name: "get_page", arguments: { path: "/leak.md" } } });
    assert.strictEqual(sym.result.isError, true);

    const bad = handle({ jsonrpc: "2.0", id: 9, method: "nope/method" });
    assert.strictEqual(bad.error.code, -32601);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test("docs-mcp stdio CLI parses JSON-RPC lines and rejects invalid JSON", () => {
  const { dir, site } = makeFixture();
  try {
    const input = '{"jsonrpc":"2.0","id":1,"method":"tools/list"}\n{bad json\n';
    const res = spawnSync(process.execPath, [path.join(ROOT, "script/mcp/docs-mcp.mjs"), "--site", site], { input, encoding: "utf8" });
    assert.strictEqual(res.status, 0);
    const lines = res.stdout.trim().split("\n").map((l) => JSON.parse(l));
    assert.strictEqual(lines.length, 2);
    assert.strictEqual(lines[0].result.tools.length, 6);
    assert.strictEqual(lines[1].error.code, -32700);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});
