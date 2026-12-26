// Tests for zero-dep edge Markdown negotiation (adr:modootoday/20261225233501).
const test = require("node:test");
const assert = require("node:assert/strict");
const path = require("node:path");
const { pathToFileURL } = require("node:url");

const edgeDir = path.resolve(__dirname, "../../../script/edge");
const loadMod = (name) => import(pathToFileURL(path.join(edgeDir, name)).href);

test("prefersMarkdown honors q-values and requires explicit text/markdown", async () => {
  const { prefersMarkdown } = await loadMod("markdown-negotiate.mjs");
  assert.equal(prefersMarkdown("text/markdown"), true);
  assert.equal(prefersMarkdown("text/markdown;q=0.9, text/html;q=0.5"), true);
  assert.equal(prefersMarkdown("text/markdown;q=0.8, text/html;q=0.8"), false);
  assert.equal(prefersMarkdown("text/markdown;q=0.4, text/html;q=0.9"), false);
  assert.equal(prefersMarkdown("text/markdown;q=0, */*;q=1"), false);
  assert.equal(prefersMarkdown("text/html,application/xhtml+xml,*/*;q=0.8"), false);
  assert.equal(prefersMarkdown(""), false);
});

test("estimateMarkdownTokens matches Ruby UTF-8 estimator", async () => {
  const { estimateMarkdownTokens } = await loadMod("markdown-negotiate.mjs");
  assert.equal(estimateMarkdownTokens(""), 0);
  assert.equal(estimateMarkdownTokens("abcd"), 1);
  assert.equal(estimateMarkdownTokens("abcde"), 2);
  assert.equal(estimateMarkdownTokens("가나다"), 2);
  assert.equal(estimateMarkdownTokens("abcd가나다"), 3);
});

test("mapMarkdownCandidates maps paths safely and rejects traversal", async () => {
  const { mapMarkdownCandidates, isUnsafePath } = await loadMod("markdown-negotiate.mjs");
  assert.deepEqual(mapMarkdownCandidates("/"), ["/index.md"]);
  assert.deepEqual(mapMarkdownCandidates("/guide/"), ["/guide/index.md"]);
  assert.deepEqual(mapMarkdownCandidates("/guide"), ["/guide/index.md", "/guide.md"]);
  assert.deepEqual(mapMarkdownCandidates("/guide.html"), ["/guide.md", "/guide/index.md"]);
  assert.deepEqual(mapMarkdownCandidates("/guide.md"), []);
  assert.deepEqual(mapMarkdownCandidates("/assets/app.js"), []);
  assert.equal(isUnsafePath("/../secret"), true);
  assert.equal(isUnsafePath("/%2e%2e/secret"), true);
  assert.equal(isUnsafePath("/a\\b"), true);
  assert.equal(isUnsafePath("/a//b"), true);
  assert.equal(mapMarkdownCandidates("/../secret"), null);
});

test("negotiateMarkdown serves markdown with RFC headers, handles HEAD, and rejects bad methods/traversal", async () => {
  const { negotiateMarkdown } = await loadMod("markdown-negotiate.mjs");
  const assets = new Map([["/guide/index.md", "# Guide\n\nHello world!"]]);
  const fetchAsset = async (p) => (assets.has(p) ? new Response(assets.get(p), { status: 200 }) : new Response("no", { status: 404 }));

  const req = new Request("https://example.org/guide/", { headers: { Accept: "text/markdown" } });
  const res = await negotiateMarkdown(req, fetchAsset, { contentUsage: "ai-train=n" });
  assert.equal(res.status, 200);
  assert.equal(res.headers.get("content-type"), "text/markdown; charset=utf-8");
  assert.equal(res.headers.get("vary"), "Accept");
  assert.equal(res.headers.get("x-markdown-tokens"), "6");
  assert.equal(res.headers.get("content-usage"), "ai-train=n");
  assert.equal(res.headers.get("link"), '</guide/>; rel="alternate"; type="text/html"');
  assert.equal(await res.text(), "# Guide\n\nHello world!");

  const headReq = new Request("https://example.org/guide/", { method: "HEAD", headers: { Accept: "text/markdown" } });
  const headRes = await negotiateMarkdown(headReq, fetchAsset);
  assert.equal(headRes.status, 200);
  assert.equal(await headRes.text(), "");
  assert.equal(headRes.headers.get("content-type"), "text/markdown; charset=utf-8");
  assert.equal(headRes.headers.get("x-markdown-tokens"), "6");

  const postReq = new Request("https://example.org/guide/", { method: "POST", headers: { Accept: "text/markdown" } });
  assert.equal(await negotiateMarkdown(postReq, fetchAsset), null);

  const travReq = { method: "GET", url: "https://example.org/%2e%2e/etc/passwd", headers: new Headers({ Accept: "text/markdown" }) };
  const travRes = await negotiateMarkdown(travReq, fetchAsset);
  assert.equal(travRes.status, 400);

  const missReq = new Request("https://example.org/missing/", { headers: { Accept: "text/markdown" } });
  assert.equal(await negotiateMarkdown(missReq, fetchAsset), null);
});

test("edge adapters import cleanly", async () => {
  const worker = await loadMod("worker-markdown.mjs");
  const vercel = await loadMod("vercel-markdown.mjs");
  const deno = await loadMod("deno-markdown.mjs");
  assert.equal(typeof worker.default.fetch, "function");
  assert.equal(typeof vercel.default, "function");
  assert.equal(typeof deno.handleRequest, "function");
});
