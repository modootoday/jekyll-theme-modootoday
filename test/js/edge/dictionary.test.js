// Tests for RFC 9842 Use-As-Dictionary serialization and edge adapter wiring (adr:modootoday/20261229011504).
const test = require("node:test");
const assert = require("node:assert/strict");
const path = require("node:path");
const { pathToFileURL } = require("node:url");

const edgeDir = path.resolve(__dirname, "../../../script/edge");
const loadMod = (name) => import(pathToFileURL(path.join(edgeDir, name)).href);

test("buildUseAsDictionaryHeader serializes string and object forms per RFC 9842", async () => {
  const { buildUseAsDictionaryHeader } = await loadMod("dictionary.mjs");
  const { buildEdgeHeaders } = await loadMod("headers.mjs");

  assert.equal(buildUseAsDictionaryHeader(), "");
  assert.equal(buildUseAsDictionaryHeader(null), "");
  assert.equal(buildUseAsDictionaryHeader("/assets/*.js"), 'match="/assets/*.js"');
  assert.equal(
    buildUseAsDictionaryHeader({ match: "/app/*.js", id: "app-v1", ttl: 86400, type: "raw" }),
    'match="/app/*.js", id="app-v1", ttl=86400, type=raw'
  );
  assert.equal(
    buildUseAsDictionaryHeader({ match: "/docs/v1.0/*", ttl: 0 }),
    'match="/docs/v1.0/*", ttl=0'
  );

  // Zero change when unset.
  assert.equal("Use-As-Dictionary" in buildEdgeHeaders({ contentUsage: "ai-train=n" }), false);
  const built = buildEdgeHeaders({ useAsDictionary: { match: "/assets/bundle.*.js", id: "b1", ttl: 3600, type: "raw" } });
  assert.equal(built["Use-As-Dictionary"], 'match="/assets/bundle.*.js", id="b1", ttl=3600, type=raw');
});

test("buildUseAsDictionaryHeader rejects traversal, injection, control chars, and invalid fields", async () => {
  const { buildUseAsDictionaryHeader, validateDictionaryMatch } = await loadMod("dictionary.mjs");

  const badMatches = [
    "",
    "assets/*.js",
    "//evil.example/x",
    "/a//b",
    "/a\\b",
    "/a/../b",
    "/a/..b",
    "/a/%2e%2e/b",
    "/a/%2E%2E/b",
    "/a/%2f%2fb",
    "/a/%5cb",
    "/a/%zz",
    '/a"b',
    "/a\r\nX-Evil: 1",
    "/a\nb",
    "/a\0b",
    "/a\x1fb",
    "/a\x7fb",
    "/caf\u0100",
  ];
  for (const m of badMatches) {
    assert.throws(() => validateDictionaryMatch(m), TypeError, `expected reject for match=${JSON.stringify(m)}`);
    assert.throws(() => buildUseAsDictionaryHeader(m), TypeError);
    assert.throws(() => buildUseAsDictionaryHeader({ match: m }), TypeError);
  }

  for (const bad of [false, 42, [], { match: 123 }]) {
    assert.throws(() => buildUseAsDictionaryHeader(bad), TypeError);
  }

  for (const badId of ["", "   ", 'id"bad', "id\\bad", "id\r\nX: 1", "id\0", "id\u0100"]) {
    assert.throws(() => buildUseAsDictionaryHeader({ match: "/ok/*", id: badId }), TypeError);
  }

  for (const badTtl of [-1, 1.5, NaN, Infinity, "3600", true]) {
    assert.throws(() => buildUseAsDictionaryHeader({ match: "/ok/*", ttl: badTtl }), TypeError);
  }

  for (const badType of ["", "raw type", 'raw"', "raw;evil", "raw\r\n", "raw\u0100", "1bad"]) {
    assert.throws(() => buildUseAsDictionaryHeader({ match: "/ok/*", type: badType }), TypeError);
  }
});

test("negotiateMarkdown and edge adapters emit Use-As-Dictionary only when opted in", async () => {
  const { negotiateMarkdown } = await loadMod("markdown-negotiate.mjs");
  const worker = await loadMod("worker-markdown.mjs");
  const deno = await loadMod("deno-markdown.mjs");
  const vercel = await loadMod("vercel-markdown.mjs");

  const assets = new Map([
    ["/guide/index.md", "# Guide\n\nBody"],
    ["/guide/", "<html>Guide</html>"],
  ]);
  const fetchAsset = async (p) => (assets.has(p) ? new Response(assets.get(p), { status: 200 }) : new Response("no", { status: 404 }));
  const mdReq = new Request("https://example.org/guide/", { headers: { Accept: "text/markdown" } });
  const htmlReq = new Request("https://example.org/guide/", { headers: { Accept: "text/html" } });

  const mdPlain = await negotiateMarkdown(mdReq, fetchAsset);
  assert.equal(mdPlain.headers.get("use-as-dictionary"), null);

  const mdDict = await negotiateMarkdown(mdReq, fetchAsset, {
    useAsDictionary: { match: "/guide/*", id: "guide-md", ttl: 600, type: "raw" },
  });
  assert.equal(mdDict.headers.get("use-as-dictionary"), 'match="/guide/*", id="guide-md", ttl=600, type=raw');

  const mockEnvBase = { ASSETS: { fetch: (u) => fetchAsset(new URL(typeof u === "string" ? u : u.url).pathname) } };
  const wPlain = await worker.default.fetch(htmlReq, mockEnvBase);
  assert.equal(wPlain.headers.get("use-as-dictionary"), null);

  const wEnvStr = await worker.default.fetch(htmlReq, { ...mockEnvBase, USE_AS_DICTIONARY: "/assets/*.js" });
  assert.equal(wEnvStr.headers.get("use-as-dictionary"), 'match="/assets/*.js"');

  const wEnvJson = await worker.default.fetch(htmlReq, {
    ...mockEnvBase,
    USE_AS_DICTIONARY: JSON.stringify({ match: "/app/*", id: "app", ttl: 120 }),
  });
  assert.equal(wEnvJson.headers.get("use-as-dictionary"), 'match="/app/*", id="app", ttl=120');

  await assert.rejects(
    () => worker.default.fetch(htmlReq, { ...mockEnvBase, USE_AS_DICTIONARY: "/../secret" }),
    TypeError
  );
  const { buildUseAsDictionaryHeader } = await loadMod("dictionary.mjs");
  for (const bad of ["/docs/%252e%252e/secret", "/docs/%25252e%25252e/secret", "/docs/%2525252e%2525252e/secret", "/docs/%252525252e%252525252e/secret", "/caf\u00e9"]) {
    assert.throws(() => buildUseAsDictionaryHeader({ match: bad }), TypeError, `expected reject for ${JSON.stringify(bad)}`);
  }

  const origFetch = globalThis.fetch;
  globalThis.fetch = (u) => fetchAsset(new URL(typeof u === "string" ? u : u.url).pathname);
  try {
    const dPlain = await deno.handleRequest(htmlReq, "https://example.org");
    assert.equal(dPlain.headers.get("use-as-dictionary"), null);
    const dDict = await deno.handleRequest(htmlReq, "https://example.org", {
      useAsDictionary: "/assets/*.js",
    });
    assert.equal(dDict.headers.get("use-as-dictionary"), 'match="/assets/*.js"');

    const vPlain = await vercel.default(htmlReq);
    assert.equal(vPlain.headers.get("use-as-dictionary"), null);
    const vDict = await vercel.default(htmlReq, {
      origin: "https://example.org",
      headers: { useAsDictionary: { match: "/docs/*", type: "raw" } },
    });
    assert.equal(vDict.headers.get("use-as-dictionary"), 'match="/docs/*", type=raw');
  } finally {
    globalThis.fetch = origFetch;
  }
});
