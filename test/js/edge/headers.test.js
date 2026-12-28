// Tests for declarative edge response headers and adapter wiring (adr:modootoday/20261228194504).
const test = require("node:test");
const assert = require("node:assert/strict");
const path = require("node:path");
const { pathToFileURL } = require("node:url");

const edgeDir = path.resolve(__dirname, "../../../script/edge");
const loadMod = (name) => import(pathToFileURL(path.join(edgeDir, name)).href);

test("buildEdgeHeaders emits configured headers and omits unset ones", async () => {
  const { buildEdgeHeaders } = await loadMod("headers.mjs");
  assert.deepEqual(buildEdgeHeaders(), {});
  assert.deepEqual(buildEdgeHeaders({ contentUsage: undefined, contentSignal: null, links: [] }), {});

  const built = buildEdgeHeaders({
    contentUsage: "ai-train=n, search=y",
    contentSignal: "ai-train=no, search=yes, ai-input=no",
    speculationRules: '"/speculation-rules.json"',
    describedby: "/llms.txt",
    apiCatalog: "/.well-known/api-catalog",
    markdownAlt: "/guide/index.md",
    links: [{ href: "https://example.org/docs", rel: "documentation", type: "text/html", title: "Docs" }],
  });

  assert.equal(built["Content-Usage"], "ai-train=n, search=y");
  assert.equal(built["Content-Signal"], "ai-train=no, search=yes, ai-input=no");
  assert.equal(built["Speculation-Rules"], '"/speculation-rules.json"');
  assert.equal(
    built.Link,
    [
      '<https://example.org/docs>; rel="documentation"; type="text/html"; title="Docs"',
      '</llms.txt>; rel="describedby"',
      '</.well-known/api-catalog>; rel="api-catalog"; type="application/linkset+json"',
      '</guide/index.md>; rel="alternate"; type="text/markdown"',
    ].join(", ")
  );
});

test("buildEdgeHeaders and assertSafeHeader reject CRLF, control chars, and unsafe Link hrefs", async () => {
  const { buildEdgeHeaders, assertSafeHeader } = await loadMod("headers.mjs");

  for (const badVal of ["ok\r\nX-Evil: 1", "ok\nX-Evil: 1", "ok\0val", "ok\x07val", "ok\x1fval", "ok\x7fval"]) {
    assert.throws(() => buildEdgeHeaders({ contentUsage: badVal }), TypeError);
    assert.throws(() => buildEdgeHeaders({ contentSignal: badVal }), TypeError);
    assert.throws(() => buildEdgeHeaders({ speculationRules: badVal }), TypeError);
    assert.throws(() => buildEdgeHeaders({ describedby: `/llms.txt${badVal}` }), TypeError);
    assert.throws(() => assertSafeHeader("X-Test", badVal), TypeError);
  }

  for (const badName of ["Bad Name", "Bad\r\nName", "Bad\n", "Bad:Header", "Bad\x00", ""]) {
    assert.throws(() => assertSafeHeader(badName, "value"), TypeError);
  }

  for (const badHref of ["javascript:alert(1)", "//evil.example/x", "https://user:pass@example.org/x", "/a<b>", '/a"b', "not a url"]) {
    assert.throws(() => buildEdgeHeaders({ links: [{ href: badHref, rel: "alternate" }] }), TypeError);
  }

  assert.throws(() => buildEdgeHeaders({ links: "not-an-array" }), TypeError);
  assert.throws(() => buildEdgeHeaders({ links: [{ href: "/ok", rel: 'bad"rel' }] }), TypeError);
  assert.throws(() => buildEdgeHeaders({ links: [{ href: "/ok", rel: "alternate", type: 'text/html"' }] }), TypeError);
  assert.throws(() => buildEdgeHeaders({ links: [{ href: "/ok", rel: "alternate", title: "bad\\title" }] }), TypeError);
  assert.throws(() => assertSafeHeader("X-Test", "caf\u0100"), TypeError);
});

test("mergeLinkHeaders preserves commas inside quoted params and angle-bracket URLs", async () => {
  const { mergeLinkHeaders } = await loadMod("headers.mjs");
  const a = '<https://example.org/a,b>; rel="docs"; title="Docs, v2"';
  const b = '</llms.txt>; rel="describedby"';
  assert.equal(mergeLinkHeaders(a, `${a}, ${b}`), `${a}, ${b}`);
});

test("applyEdgeHeaders preserves response when unset and merges Link cleanly when set", async () => {
  const { applyEdgeHeaders } = await loadMod("headers.mjs");
  const base = new Response("<h1>Hello</h1>", {
    status: 200,
    headers: { "Content-Type": "text/html", Link: '</existing>; rel="canonical"' },
  });

  assert.equal(applyEdgeHeaders(base, undefined), base);
  assert.equal(applyEdgeHeaders(base, {}), base);

  const updated = applyEdgeHeaders(base, {
    contentUsage: "ai-train=n",
    speculationRules: '"/speculation-rules.json"',
    describedby: "/llms.txt",
    links: [{ href: "/existing", rel: "canonical" }],
  });
  assert.equal(updated.status, 200);
  assert.equal(updated.headers.get("content-type"), "text/html");
  assert.equal(updated.headers.get("content-usage"), "ai-train=n");
  assert.equal(updated.headers.get("speculation-rules"), '"/speculation-rules.json"');
  assert.equal(updated.headers.get("link"), '</existing>; rel="canonical", </llms.txt>; rel="describedby"');
  assert.equal(await updated.text(), "<h1>Hello</h1>");
});

test("negotiateMarkdown and edge adapters apply opt-in headers with zero change when unset", async () => {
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
  const mdPlain = await negotiateMarkdown(mdReq, fetchAsset);
  assert.equal(mdPlain.headers.get("speculation-rules"), null);
  assert.equal(mdPlain.headers.get("link"), '</guide/>; rel="alternate"; type="text/html"');

  const mdWithHeaders = await negotiateMarkdown(mdReq, fetchAsset, {
    headers: {
      contentSignal: "ai-train=no",
      speculationRules: '"/spec.json"',
      describedby: "/llms.txt",
      apiCatalog: "/.well-known/api-catalog",
    },
  });
  assert.equal(mdWithHeaders.headers.get("content-signal"), "ai-train=no");
  assert.equal(mdWithHeaders.headers.get("speculation-rules"), '"/spec.json"');
  assert.match(mdWithHeaders.headers.get("link"), /rel="alternate"; type="text\/html"/);
  assert.match(mdWithHeaders.headers.get("link"), /rel="describedby"/);
  assert.match(mdWithHeaders.headers.get("link"), /rel="api-catalog"/);

  await assert.rejects(
    () => negotiateMarkdown(mdReq, fetchAsset, { contentUsage: "bad\r\nX-Evil: 1" }),
    TypeError
  );

  // Worker adapter: unset vs EDGE_HEADERS on both markdown and fallback HTML.
  const mockEnvBase = {
    ASSETS: { fetch: (u) => fetchAsset(new URL(typeof u === "string" ? u : u.url).pathname) },
  };
  const htmlReq = new Request("https://example.org/guide/", { headers: { Accept: "text/html" } });
  const wPlain = await worker.default.fetch(htmlReq, mockEnvBase);
  assert.equal(wPlain.headers.get("vary"), "Accept");
  assert.equal(wPlain.headers.get("content-usage"), null);

  const wHeaders = await worker.default.fetch(htmlReq, {
    ...mockEnvBase,
    EDGE_HEADERS: { contentUsage: "ai-train=n", describedby: "/llms.txt" },
  });
  assert.equal(wHeaders.headers.get("content-usage"), "ai-train=n");
  assert.equal(wHeaders.headers.get("link"), '</llms.txt>; rel="describedby"');

  const wJsonHeaders = await worker.default.fetch(htmlReq, {
    ...mockEnvBase,
    EDGE_HEADERS: JSON.stringify({ contentSignal: "ai-train=no", describedby: "/llms.txt" }),
  });
  assert.equal(wJsonHeaders.headers.get("content-signal"), "ai-train=no");
  assert.equal(wJsonHeaders.headers.get("link"), '</llms.txt>; rel="describedby"');

  const wBadJson = await worker.default.fetch(htmlReq, { ...mockEnvBase, EDGE_HEADERS: "{invalid" });
  assert.equal(wBadJson.headers.get("content-signal"), null);

  // Deno and Vercel adapters on fallback HTML.
  const origFetch = globalThis.fetch;
  globalThis.fetch = (u) => fetchAsset(new URL(typeof u === "string" ? u : u.url).pathname);
  try {
    const dPlain = await deno.handleRequest(htmlReq, "https://example.org");
    assert.equal(dPlain.headers.get("speculation-rules"), null);

    const dSet = await deno.handleRequest(htmlReq, "https://example.org", {
      headers: { speculationRules: '"/spec.json"', markdownAlt: "/guide/index.md" },
    });
    assert.equal(dSet.headers.get("speculation-rules"), '"/spec.json"');
    assert.equal(dSet.headers.get("link"), '</guide/index.md>; rel="alternate"; type="text/markdown"');

    const vPlain = await vercel.default(htmlReq);
    assert.equal(vPlain.headers.get("content-signal"), null);

    const vSet = await vercel.default(htmlReq, {
      origin: "https://example.org",
      headers: { contentSignal: "search=yes" },
    });
    assert.equal(vSet.headers.get("content-signal"), "search=yes");
  } finally {
    globalThis.fetch = origFetch;
  }
});
