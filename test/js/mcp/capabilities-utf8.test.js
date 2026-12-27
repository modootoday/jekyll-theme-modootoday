// Tests for UTF-8 boundary truncation, resources, prompts, new tools, and Deno/Vercel adapters (adr:modootoday/20261225014503).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "../../..");

const OPENAPI_FIXTURE = JSON.stringify({
  openapi: "3.1.0",
  info: { title: "Demo API", version: "1.0.0" },
  paths: {
    "/v1/items": {
      get: {
        summary: "List items",
        description: "Returns paginated items.",
        operationId: "listItems",
        tags: ["items"],
        parameters: [{ name: "limit", in: "query", required: false, description: "Max rows" }],
        responses: { 200: { description: "OK" } },
      },
      post: {
        summary: "Create item",
        operationId: "createItem",
        tags: ["items"],
        responses: { 201: { description: "Created" } },
      },
    },
    "/v1/health": {
      get: { summary: "Health check", tags: ["ops"], responses: { 200: { description: "Healthy" } } },
    },
  },
});

const OUTLINE_MD = [
  "# Guide Title",
  "",
  "## Setup",
  "",
  "```md",
  "# Not a heading inside backticks",
  "## Also ignored",
  "```",
  "",
  "~~~markdown",
  "### Ignored tilde fence heading",
  "~~~",
  "",
  "### Step One ##",
  "#### Details",
  "",
].join("\n");

function makeSiteFixture(extraFiles = {}) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "mt-mcp-v25-"));
  const site = path.join(dir, "site");
  fs.mkdirSync(path.join(site, "guide"), { recursive: true });
  fs.mkdirSync(path.join(site, "api"), { recursive: true });
  fs.writeFileSync(path.join(site, "llms.txt"), [
    "# Demo",
    "- [Guide](/guide/index.md): Setup guide",
    "- [External](https://example.org/ext): Should be skipped in resources",
  ].join("\n"));
  fs.writeFileSync(path.join(site, "llms-full.txt"), "# Full docs\n\nAll content here.\n");
  fs.writeFileSync(path.join(site, "guide/index.md"), OUTLINE_MD);
  fs.writeFileSync(path.join(site, "openapi.json"), OPENAPI_FIXTURE);
  fs.writeFileSync(path.join(site, "search.json"), JSON.stringify([
    { title: "Install", parent: "Guide", url: "/guide/", lang: "en", tags: ["setup", "cli"], text: "Install cleanly." },
    { title: "API Ref", parent: "Docs", url: "/api/", lang: "en", tags: "api, rest", category: "reference", text: "OpenAPI endpoints." },
  ]));
  fs.writeFileSync(path.join(dir, "secret.md"), "SECRET");
  fs.symlinkSync(path.join(dir, "secret.md"), path.join(site, "sym.md"));
  for (const [rel, body] of Object.entries(extraFiles)) {
    const dest = path.join(site, rel);
    fs.mkdirSync(path.dirname(dest), { recursive: true });
    fs.writeFileSync(dest, body, "utf8");
  }
  return { dir, site };
}

function makeAssets(files) {
  return {
    async fetch(req) {
      const p = new URL(req.url).pathname;
      if (!Object.hasOwn(files, p)) { return new Response("Not Found", { status: 404 }); }
      const ct = p.endsWith(".json") ? "application/json" : p.endsWith(".md") ? "text/markdown" : "text/plain";
      return new Response(files[p], { status: 200, headers: { "content-type": ct } });
    },
  };
}

function assertValidUtf8Capped(text, maxBytes) {
  assert.ok(Buffer.byteLength(text, "utf8") <= maxBytes, `exceeded ${maxBytes}: ${Buffer.byteLength(text, "utf8")}`);
  assert.ok(!text.includes("\uFFFD"), "unexpected replacement character U+FFFD");
  assert.match(text, /\[truncated at 65536 bytes\]$/);
  const body = text.slice(0, text.lastIndexOf("\n\n[truncated at 65536 bytes]"));
  assert.ok(Buffer.byteLength(body, "utf8") <= maxBytes);
  // Ensure no unpaired UTF-16 surrogates remain.
  for (let i = 0; i < body.length; i++) {
    const c = body.charCodeAt(i);
    if (c >= 0xd800 && c <= 0xdbff) {
      const next = body.charCodeAt(i + 1);
      assert.ok(next >= 0xdc00 && next <= 0xdfff, `dangling high surrogate at ${i}`);
      i++;
    } else if (c >= 0xdc00 && c <= 0xdfff) {
      assert.fail(`dangling low surrogate at ${i}`);
    }
  }
}

test("UTF-8 helpers truncate KO, JA, and 4-byte emoji on exact code-point boundaries", async () => {
  const { MAX_PAGE_BYTES, formatCappedBytes, truncateUtf8, utf8BoundaryEnd } = await import(path.join(ROOT, "script/mcp/lib/utf8.mjs"));
  const samples = [
    ["ko", "가".repeat(25000)],
    ["ko-offset-1", "a" + "가".repeat(25000)],
    ["ko-offset-2", "ab" + "가".repeat(25000)],
    ["ja", "日本語テスト".repeat(5000)],
    ["emoji", "\u{1F600}".repeat(18000)],
    ["emoji-offset-1", "x" + "\u{1F680}".repeat(18000)],
    ["emoji-offset-2", "xy" + "\u{1F680}".repeat(18000)],
    ["emoji-offset-3", "xyz" + "\u{1F680}".repeat(18000)],
  ];
  for (const [label, str] of samples) {
    const res = truncateUtf8(str, MAX_PAGE_BYTES);
    assert.strictEqual(res.truncated, true, label);
    assert.ok(Buffer.byteLength(res.text, "utf8") <= MAX_PAGE_BYTES, label);
    assert.ok(!res.text.includes("\uFFFD"), `${label} contains U+FFFD`);
    assert.strictEqual(Buffer.from(res.text, "utf8").toString("utf8"), res.text, `${label} round-trip`);
    const capped = formatCappedBytes(Buffer.from(str, "utf8"), MAX_PAGE_BYTES);
    assertValidUtf8Capped(capped, MAX_PAGE_BYTES);
  }
  const small = truncateUtf8("안녕하세요 \u{1F600}", MAX_PAGE_BYTES);
  assert.strictEqual(small.truncated, false);
  assert.strictEqual(small.text, "안녕하세요 \u{1F600}");
  const invalidEnd = utf8BoundaryEnd(new Uint8Array([0x41, 0xf0, 0x9f, 0x98, 0x80]), 4);
  assert.strictEqual(invalidEnd, 1);
});

test("docs-mcp and worker-mcp cap KO/JA/emoji pages <= 65536 UTF-8 bytes without splitting chars", async () => {
  const { createServer } = await import(path.join(ROOT, "script/mcp/docs-mcp.mjs"));
  const { default: worker } = await import(path.join(ROOT, "script/mcp/worker-mcp.mjs"));
  const ko = "a" + "한글문서".repeat(7000);
  const ja = "ab" + "ドキュメント".repeat(5000);
  const emoji = "xyz" + "\u{1F4D8}\u2728".repeat(12000);
  const { dir, site } = makeSiteFixture({
    "ko.md": ko,
    "ja.md": ja,
    "emoji.md": emoji,
  });
  const env = {
    SITE_ORIGIN: "https://example.com",
    ASSETS: makeAssets({ "/ko.md": ko, "/ja.md": ja, "/emoji.md": emoji }),
  };
  try {
    const handle = createServer(site);
    for (const p of ["/ko.md", "/ja.md", "/emoji.md"]) {
      const sRes = handle({ jsonrpc: "2.0", id: 1, method: "tools/call", params: { name: "get_page", arguments: { path: p } } });
      assertValidUtf8Capped(sRes.result.content[0].text, 65536);

      const wRes = await (await worker.fetch(new Request("https://example.com/mcp", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ jsonrpc: "2.0", id: 1, method: "tools/call", params: { name: "get_page", arguments: { path: p } } }),
      }), env)).json();
      assertValidUtf8Capped(wRes.result.content[0].text, 65536);
    }
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test("docs-mcp supports resources/*, prompts/*, get_outline, search_by_tag, and get_api_endpoint", async () => {
  const { createServer } = await import(path.join(ROOT, "script/mcp/docs-mcp.mjs"));
  const { dir, site } = makeSiteFixture();
  try {
    const handle = createServer(site);
    const init = handle({ jsonrpc: "2.0", id: 1, method: "initialize" });
    assert.strictEqual(init.result.protocolVersion, "2026-07-28");
    assert.deepStrictEqual(Object.keys(init.result.capabilities).sort(), ["prompts", "resources", "skills", "tools"]);

    const rList = handle({ jsonrpc: "2.0", id: 2, method: "resources/list" }).result.resources;
    const uris = rList.map((r) => r.uri);
    assert.ok(uris.includes("modootoday:///llms.txt"));
    assert.ok(uris.includes("modootoday:///llms-full.txt"));
    assert.ok(uris.includes("modootoday:///guide/index.md"));
    assert.ok(uris.every((u) => u.startsWith("modootoday:///")));

    const rRead = handle({ jsonrpc: "2.0", id: 3, method: "resources/read", params: { uri: "modootoday:///llms-full.txt" } });
    assert.match(rRead.result.contents[0].text, /All content here/);

    for (const badUri of ["file:///etc/passwd", "https://example.com/a", "modootoday:///../secret.md", "modootoday:///%2e%2e/secret.md", "modootoday:///sym.md"]) {
      const bad = handle({ jsonrpc: "2.0", id: 4, method: "resources/read", params: { uri: badUri } });
      assert.ok(bad.error, `expected error for ${badUri}`);
    }

    const pList = handle({ jsonrpc: "2.0", id: 5, method: "prompts/list" }).result.prompts;
    assert.deepStrictEqual(pList.map((p) => p.name), ["summarize-page", "cite-sources", "explain-api-endpoint"]);

    const pGet = handle({ jsonrpc: "2.0", id: 6, method: "prompts/get", params: { name: "explain-api-endpoint", arguments: { endpoint: "/v1/items", method: "get" } } });
    assert.match(pGet.result.messages[0].content.text, /GET \/v1\/items/);

    const pMiss = handle({ jsonrpc: "2.0", id: 7, method: "prompts/get", params: { name: "summarize-page", arguments: {} } });
    assert.strictEqual(pMiss.error.code, -32602);
    const pCtrl = handle({ jsonrpc: "2.0", id: 8, method: "prompts/get", params: { name: "cite-sources", arguments: { topic: "a\nb" } } });
    assert.strictEqual(pCtrl.error.code, -32602);

    const outline = JSON.parse(handle({ jsonrpc: "2.0", id: 9, method: "tools/call", params: { name: "get_outline", arguments: { path: "/guide/", max_depth: 3 } } }).result.content[0].text);
    assert.deepStrictEqual(outline, [
      { level: 1, text: "Guide Title", anchor: "guide-title" },
      { level: 2, text: "Setup", anchor: "setup" },
      { level: 3, text: "Step One", anchor: "step-one" },
    ]);

    const byTag = JSON.parse(handle({ jsonrpc: "2.0", id: 10, method: "tools/call", params: { name: "search_by_tag", arguments: { tag: "cli" } } }).result.content[0].text);
    assert.strictEqual(byTag.length, 1);
    assert.strictEqual(byTag[0].url, "/guide/");

    const byCat = JSON.parse(handle({ jsonrpc: "2.0", id: 11, method: "tools/call", params: { name: "search_by_tag", arguments: { tag: "reference" } } }).result.content[0].text);
    assert.strictEqual(byCat[0].url, "/api/");

    const ep = JSON.parse(handle({ jsonrpc: "2.0", id: 12, method: "tools/call", params: { name: "get_api_endpoint", arguments: { path: "/v1/items", method: "POST" } } }).result.content[0].text);
    assert.strictEqual(ep.length, 1);
    assert.strictEqual(ep[0].operationId, "createItem");
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test("deno-mcp and vercel-mcp reuse shared HTTP handler with Origin, resources, prompts, and tools parity", async () => {
  const deno = await import(path.join(ROOT, "script/mcp/deno-mcp.mjs"));
  const vercel = await import(path.join(ROOT, "script/mcp/vercel-mcp.mjs"));
  assert.deepStrictEqual(vercel.config, { runtime: "edge" });

  const files = {
    "/llms.txt": "- [Guide](/guide/index.md): Setup\n",
    "/llms-full.txt": "# Full\n",
    "/guide/index.md": OUTLINE_MD,
    "/search.json": JSON.stringify([{ title: "API", url: "/api/", lang: "en", tags: ["ops"], text: "Health endpoint." }]),
    "/openapi.json": OPENAPI_FIXTURE,
  };
  const origFetch = globalThis.fetch;
  globalThis.fetch = async (input) => {
    const p = new URL(typeof input === "string" ? input : input.url).pathname;
    if (!Object.hasOwn(files, p)) { return new Response("Not Found", { status: 404 }); }
    return new Response(files[p], { status: 200, headers: { "content-type": "text/plain" } });
  };
  const origSite = process.env.SITE_ORIGIN;
  const origAllow = process.env.ALLOWED_ORIGINS;
  process.env.SITE_ORIGIN = "https://docs.example";
  process.env.ALLOWED_ORIGINS = "https://allowed.example";
  try {
    const call = (fn, body, headers = {}) => fn(new Request("https://docs.example/mcp", {
      method: "POST",
      headers: { "content-type": "application/json", ...headers },
      body: JSON.stringify(body),
    }));

    // Vercel reads process.env automatically.
    const vInit = await (await call(vercel.default, { jsonrpc: "2.0", id: 1, method: "initialize" }, { origin: "https://allowed.example" })).json();
    assert.strictEqual(vInit.result.serverInfo.name, "modootoday-vercel-mcp");
    assert.strictEqual(vInit.result.protocolVersion, "2026-07-28");

    const vBad = await call(vercel.default, { jsonrpc: "2.0", id: 2, method: "initialize" }, { origin: "https://evil.example" });
    assert.strictEqual(vBad.status, 403);
    assert.strictEqual(vBad.headers.get("access-control-allow-origin"), null);

    const vRes = await (await call(vercel.default, { jsonrpc: "2.0", id: 3, method: "resources/list" })).json();
    assert.ok(vRes.result.resources.some((r) => r.uri === "modootoday:///llms-full.txt"));

    // Deno honors injected env override (and Deno.env in runtime).
    const dEnv = { SITE_ORIGIN: "https://docs.example", ALLOWED_ORIGINS: "https://allowed.example" };
    const dInit = await (await deno.fetch(new Request("https://docs.example/mcp", {
      method: "POST",
      headers: { "content-type": "application/json", origin: "https://allowed.example" },
      body: JSON.stringify({ jsonrpc: "2.0", id: 1, method: "initialize" }),
    }), dEnv)).json();
    assert.strictEqual(dInit.result.serverInfo.name, "modootoday-deno-mcp");

    const dEp = await (await deno.fetch(new Request("https://docs.example/mcp", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ jsonrpc: "2.0", id: 2, method: "tools/call", params: { name: "get_api_endpoint", arguments: { query: "health" } } }),
    }), dEnv)).json();
    assert.strictEqual(JSON.parse(dEp.result.content[0].text)[0].path, "/v1/health");

    const dBad = await deno.fetch(new Request("https://docs.example/mcp", {
      method: "POST",
      headers: { "content-type": "application/json", origin: "https://evil.example" },
      body: JSON.stringify({ jsonrpc: "2.0", id: 3, method: "initialize" }),
    }), dEnv);
    assert.strictEqual(dBad.status, 403);
    assert.strictEqual(dBad.headers.get("access-control-allow-origin"), null);
  } finally {
    globalThis.fetch = origFetch;
    if (origSite === undefined) { delete process.env.SITE_ORIGIN; } else { process.env.SITE_ORIGIN = origSite; }
    if (origAllow === undefined) { delete process.env.ALLOWED_ORIGINS; } else { process.env.ALLOWED_ORIGINS = origAllow; }
  }
});
