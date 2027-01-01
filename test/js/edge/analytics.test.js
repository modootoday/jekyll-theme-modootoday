// Tests for cookieless Edge AI/MCP/search-zero analytics worker and <edge-analytics-report> viewer.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { pathToFileURL } = require("node:url");

const ROOT = path.resolve(__dirname, "../../..");
const loadUrl = (rel) => import(pathToFileURL(path.join(ROOT, rel)).href);
const loadAnalytics = () => loadUrl("script/edge/analytics.mjs");
const loadWorker = () => loadUrl("script/edge/worker-analytics.mjs");
const loadModel = () => loadUrl("docs/assets/js/tools/edge-report-model.js");
const loadWidget = () => loadUrl("docs/assets/js/tools/edge-report.js");

function makeMemoryKv() {
  const store = new Map();
  return {
    store,
    async get(key, type) { return store.has(key) ? (type === "json" ? JSON.parse(store.get(key)) : store.get(key)) : null; },
    async put(key, value) { store.set(key, String(value)); },
  };
}

function makeDomShim() {
  const matchSel = (n, sel) => sel.startsWith(".") ? String(n.attrs.class || "").split(/\s+/).includes(sel.slice(1)) : sel.startsWith("#") ? n.attrs.id === sel.slice(1) : n.tagName === sel.toUpperCase();
  const initNode = (node, tag, ownerDocument) => {
    const styleProps = new Map(), listeners = new Map();
    return Object.assign(node, {
      tagName: tag.toUpperCase(), ownerDocument, attrs: {}, children: [], textContent: "", value: "", files: [],
      style: { setProperty(k, v) { styleProps.set(k, v); }, getPropertyValue(k) { return styleProps.get(k) || ""; } },
      setAttribute(k, v) { node.attrs[k] = String(v); },
      getAttribute(k) { return Object.prototype.hasOwnProperty.call(node.attrs, k) ? node.attrs[k] : null; },
      append(...nodes) { node.children.push(...nodes); },
      replaceChildren(...nodes) { node.children = [...nodes]; },
      addEventListener(t, fn) { if (!listeners.has(t)) { listeners.set(t, []); } listeners.get(t).push(fn); },
      dispatchEvent(t) { for (const fn of listeners.get(t) || []) { fn({ target: node }); } },
      querySelectorAll(sel) {
        const out = [];
        const walk = (x) => { for (const c of x.children || []) { if (matchSel(c, sel)) { out.push(c); } walk(c); } };
        walk(node); return out;
      },
      querySelector(sel) { return node.querySelectorAll(sel)[0] || null; },
      allText() { return [node.textContent || "", ...node.children.map((c) => c.allText())].join(" "); },
    });
  };
  const copied = [];
  const doc = {
    defaultView: { navigator: { clipboard: { writeText: (t) => { copied.push(t); return Promise.resolve(); } } } },
    createElement: (tag) => initNode({}, tag, doc),
  };
  class BaseElement { constructor() { initNode(this, "div", doc); } }
  return { doc, copied, BaseElement };
}

test("classifyAgent and classifySurface categorize AI/MCP traffic accurately", async () => {
  const { classifyAgent, classifySurface } = await loadAnalytics();
  assert.equal(classifyAgent("MCP-Client/1.0"), "mcp-client");
  assert.equal(classifyAgent("Mozilla/5.0 Claude-Desktop/1.2"), "mcp-client");
  assert.equal(classifyAgent("ChatGPT-User/1.0"), "ai-assistant");
  assert.equal(classifyAgent("GPTBot/1.2 (+https://example.org/gptbot)"), "ai-crawler");
  assert.equal(classifyAgent("ClaudeBot/1.0"), "ai-crawler");
  assert.equal(classifyAgent("Googlebot/2.1"), "search-bot");
  assert.equal(classifyAgent("curl/8.7.1"), "cli-agent");
  assert.equal(classifyAgent("Mozilla/5.0 (X11; Linux x86_64) Chrome/130.0 Safari/537.36"), "browser");
  assert.equal(classifyAgent(""), "other");

  assert.equal(classifySurface("/mcp/tools"), "mcp");
  assert.equal(classifySurface("/.well-known/mcp.json"), "mcp");
  assert.equal(classifySurface("/llms.txt"), "llms");
  assert.equal(classifySurface("/docs/llms.txt"), "llms");
  assert.equal(classifySurface("/guide/index.md"), "md-twin");
  assert.equal(classifySurface("/guide/", "text/markdown;q=0.9, text/html;q=0.4"), "md-twin");
  assert.equal(classifySurface("/guide/", "text/html"), "other");
  assert.equal(classifySurface("/.well-known/skills/search/SKILL.md"), "skill");
  assert.equal(classifySurface("/_analytics/search-zero"), "search-zero");
  assert.equal(classifySurface("/.well-known/api-catalog"), "api-catalog");
  assert.equal(classifySurface("/.well-known/agent-card.json"), "agent-card");
  assert.equal(classifySurface("/about/"), "other");
});

test("sanitizeZeroQuery scrubs PII, tokens, URL creds, control chars, and caps at 80 chars", async () => {
  const { sanitizeZeroQuery, MAX_ZERO_QUERY_LEN } = await loadAnalytics();
  assert.equal(MAX_ZERO_QUERY_LEN, 80);
  const dirty = "  find\x00\tdocs\n user@example.com Bearer supersecret sk-12345678 ghp_abcd1234 AKIA1234567890 https://u:p@example.com/a?t=1  theme   tokens  ";
  assert.equal(sanitizeZeroQuery(dirty), "find docs theme tokens");
  assert.equal(sanitizeZeroQuery("query eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0In0.sigval here"), "query here");
  assert.equal(sanitizeZeroQuery("a".repeat(120)).length, 80);
  assert.equal(sanitizeZeroQuery(null), "");
});

test("recordEvent, mergeSnapshots, normalizeReport, and summarizeReport stay cookieless and bounded", async () => {
  const { SCHEMA_VERSION, createEmptySnapshot, recordEvent, mergeSnapshots, normalizeReport, summarizeReport } = await loadAnalytics();
  let s1 = recordEvent(createEmptySnapshot("2026-12"), {
    userAgent: "GPTBot/1.0", pathname: "/guide/", accept: "text/markdown", status: 200,
    ip: "198.51.100.7", cookie: "sid=secret", authorization: "Bearer hidden",
  });
  s1 = recordEvent(s1, { surface: "search-zero", query: "  alice@example.com  dark   mode " });
  const json = JSON.stringify(s1);
  assert.ok(!json.includes("198.51.100.7") && !json.includes("sid=secret") && !json.includes("GPTBot") && !json.includes("alice@example.com"));
  assert.equal(s1.schema, SCHEMA_VERSION);
  assert.equal(s1.totals.requests, 1);
  assert.equal(s1.totals.markdown, 1);
  assert.equal(s1.totals.searchZero, 1);
  assert.equal(s1.searchZero["dark mode"], 1);

  const merged = mergeSnapshots(s1, recordEvent(createEmptySnapshot("2027-01"), { userAgent: "MCP-Client/1.0", pathname: "/mcp", status: 200 }));
  assert.equal(merged.period, "2027-01");
  assert.equal(merged.totals.requests, 2);
  assert.equal(merged.totals.mcp, 1);

  const evil = normalizeReport(JSON.parse('{"schema":"modootoday.edge-analytics.v1","totals":{"requests":-5},"agents":{"__proto__":9,"evil":3,"browser":2},"searchZero":{"sk-secret12345":1,"ok":4}}'));
  assert.equal(evil.totals.requests, 0);
  assert.equal(evil.agents.evil, undefined);
  assert.equal(evil.agents.browser, 2);
  assert.equal(Object.keys(evil.searchZero).length, 1);

  const sum = summarizeReport(merged);
  assert.equal(sum.aiShare, 100);
  assert.equal(sum.topZeroQueries[0].key, "dark mode");
});

test("constantTimeEqual and verifyBearerToken reject missing, short, and mismatched tokens", async () => {
  const { constantTimeEqual, verifyBearerToken } = await loadAnalytics();
  assert.equal(constantTimeEqual("abc123", "abc123"), true);
  assert.equal(constantTimeEqual("abc123", "abc124"), false);
  assert.equal(constantTimeEqual("abc", "abcdef"), false);
  assert.equal(verifyBearerToken("Bearer secret-tok", "secret-tok"), true);
  assert.equal(verifyBearerToken("Bearer wrong", "secret-tok"), false);
  assert.equal(verifyBearerToken("Basic secret-tok", "secret-tok"), false);
  assert.equal(verifyBearerToken("Bearer secret-tok", ""), false);
  assert.equal(verifyBearerToken(null, "secret-tok"), false);
});

test("worker-analytics enforces POST 1024B cap, strict CORS, no-store, no cookies, and REPORT_TOKEN", async () => {
  const { wrapFetch } = await loadWorker();
  const kv = makeMemoryKv();
  const env = { ANALYTICS_KV: kv, ALLOWED_ORIGIN: "https://docs.example.org", REPORT_TOKEN: "tok-s3cr3t-999" };
  const waited = [], ctx = { waitUntil: (p) => waited.push(p) };
  const handler = wrapFetch(async () => new Response("# Hi", { status: 200, headers: { "Content-Type": "text/markdown" } }));
  const szUrl = "https://edge.example.org/_analytics/search-zero";
  const repUrl = "https://edge.example.org/_analytics/report.json";

  const denied = await handler(new Request(szUrl, { method: "POST", headers: { Origin: "https://evil.example", "Content-Type": "application/json" }, body: '{"query":"hi"}' }), env, ctx);
  assert.equal(denied.status, 403);
  assert.equal(denied.headers.get("access-control-allow-origin"), null);
  assert.equal(denied.headers.get("set-cookie"), null);

  const okPost = await handler(new Request(szUrl, { method: "POST", headers: { Origin: "https://docs.example.org", "Content-Type": "application/json" }, body: '{"query":"Bearer xyz  rss   feed "}' }), env, ctx);
  assert.equal(okPost.status, 202);
  assert.equal(okPost.headers.get("access-control-allow-origin"), "https://docs.example.org");
  assert.equal(okPost.headers.get("cache-control"), "no-store");
  assert.equal(okPost.headers.get("set-cookie"), null);

  assert.equal((await handler(new Request(szUrl, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ query: "x".repeat(1100) }) }), env, ctx)).status, 413);
  const streamBig = new ReadableStream({ start(c) { c.enqueue(new TextEncoder().encode('{"query":"' + "y".repeat(1030) + '"}')); c.close(); } });
  assert.equal((await handler(new Request(szUrl, { method: "POST", headers: { "Content-Type": "application/json" }, body: streamBig, duplex: "half" }), env, ctx)).status, 413);

  assert.equal((await handler(new Request(repUrl), env, ctx)).status, 401);
  assert.equal((await handler(new Request(repUrl, { headers: { Authorization: "Bearer nope" } }), env, ctx)).status, 403);
  assert.equal((await handler(new Request(repUrl, { headers: { Authorization: "Bearer tok-s3cr3t-999" } }), { ANALYTICS_KV: kv }, ctx)).status, 403);

  const up = await handler(new Request("https://edge.example.org/guide/", { headers: { Accept: "text/markdown", "User-Agent": "GPTBot/1.0" } }), env, ctx);
  assert.equal(up.status, 200);
  assert.equal(await up.text(), "# Hi");
  await Promise.all(waited);

  const repRes = await handler(new Request(repUrl, { headers: { Authorization: "Bearer tok-s3cr3t-999" } }), env, ctx);
  assert.equal(repRes.status, 200);
  assert.equal(repRes.headers.get("cache-control"), "no-store");
  assert.equal(repRes.headers.get("set-cookie"), null);
  const repText = await repRes.text();
  assert.ok(!repText.includes("tok-s3cr3t-999"));
  const rep = JSON.parse(repText);
  assert.equal(rep.searchZero["rss feed"], 1);
  assert.equal(rep.totals.markdown, 1);
});

test("edge-report-model validates snapshots and neutralizes CSV formula injection", async () => {
  const { SAMPLE_REPORT, validateReport, summarizeReport, escapeCsvCell, formatCsv, formatMarkdown } = await loadModel();
  assert.equal(validateReport(SAMPLE_REPORT).ok, true);
  assert.equal(validateReport('{"schema":"wrong"}').ok, false);
  assert.equal(validateReport("not json").ok, false);
  for (const d of ["=SUM(A1)", "+cmd", "-1+1", "@evil", "\t=1", "\r=1"]) {
    assert.ok(escapeCsvCell(d).startsWith(`"'`), `expected neutralized CSV cell for ${JSON.stringify(d)}`);
  }
  const custom = { schema: "modootoday.edge-analytics.v1", period: "2026-12", totals: { requests: 10, markdown: 4, mcp: 2, searchZero: 2 }, agents: { "ai-crawler": 5, browser: 5 }, surfaces: { "md-twin": 4 }, statuses: { "2xx": 10 }, searchZero: { "=cmd|' /C calc'!A0": 2 } };
  assert.ok(formatCsv(custom).includes(`"'=cmd|`));
  assert.ok(formatMarkdown(custom).includes("\\|") && formatMarkdown(custom).includes("AI / MCP share: 50%"));
  assert.equal(summarizeReport(custom).aiShare, 50);
});

test("<edge-analytics-report> updates via CSSOM --bar-pct with zero inline style attributes", async () => {
  const { copied, BaseElement } = makeDomShim();
  const prevEl = globalThis.HTMLElement, prevCE = globalThis.customElements;
  globalThis.HTMLElement = BaseElement;
  globalThis.customElements = { get: () => undefined, define: () => {} };
  try {
    const { EdgeAnalyticsReport } = await loadWidget();
    const el = new EdgeAnalyticsReport();
    el.setAttribute("data-props", JSON.stringify({ lang: "ko" }));
    el.connectedCallback();
    assert.ok(el.allText().includes("요청 수"));
    const fills = el.querySelectorAll(".er-bar-fill");
    assert.ok(fills.length > 0 && fills.every((f) => /^\d+(?:\.\d+)?%$/.test(f.style.getPropertyValue("--bar-pct"))));

    const input = el.querySelector("#er-json");
    input.value = "{bad json";
    el.querySelector(".er-load").dispatchEvent("click");
    assert.equal(el.querySelector(".er-status").getAttribute("data-error"), "true");

    input.value = JSON.stringify({ schema: "modootoday.edge-analytics.v1", period: "2027-02", totals: { requests: 100, markdown: 25, mcp: 10, searchZero: 1 }, agents: { "mcp-client": 10, browser: 90 }, surfaces: { mcp: 10 }, statuses: { "2xx": 100 }, searchZero: { hello: 1 } });
    el.querySelector(".er-load").dispatchEvent("click");
    assert.ok(el.allText().includes("2027-02") && el.allText().includes("10%"));

    el.querySelector(".er-sample").dispatchEvent("click");
    assert.ok(el.allText().includes("1240"));
    el.querySelector(".er-copy-md").dispatchEvent("click");
    el.querySelector(".er-copy-csv").dispatchEvent("click");
    await Promise.resolve();
    assert.ok(copied[0].includes("# Edge Analytics Report") && copied[1].startsWith("section,key,count,pct"));

    const walkAttrs = (n) => { assert.equal(n.attrs.style, undefined); for (const c of n.children || []) { walkAttrs(c); } };
    walkAttrs(el);
  } finally {
    globalThis.HTMLElement = prevEl;
    globalThis.customElements = prevCE;
  }
});

test("ReDoS immunity, no-cors origin guard, and bearer length cap hold", async () => {
  const { sanitizeZeroQuery, classifyAgent, verifyBearerToken } = await loadAnalytics();
  const { wrapFetch } = await loadWorker();
  const t0 = Date.now();
  sanitizeZeroQuery("a".repeat(40000));
  sanitizeZeroQuery("a@" + "a.".repeat(20000));
  sanitizeZeroQuery("a+".repeat(20000));
  classifyAgent("Mozilla/5.0 ".repeat(5000));
  assert.ok(Date.now() - t0 < 500, "regex classification/scrubbing must stay linear");
  const w = wrapFetch(() => new Response("ok"));
  const cross = await w(new Request("https://docs.example/_analytics/search-zero", { method: "POST", headers: { Origin: "https://evil.example", "Content-Type": "application/json" }, body: '{"query":"spam"}' }), {});
  assert.equal(cross.status, 403);
  assert.equal(verifyBearerToken("Bearer " + "x".repeat(2000), "secret"), false);
});

test("static security scan forbids unsafe DOM sinks, storage, eval, inline style, and internal ADR IDs in docs", () => {
  for (const rel of ["script/edge/analytics.mjs", "script/edge/worker-analytics.mjs", "docs/assets/js/tools/edge-report-model.js", "docs/assets/js/tools/edge-report.js", "docs/assets/css/tools/edge-report.css"]) {
    const src = fs.readFileSync(path.join(ROOT, rel), "utf8");
    assert.ok(!/\b(innerHTML|outerHTML|insertAdjacentHTML|document\.write|localStorage|sessionStorage|eval\s*\(|new\s+Function|cssText|Set-Cookie|Access-Control-Allow-Credentials)\b/.test(src), rel);
    assert.ok(!/style\s*=/.test(src) && !/\/home\//.test(src), rel);
  }
  for (const rel of ["docs/recipes/system/edge-ai-analytics.md", "docs/recipes/system/edge-ai-analytics.ko.md", "docs/recipes/system/edge-ai-analytics.ja.md", "docs/guides/tools/edge-analytics.md", "docs/guides/tools/edge-analytics.ko.md", "docs/guides/tools/edge-analytics.ja.md"]) {
    const src = fs.readFileSync(path.join(ROOT, rel), "utf8");
    assert.ok(!/adr:modootoday\//.test(src) && !/\/home\//.test(src), rel);
  }
});
