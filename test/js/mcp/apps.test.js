// Tests for optional static MCP Apps ui:// resources and tool _meta.ui metadata (adr:modootoday/20261228194504).
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "../../..");

const APPS_MANIFEST = JSON.stringify({
  apps: [
    {
      uri: "ui://docs/search-panel",
      name: "Search Panel",
      description: "Interactive docs search viewer.",
      mimeType: "text/html;profile=mcp-app",
      tool: "search_docs",
      html: "<!doctype html><html><body>Search UI</body></html>",
    },
    {
      uri: "ui://docs/plain-widget",
      name: "Plain Widget",
      description: "Text widget without tool binding.",
      text: "Hello widget",
    },
    { uri: "ui://../escape", name: "Traversal", html: "<p>bad</p>" },
    { uri: "ui://a/%2e%2e/b", name: "Encoded Traversal", html: "<p>bad</p>" },
    { uri: "ui://a\\b", name: "Backslash", html: "<p>bad</p>" },
    { uri: "ui://a/b?x=1", name: "Query", html: "<p>bad</p>" },
    { uri: "ui://a/b#frag", name: "Fragment", html: "<p>bad</p>" },
    { uri: "https://example.org/app", name: "Wrong Scheme", html: "<p>bad</p>" },
    { uri: "ui://docs/no-body", name: "Missing Body" },
  ],
});

function makeSite(extraFiles = {}) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "mt-mcp-apps-"));
  const site = path.join(dir, "site");
  fs.mkdirSync(site, { recursive: true });
  fs.writeFileSync(path.join(site, "llms.txt"), "- [Home](/index.md): Home\n");
  for (const [rel, body] of Object.entries(extraFiles)) {
    const dest = path.join(site, rel);
    fs.mkdirSync(path.dirname(dest), { recursive: true });
    fs.writeFileSync(dest, body);
  }
  return { dir, site };
}

test("isValidUiUri enforces strict ui:// shape and rejects traversal, backslashes, queries, fragments", async () => {
  const { isValidUiUri } = await import(path.join(ROOT, "script/mcp/lib/apps.mjs"));

  assert.equal(isValidUiUri("ui://docs/search-panel"), true);
  assert.equal(isValidUiUri("ui://app_1.0/view-2"), true);
  assert.equal(isValidUiUri("ui://widget"), true);

  for (const bad of [
    "",
    null,
    undefined,
    42,
    "https://example.org/ui",
    "file:///etc/passwd",
    "skill://search-docs",
    "ui://",
    "ui:///leading-slash",
    "ui://a//b",
    "ui://a/../b",
    "ui://..",
    "ui://.",
    "ui://a/./b",
    "ui://%2e%2e/secret",
    "ui://a/%252e%252e/b",
    "ui://a\\b",
    "ui://a/b%5cc",
    "ui://a%2fb",
    "ui://a%2Fb",
    "ui://a%252fb",
    "ui://a/b?foo=bar",
    "ui://a/b#section",
    "ui://a/b\r\nc",
    "ui://a/b c",
    "ui://a://b",
    `ui://${"a".repeat(260)}`,
  ]) {
    assert.equal(isValidUiUri(bad), false, `expected invalid for ${JSON.stringify(bad)}`);
  }
});

test("docs-mcp produces zero change when no mcp-apps manifest exists", async () => {
  const { createServer } = await import(path.join(ROOT, "script/mcp/docs-mcp.mjs"));
  const { dir, site } = makeSite();
  try {
    const handle = createServer(site);
    const disc = handle({ jsonrpc: "2.0", id: 1, method: "server/discover" });
    assert.equal(disc.result.capabilities.ui, undefined);
    const init = handle({ jsonrpc: "2.0", id: 11, method: "initialize" });
    assert.equal(init.result.capabilities.ui, undefined);

    const tools = handle({ jsonrpc: "2.0", id: 2, method: "tools/list" }).result.tools;
    assert.ok(tools.every((t) => t._meta === undefined));

    const resources = handle({ jsonrpc: "2.0", id: 3, method: "resources/list" }).result.resources;
    assert.ok(resources.every((r) => !r.uri.startsWith("ui://")));

    const miss = handle({ jsonrpc: "2.0", id: 4, method: "resources/read", params: { uri: "ui://docs/missing" } });
    assert.equal(miss.error.code, -32002);

    const bad = handle({ jsonrpc: "2.0", id: 5, method: "resources/read", params: { uri: "ui://../secret" } });
    assert.equal(bad.error.code, -32602);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test("docs-mcp exposes validated ui:// resources and tool _meta.ui from /mcp-apps.json and /_data/mcp_apps.json", async () => {
  const { createServer } = await import(path.join(ROOT, "script/mcp/docs-mcp.mjs"));

  for (const manifestPath of ["mcp-apps.json", "_data/mcp_apps.json"]) {
    const { dir, site } = makeSite({ [manifestPath]: APPS_MANIFEST });
    try {
      const handle = createServer(site);

      const disc = handle({ jsonrpc: "2.0", id: 1, method: "server/discover" });
      assert.deepEqual(disc.result.capabilities.ui, {});
      const init = handle({ jsonrpc: "2.0", id: 11, method: "initialize" });
      assert.deepEqual(init.result.capabilities.ui, {});

      const resources = handle({ jsonrpc: "2.0", id: 2, method: "resources/list" }).result.resources;
      const uiRes = resources.filter((r) => r.uri.startsWith("ui://"));
      assert.deepEqual(uiRes.map((r) => r.uri), ["ui://docs/search-panel", "ui://docs/plain-widget"]);
      assert.equal(uiRes[0].mimeType, "text/html;profile=mcp-app");
      assert.equal(uiRes[1].mimeType, "text/html; charset=utf-8");

      const tools = handle({ jsonrpc: "2.0", id: 3, method: "tools/list" }).result.tools;
      const searchTool = tools.find((t) => t.name === "search_docs");
      const getPageTool = tools.find((t) => t.name === "get_page");
      assert.deepEqual(searchTool._meta, { ui: { resourceUri: "ui://docs/search-panel" } });
      assert.equal(getPageTool._meta, undefined);

      const readHtml = handle({ jsonrpc: "2.0", id: 4, method: "resources/read", params: { uri: "ui://docs/search-panel" } });
      assert.equal(readHtml.result.contents[0].uri, "ui://docs/search-panel");
      assert.equal(readHtml.result.contents[0].mimeType, "text/html;profile=mcp-app");
      assert.match(readHtml.result.contents[0].text, /Search UI/);

      const readText = handle({ jsonrpc: "2.0", id: 5, method: "resources/read", params: { uri: "ui://docs/plain-widget" } });
      assert.equal(readText.result.contents[0].text, "Hello widget");

      assert.equal(handle({ jsonrpc: "2.0", id: 6, method: "resources/read", params: { uri: "ui://../escape" } }).error.code, -32602);
      assert.equal(handle({ jsonrpc: "2.0", id: 7, method: "resources/read", params: { uri: "ui://docs/unknown" } }).error.code, -32002);
    } finally {
      fs.rmSync(dir, { recursive: true, force: true });
    }
  }
});

test("worker-mcp serves ui:// resources and tool _meta.ui asynchronously", async () => {
  const { default: worker } = await import(path.join(ROOT, "script/mcp/worker-mcp.mjs"));
  const files = {
    "/llms.txt": "- [Home](/index.md): Home\n",
    "/mcp-apps.json": APPS_MANIFEST,
  };
  const env = {
    SITE_ORIGIN: "https://docs.example",
    ASSETS: {
      async fetch(req) {
        const p = new URL(req.url).pathname;
        return Object.hasOwn(files, p) ? new Response(files[p], { status: 200 }) : new Response("Not Found", { status: 404 });
      },
    },
  };
  const post = (body) => worker.fetch(new Request("https://docs.example/mcp", {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify(body),
  }), env).then((r) => r.json());

  const disc = await post({ jsonrpc: "2.0", id: 1, method: "server/discover" });
  assert.deepEqual(disc.result.capabilities.ui, {});
  const init = await post({ jsonrpc: "2.0", id: 11, method: "initialize" });
  assert.deepEqual(init.result.capabilities.ui, {});

  const list = await post({ jsonrpc: "2.0", id: 2, method: "resources/list" });
  assert.ok(list.result.resources.some((r) => r.uri === "ui://docs/search-panel"));

  const tools = await post({ jsonrpc: "2.0", id: 3, method: "tools/list" });
  const searchTool = tools.result.tools.find((t) => t.name === "search_docs");
  assert.deepEqual(searchTool._meta, { ui: { resourceUri: "ui://docs/search-panel" } });

  const read = await post({ jsonrpc: "2.0", id: 4, method: "resources/read", params: { uri: "ui://docs/search-panel" } });
  assert.match(read.result.contents[0].text, /Search UI/);

  const bad = await post({ jsonrpc: "2.0", id: 5, method: "resources/read", params: { uri: "ui://a/b?x=1" } });
  assert.equal(bad.error.code, -32602);
});

test("readAppsFromSync and readAppsFromAsync fall back to /_data/mcp_apps.json if primary read throws", async () => {
  const { readAppsFromSync, readAppsFromAsync } = await import(path.join(ROOT, "script/mcp/lib/apps.mjs"));
  const encoded = new TextEncoder().encode(APPS_MANIFEST);
  const syncApps = readAppsFromSync((rel) => {
    if (rel === "/mcp-apps.json") { throw new Error("boom"); }
    return { bytes: encoded, truncated: false };
  });
  assert.equal(syncApps.length, 2);

  const asyncApps = await readAppsFromAsync(async (rel) => {
    if (rel === "/mcp-apps.json") { throw new Error("boom"); }
    return { bytes: encoded, truncated: false };
  });
  assert.equal(asyncApps.length, 2);
});

test("sanitizeMimeType allowlists safe types and rejects unsafe types or params", async () => {
  const { sanitizeMimeType, parseAppsManifest } = await import(path.join(ROOT, "script/mcp/lib/apps.mjs"));
  for (const ok of ["text/html", "text/html; charset=utf-8", "text/html;profile=mcp-app", "text/plain", "application/json", "image/svg+xml"]) {
    assert.equal(sanitizeMimeType(ok), ok);
  }
  assert.equal(sanitizeMimeType(undefined), "text/html; charset=utf-8");
  for (const bad of ["text/javascript", "application/octet-stream", 'text/html; profile="bad"', "text/html; a=1\r\nb=2", "text/html;", "", 123]) {
    assert.equal(sanitizeMimeType(bad), null, `expected reject for ${JSON.stringify(bad)}`);
  }
  const parsed = parseAppsManifest({
    apps: [
      { uri: "ui://ok/svg", name: "SVG", mimeType: "image/svg+xml", text: "<svg/>" },
      { uri: "ui://bad/js", name: "JS", mimeType: "text/javascript", text: "alert(1)" },
      { uri: "ui://bad/q", name: "Quoted", mimeType: 'text/html; x="y"', html: "<p>x</p>" },
    ],
  });
  assert.deepEqual(parsed.map((a) => a.uri), ["ui://ok/svg"]);
});

test("resources/read attaches default read-only _meta.ui.csp on HTML and respects valid custom CSP", async () => {
  const { DEFAULT_UI_CSP, parseAppsManifest, readAppResource } = await import(path.join(ROOT, "script/mcp/lib/apps.mjs"));
  const apps = parseAppsManifest({
    apps: [
      { uri: "ui://a/default", name: "Default", html: "<p>hi</p>" },
      { uri: "ui://a/custom", name: "Custom", html: "<p>hi</p>", _meta: { ui: { csp: "default-src 'none'; script-src 'none'" } } },
      { uri: "ui://a/bad-csp", name: "Bad CSP", html: "<p>hi</p>", _meta: { ui: { csp: "default-src 'none'\nX: 1" } } },
      { uri: "ui://a/wild-csp", name: "Wild CSP", html: "<p>hi</p>", _meta: { ui: { csp: "default-src *" } } },
      { uri: "ui://a/uni-csp", name: "Uni CSP", html: "<p>hi</p>", _meta: { ui: { csp: "default-src 'none'\u2028" } } },
      { uri: "ui://a/svg", name: "SVG", mimeType: "image/svg+xml", text: "<svg/>" },
      { uri: "ui://a/json", name: "JSON", mimeType: "application/json", text: "{}" },
    ],
  });
  assert.equal(readAppResource(apps, "ui://a/default").result.contents[0]._meta.ui.csp, DEFAULT_UI_CSP);
  assert.equal(readAppResource(apps, "ui://a/custom").result.contents[0]._meta.ui.csp, "default-src 'none'; script-src 'none'");
  assert.equal(readAppResource(apps, "ui://a/bad-csp").result.contents[0]._meta.ui.csp, DEFAULT_UI_CSP);
  assert.equal(readAppResource(apps, "ui://a/wild-csp").result.contents[0]._meta.ui.csp, DEFAULT_UI_CSP);
  assert.equal(readAppResource(apps, "ui://a/uni-csp").result.contents[0]._meta.ui.csp, DEFAULT_UI_CSP);
  assert.equal(readAppResource(apps, "ui://a/svg").result.contents[0]._meta.ui.csp, DEFAULT_UI_CSP);
  assert.equal(readAppResource(apps, "ui://a/json").result.contents[0]._meta, undefined);
});
