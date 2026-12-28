// Zero-dependency tests for WebMCP dual-binding (document.modelContext / navigator.modelContext) and waitForToolsUntil (adr:modootoday/20261227073003).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");
const zlib = require("node:zlib");

const ROOT = path.resolve(__dirname, "../../..");
const WEBMCP_PATH = path.join(ROOT, "assets/js/modootoday/chrome/webmcp.js");

test("webmcp prefers document.modelContext over navigator.modelContext", async () => {
  const { register } = await import(WEBMCP_PATH);
  let docTool = null;
  let navCalled = false;
  const doc = {
    modelContext: { registerTool: (t) => { docTool = t; } },
    defaultView: { navigator: { modelContext: { registerTool: () => { navCalled = true; } } } },
  };
  const runQ = async (q) => ({ content: [{ type: "text", text: `hit:${q}` }] });
  assert.strictEqual(register({ doc, runQ }), true);
  assert.strictEqual(register({ doc, runQ }), false);
  assert.strictEqual(navCalled, false);
  assert.strictEqual(docTool.name, "search_site");
  assert.strictEqual(docTool.annotations.readOnlyHint, true);
  assert.deepStrictEqual(await docTool.execute({ query: "mcp" }), { content: [{ type: "text", text: "hit:mcp" }] });
  assert.deepStrictEqual(await docTool.execute({ query: "   " }), { content: [{ type: "text", text: "[]" }] });
  assert.deepStrictEqual(await docTool.execute(null), { content: [{ type: "text", text: "[]" }] });
  assert.deepStrictEqual(await docTool.execute({ query: "mcp" }, { signal: { aborted: true } }), { content: [{ type: "text", text: "[]" }] });
});

test("webmcp falls back to doc.defaultView.navigator.modelContext and global navigator.modelContext", async () => {
  const { register } = await import(WEBMCP_PATH);
  const runQ = async (q) => ({ content: [{ type: "text", text: q }] });

  let viewTool = null;
  const docView = { defaultView: { navigator: { modelContext: { registerTool: (t) => { viewTool = t; } } } } };
  assert.strictEqual(register({ doc: docView, runQ }), true);
  assert.strictEqual(viewTool.name, "search_site");

  const prevNavDesc = Object.getOwnPropertyDescriptor(globalThis, "navigator");
  let globalTool = null;
  Object.defineProperty(globalThis, "navigator", {
    value: { modelContext: { registerTool: (t) => { globalTool = t; } } },
    configurable: true,
    writable: true,
  });
  try {
    assert.strictEqual(register({ doc: {}, runQ }), true);
    assert.strictEqual(globalTool.name, "search_site");
  } finally {
    if (prevNavDesc) { Object.defineProperty(globalThis, "navigator", prevNavDesc); }
    else { delete globalThis.navigator; }
  }
});

test("webmcp feature-detects waitForToolsUntil safely and handles registerTool errors", async () => {
  const { register } = await import(WEBMCP_PATH);
  const runQ = async (q) => ({ content: [{ type: "text", text: q }] });

  let waited = null;
  const mcOk = {
    registerTool: () => "ready",
    waitForToolsUntil: (p) => { waited = p; },
  };
  assert.strictEqual(register({ doc: { modelContext: mcOk }, runQ }), true);
  assert.ok(waited && typeof waited.then === "function");
  assert.strictEqual(await waited, "ready");

  // Throwing waitForToolsUntil must not break registration.
  const mcThrowWait = {
    registerTool: () => {},
    waitForToolsUntil: () => { throw new Error("unsupported"); },
  };
  assert.strictEqual(register({ doc: { modelContext: mcThrowWait }, runQ }), true);

  // Throwing registerTool returns false.
  const mcThrowReg = {
    registerTool: () => { throw new Error("denied"); },
  };
  assert.strictEqual(register({ doc: { modelContext: mcThrowReg }, runQ }), false);

  // Missing modelContext returns false cleanly.
  assert.strictEqual(register({ doc: {}, runQ }), false);
});

test("webmcp stays strict-CSP safe and within 896 B gzip budget", () => {
  const src = fs.readFileSync(WEBMCP_PATH, "utf8");
  assert.doesNotMatch(src, /innerHTML|outerHTML|insertAdjacentHTML|document\.write|eval\(|new Function/);
  assert.ok(src.split(/\r?\n/).length <= 150);
  const gz = zlib.gzipSync(Buffer.from(src, "utf8"), { level: 9 });
  assert.ok(gz.byteLength <= 896, `webmcp.js gzip ${gz.byteLength} B exceeds 896 B`);
});
