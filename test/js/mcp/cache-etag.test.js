// Tests for MCP 2026-07-28 cache hints, weak ETag (double FNV-1a), and HTTP 304 responses (adr:modootoday/20261230105003).
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "../../..");

const SKILLS_INDEX = JSON.stringify({
  skills: [{ name: "search-docs", description: "Search docs.", url: "/.well-known/agent-skills/search-docs/SKILL.md" }],
});
const APPS_MANIFEST = JSON.stringify({
  apps: [{ uri: "ui://docs/card", name: "Card", html: "<p>Card</p>" }],
});

function makeSiteFixture() {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "mt-mcp-cache-"));
  const site = path.join(dir, "site");
  fs.mkdirSync(path.join(site, ".well-known/agent-skills/search-docs"), { recursive: true });
  fs.mkdirSync(path.join(site, "guide"), { recursive: true });
  fs.writeFileSync(path.join(site, "llms.txt"), "- [Guide](/guide/index.md): Guide\n");
  fs.writeFileSync(path.join(site, "guide/index.md"), "# Guide\n\nCached body.\n");
  fs.writeFileSync(path.join(site, ".well-known/agent-skills/index.json"), SKILLS_INDEX);
  fs.writeFileSync(path.join(site, ".well-known/agent-skills/search-docs/SKILL.md"), "# Search\n\nSkill.\n");
  fs.writeFileSync(path.join(site, "mcp-apps.json"), APPS_MANIFEST);
  fs.writeFileSync(path.join(site, "search.json"), JSON.stringify([{ title: "Guide", url: "/guide/", lang: "en", text: "Hello" }]));
  return { dir, site };
}

function makeAssets() {
  const files = {
    "/llms.txt": "- [Guide](/guide/index.md): Guide\n",
    "/guide/index.md": "# Guide\n\nCached edge body.\n",
    "/.well-known/agent-skills/index.json": SKILLS_INDEX,
    "/.well-known/agent-skills/search-docs/SKILL.md": "# Search\n\nEdge skill.\n",
    "/mcp-apps.json": APPS_MANIFEST,
    "/search.json": JSON.stringify([{ title: "Guide", url: "/guide/", lang: "en", text: "Hello" }]),
  };
  return {
    async fetch(req) {
      const p = new URL(req.url).pathname;
      return Object.hasOwn(files, p) ? new Response(files[p], { status: 200 }) : new Response("Not Found", { status: 404 });
    },
  };
}

test("cache.mjs is runtime-agnostic with zero Node imports and valid helper contracts", async () => {
  const src = fs.readFileSync(path.join(ROOT, "script/mcp/lib/cache.mjs"), "utf8");
  assert.doesNotMatch(src, /from\s+["']node:/);
  assert.doesNotMatch(src, /require\s*\(/);

  const cache = await import(path.join(ROOT, "script/mcp/lib/cache.mjs"));
  assert.equal(cache.DEFAULT_CACHE_TTL_MS, 300000);
  assert.equal(cache.isCacheHintVersion("2026-07-28"), true);
  assert.equal(cache.isCacheHintVersion("2026-09-01"), true);
  assert.equal(cache.isCacheHintVersion("2025-03-26"), false);
  assert.equal(cache.isCacheHintVersion("2026-7-28"), false);
  assert.equal(cache.isCacheHintVersion("latest"), false);
  assert.equal(cache.isCacheHintVersion(undefined), false);

  assert.deepEqual(cache.cacheMeta(), { ttlMs: 300000, cacheScope: "public" });
  assert.deepEqual(cache.cacheMeta(60000), { ttlMs: 60000, cacheScope: "public" });
  assert.deepEqual(cache.cacheMeta(-1), { ttlMs: 300000, cacheScope: "public" });

  const merged = cache.withCacheMeta({ tools: [], _meta: { custom: "keep" } }, "2026-07-28", 120000);
  assert.deepEqual(merged._meta, { custom: "keep", ttlMs: 120000, cacheScope: "public" });
  const untouched = cache.withCacheMeta({ tools: [] }, "2025-03-26");
  assert.equal(untouched._meta, undefined);

  assert.equal(cache.mergeVary("Origin", "Origin", "MCP-Protocol-Version", "mcp-protocol-version"), "Origin, MCP-Protocol-Version");
});

test("computeWeakEtag and ifNoneMatchHit implement deterministic weak ETags and RFC 9110 weak comparison", async () => {
  const { computeWeakEtag, ifNoneMatchHit } = await import(path.join(ROOT, "script/mcp/lib/cache.mjs"));

  const e1 = computeWeakEtag('{"ok":true}');
  const e2 = computeWeakEtag('{"ok":true}');
  const e3 = computeWeakEtag('{"ok":false}');
  const eKo = computeWeakEtag("한글 테스트 😀");
  const eBytes = computeWeakEtag(new TextEncoder().encode("한글 테스트 😀"));
  const eObj = computeWeakEtag({ ok: true });

  assert.match(e1, /^W\/"[0-9a-f]{16}"$/);
  assert.equal(e1, e2);
  assert.notEqual(e1, e3);
  assert.equal(eKo, eBytes);
  assert.equal(e1, eObj);

  const reqWith = (val) => new Request("https://docs.example/mcp", { headers: val === null ? {} : { "If-None-Match": val } });
  const bare = e1.slice(2); // "<hex>"

  assert.equal(ifNoneMatchHit(reqWith(e1), e1), true);
  assert.equal(ifNoneMatchHit(reqWith(bare), e1), true);
  assert.equal(ifNoneMatchHit(reqWith(e1), bare), true);
  assert.equal(ifNoneMatchHit(reqWith(`"other", ${e1}`), e1), true);
  assert.equal(ifNoneMatchHit(reqWith(`"a,b", ${bare}, "c"`), e1), true);
  assert.equal(ifNoneMatchHit(reqWith("*"), e1), true);
  assert.equal(ifNoneMatchHit(reqWith(null), e1), false);
  assert.equal(ifNoneMatchHit(reqWith(""), e1), false);
  assert.equal(ifNoneMatchHit(reqWith('"0000000000000000"'), e1), false);
  assert.equal(ifNoneMatchHit(reqWith(`w/${bare}`), e1), false);
  assert.equal(ifNoneMatchHit(reqWith("unquoted"), e1), false);
});

test("docs-mcp attaches _meta ttlMs/cacheScope on 2026-07-28 cacheable methods and omits on 2025-03-26", async () => {
  const { createServer } = await import(path.join(ROOT, "script/mcp/docs-mcp.mjs"));
  const { dir, site } = makeSiteFixture();
  try {
    const hNew = createServer(site);
    const hOld = createServer(site, { protocolVersion: "2025-03-26" });

    const calls = [
      { method: "server/discover" },
      { method: "tools/list" },
      { method: "prompts/list" },
      { method: "resources/list" },
      { method: "resources/read", params: { uri: "modootoday:///guide/index.md" } },
      { method: "resources/read", params: { uri: "skill://search-docs" } },
      { method: "resources/read", params: { uri: "ui://docs/card" } },
      { method: "skills/list" },
      { method: "skills/get", params: { name: "search-docs" } },
    ];

    for (const c of calls) {
      const rNew = hNew({ jsonrpc: "2.0", id: 1, ...c });
      assert.deepEqual(rNew.result._meta, { ttlMs: 300000, cacheScope: "public" }, `expected _meta on 2026-07-28 ${c.method}`);

      const rOld = hOld({ jsonrpc: "2.0", id: 2, ...c });
      assert.equal(rOld.result._meta, undefined, `expected no _meta on 2025-03-26 ${c.method}`);
    }

    // Per-request params.protocolVersion 2025-03-26 suppresses cache hints on default server.
    const rParamOld = hNew({ jsonrpc: "2.0", id: 3, method: "tools/list", params: { protocolVersion: "2025-03-26" } });
    assert.equal(rParamOld.result._meta, undefined);

    // Non-cacheable methods and errors omit cache _meta.
    const init = hNew({ jsonrpc: "2.0", id: 4, method: "initialize" });
    assert.equal(init.result._meta, undefined);
    const call = hNew({ jsonrpc: "2.0", id: 5, method: "tools/call", params: { name: "search_docs", arguments: { query: "Guide" } } });
    assert.equal(call.result._meta, undefined);
    const miss = hNew({ jsonrpc: "2.0", id: 6, method: "resources/read", params: { uri: "modootoday:///missing.md" } });
    assert.equal(miss.error.code, -32002);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test("HTTP adapter emits ETag/Cache-Control/Vary on 2026-07-28, serves 304 on If-None-Match, and skips errors/2025-03-26", async () => {
  const { default: worker } = await import(path.join(ROOT, "script/mcp/worker-mcp.mjs"));
  const { computeWeakEtag } = await import(path.join(ROOT, "script/mcp/lib/cache.mjs"));
  const env = { SITE_ORIGIN: "https://docs.example", ALLOWED_ORIGINS: "https://app.example", ASSETS: makeAssets() };
  const post = (body, headers = {}) => worker.fetch(new Request("https://docs.example/mcp", {
    method: "POST",
    headers: { "content-type": "application/json", origin: "https://app.example", ...headers },
    body: JSON.stringify(body),
  }), env);

  const cacheableBodies = [
    { jsonrpc: "2.0", id: 1, method: "server/discover" },
    { jsonrpc: "2.0", id: 2, method: "tools/list" },
    { jsonrpc: "2.0", id: 3, method: "prompts/list" },
    { jsonrpc: "2.0", id: 4, method: "resources/list" },
    { jsonrpc: "2.0", id: 5, method: "resources/read", params: { uri: "modootoday:///guide/index.md" } },
    { jsonrpc: "2.0", id: 6, method: "skills/list" },
    { jsonrpc: "2.0", id: 7, method: "skills/get", params: { name: "search-docs" } },
  ];

  for (const body of cacheableBodies) {
    const res = await post(body);
    assert.equal(res.status, 200);
    const raw = await res.text();
    const etag = res.headers.get("etag");
    assert.equal(etag, computeWeakEtag(raw), body.method);
    assert.equal(res.headers.get("cache-control"), "public, max-age=300", body.method);
    assert.equal(res.headers.get("vary"), "Origin, MCP-Protocol-Version", body.method);
    assert.equal(res.headers.get("access-control-allow-origin"), "https://app.example");
    assert.deepEqual(JSON.parse(raw).result._meta, { ttlMs: 300000, cacheScope: "public" });

    // 304 Not Modified on exact weak ETag, strong tag, list, and wildcard.
    const bare = etag.slice(2);
    for (const inm of [etag, bare, `"miss", ${etag}`, "*"]) {
      const r304 = await post(body, { "If-None-Match": inm });
      assert.equal(r304.status, 304, `${body.method} ${inm}`);
      assert.equal(await r304.text(), "");
      assert.equal(r304.headers.get("etag"), etag);
      assert.equal(r304.headers.get("cache-control"), "public, max-age=300");
      assert.equal(r304.headers.get("vary"), "Origin, MCP-Protocol-Version");
      assert.equal(r304.headers.get("mcp-protocol-version"), "2026-07-28");
      assert.equal(r304.headers.get("access-control-allow-origin"), "https://app.example");
    }

    // Mismatched If-None-Match returns 200 with payload.
    const r200 = await post(body, { "If-None-Match": '"deadbeefdeadbeef"' });
    assert.equal(r200.status, 200);
    assert.equal(await r200.text(), raw);
  }

  // 2025-03-26 header overrides params.protocolVersion and emits no ETag or cache hints.
  const oldRes = await post(
    { jsonrpc: "2.0", id: 10, method: "tools/list", params: { protocolVersion: "2026-07-28" } },
    { "MCP-Protocol-Version": "2025-03-26" },
  );
  assert.equal(oldRes.status, 200);
  assert.equal(oldRes.headers.get("etag"), null);
  assert.equal(oldRes.headers.get("cache-control"), null);
  assert.equal(oldRes.headers.get("vary"), "Origin");
  assert.equal((await oldRes.json()).result._meta, undefined);

  // Non-cacheable methods and errors never emit ETag or public Cache-Control.
  const tc = await post({ jsonrpc: "2.0", id: 11, method: "tools/call", params: { name: "search_docs", arguments: { query: "Hello" } } });
  assert.equal(tc.status, 200);
  assert.equal(tc.headers.get("etag"), null);

  const init = await post({ jsonrpc: "2.0", id: 12, method: "initialize" });
  assert.equal(init.status, 200);
  assert.equal(init.headers.get("etag"), null);

  const rpcErr = await post({ jsonrpc: "2.0", id: 13, method: "resources/read", params: { uri: "modootoday:///missing.md" } });
  assert.equal(rpcErr.status, 200);
  assert.equal(rpcErr.headers.get("etag"), null);
  assert.equal((await rpcErr.json()).error.code, -32002);

  const badVer = await post({ jsonrpc: "2.0", id: 14, method: "tools/list" }, { "MCP-Protocol-Version": "2020-01-01" });
  assert.equal(badVer.status, 400);
  assert.equal(badVer.headers.get("etag"), null);

  const badOrigin = await post({ jsonrpc: "2.0", id: 15, method: "tools/list" }, { origin: "https://evil.example" });
  assert.equal(badOrigin.status, 403);
  assert.equal(badOrigin.headers.get("etag"), null);

  // CORS exposes ETag and allows If-None-Match; cacheResponseHeaders deduplicates capitalized Vary.
  const okCors = await post({ jsonrpc: "2.0", id: 16, method: "tools/list" }, { origin: "https://app.example" });
  assert.match(okCors.headers.get("access-control-allow-headers") || "", /If-None-Match/);
  assert.match(okCors.headers.get("access-control-expose-headers") || "", /\bETag\b/);
  const { cacheResponseHeaders } = await import(path.join(ROOT, "script/mcp/lib/cache.mjs"));
  const hdrs = cacheResponseHeaders({ Vary: "Accept" }, 'W/"abcd"', 60000);
  assert.equal(hdrs.Vary, undefined);
  assert.equal(hdrs.vary, "Accept, Origin, MCP-Protocol-Version");
});
