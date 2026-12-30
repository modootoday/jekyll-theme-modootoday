// Security tests for MCP Streamable HTTP Origin, MCP-Protocol-Version, and MCP-Session-Id guards (adr:modootoday/20261229104504).
const test = require("node:test");
const assert = require("node:assert");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "../../..");

const makeAssets = () => ({
  async fetch() { return new Response("Not Found", { status: 404 }); },
});

const postMcp = (worker, env, body, headers = {}) => worker.fetch(new Request("https://docs.example/mcp", {
  method: "POST",
  headers: { "content-type": "application/json", ...headers },
  body: JSON.stringify(body),
}), env);

test("origin.mjs parses strict origins and rejects malformed, userinfo, non-http, control, and wildcard entries", async () => {
  const { parseStrictOrigin, parseAllowedOrigins, originOk } = await import(path.join(ROOT, "script/mcp/lib/origin.mjs"));

  assert.strictEqual(parseStrictOrigin("https://app.example"), "https://app.example");
  assert.strictEqual(parseStrictOrigin("http://localhost:3000"), "http://localhost:3000");

  for (const bad of [
    "",
    "*",
    "null",
    "https://app.example/",
    "https://app.example/path",
    "https://app.example?q=1",
    "https://app.example#frag",
    "https://user:pass@app.example",
    "https://@app.example",
    "ftp://app.example",
    "javascript:alert(1)",
    "https://app.example\r\nX-Evil: 1",
    "https://app.example\x00",
    "https://app.example\x7f",
    "https://exämple.com",
    "not-a-url",
    "https://app.example:443",
  ]) {
    assert.strictEqual(parseStrictOrigin(bad), null, `expected ${JSON.stringify(bad)} to be rejected`);
  }

  assert.deepStrictEqual(parseAllowedOrigins({}), { configured: false, origins: [] });
  assert.deepStrictEqual(parseAllowedOrigins({ ALLOWED_ORIGINS: "   " }), { configured: false, origins: [] });
  assert.deepStrictEqual(parseAllowedOrigins({ ALLOWED_ORIGINS: "*" }), { configured: true, origins: [] });
  assert.deepStrictEqual(
    parseAllowedOrigins({ ALLOWED_ORIGINS: "*, https://ok.example, https://user:pw@bad.example, ftp://bad.example" }),
    { configured: true, origins: ["https://ok.example"] },
  );

  // Wildcard ALLOWED_ORIGINS fails closed for any Origin header.
  const reqWild = new Request("https://docs.example/mcp", { method: "POST", headers: { origin: "https://any.example" } });
  assert.strictEqual(originOk(reqWild, { ALLOWED_ORIGINS: "*" }), false);

  // Same-origin match works when ALLOWED_ORIGINS is unset; cross-origin is denied.
  const reqSame = new Request("https://docs.example/mcp", { method: "POST", headers: { origin: "https://docs.example" } });
  const reqCross = new Request("https://docs.example/mcp", { method: "POST", headers: { origin: "https://evil.example" } });
  assert.strictEqual(originOk(reqSame, {}), true);
  assert.strictEqual(originOk(reqCross, {}), false);

  // Absent Origin is allowed (non-browser client); empty Origin header is rejected.
  const reqNoOrigin = new Request("https://docs.example/mcp", { method: "POST" });
  const reqEmptyOrigin = new Request("https://docs.example/mcp", { method: "POST", headers: { origin: "" } });
  assert.strictEqual(originOk(reqNoOrigin, { ALLOWED_ORIGINS: "https://ok.example" }), true);
  assert.strictEqual(originOk(reqEmptyOrigin, { ALLOWED_ORIGINS: "https://ok.example" }), false);
});

test("edge HTTP handler rejects wildcard, userinfo, non-http, and CRLF origins with 403 and sets Vary: Origin", async () => {
  const { default: worker } = await import(path.join(ROOT, "script/mcp/worker-mcp.mjs"));
  const assets = makeAssets();

  // Wildcard in ALLOWED_ORIGINS never allows arbitrary origin.
  const wildRes = await postMcp(
    worker,
    { SITE_ORIGIN: "https://docs.example", ALLOWED_ORIGINS: "*", ASSETS: assets },
    { jsonrpc: "2.0", id: 1, method: "server/discover" },
    { origin: "https://evil.example" },
  );
  assert.strictEqual(wildRes.status, 403);
  assert.strictEqual(wildRes.headers.get("access-control-allow-origin"), null);
  assert.strictEqual(wildRes.headers.get("vary"), "Origin");

  // Userinfo / non-http / trailing-slash origins rejected cleanly.
  const env = { SITE_ORIGIN: "https://docs.example", ALLOWED_ORIGINS: "https://app.example", ASSETS: assets };
  for (const badOrigin of [
    "https://user:pass@app.example",
    "ftp://app.example",
    "https://app.example/",
    "null",
    "*",
  ]) {
    const res = await postMcp(worker, env, { jsonrpc: "2.0", id: 1, method: "server/discover" }, { origin: badOrigin });
    assert.strictEqual(res.status, 403, `expected 403 for origin ${badOrigin}`);
    assert.strictEqual(res.headers.get("access-control-allow-origin"), null);
  }

  // Raw CRLF / control-char origin rejected via synthetic headers object.
  const fakeReq = {
    url: "https://docs.example/mcp",
    method: "POST",
    headers: new Map([
      ["content-type", "application/json"],
      ["origin", "https://app.example\r\nX-Injected: 1"],
    ]),
  };
  const crlfRes = await worker.fetch(fakeReq, env);
  assert.strictEqual(crlfRes.status, 403);

  // Valid origin succeeds with exact ACAO and Vary including Origin (and MCP-Protocol-Version on 2026-07-28).
  const okRes = await postMcp(worker, env, { jsonrpc: "2.0", id: 1, method: "server/discover" }, { origin: "https://app.example" });
  assert.strictEqual(okRes.status, 200);
  assert.strictEqual(okRes.headers.get("access-control-allow-origin"), "https://app.example");
  assert.strictEqual(okRes.headers.get("vary"), "Origin, MCP-Protocol-Version");
});

test("edge HTTP handler enforces strict MCP-Protocol-Version validation and echoes supported versions", async () => {
  const { default: worker } = await import(path.join(ROOT, "script/mcp/worker-mcp.mjs"));
  const env = { SITE_ORIGIN: "https://docs.example", ALLOWED_ORIGINS: "https://app.example", ASSETS: makeAssets() };

  for (const ver of ["2026-07-28", "2025-03-26"]) {
    const res = await postMcp(worker, env, { jsonrpc: "2.0", id: 1, method: "server/discover" }, {
      origin: "https://app.example",
      "MCP-Protocol-Version": ver,
    });
    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.headers.get("mcp-protocol-version"), ver);
    assert.strictEqual(res.headers.get("vary"), ver === "2026-07-28" ? "Origin, MCP-Protocol-Version" : "Origin");
    assert.strictEqual((await res.json()).result.protocolVersion, ver);
  }

  for (const badVer of ["2020-01-01", "2024-11-05", "", "9999-99-99"]) {
    const res = await postMcp(worker, env, { jsonrpc: "2.0", id: 2, method: "tools/list" }, {
      origin: "https://app.example",
      "MCP-Protocol-Version": badVer,
    });
    assert.strictEqual(res.status, 400, `expected 400 for version ${JSON.stringify(badVer)}`);
    assert.strictEqual(res.headers.get("vary"), "Origin");
    const body = await res.json();
    assert.strictEqual(body.error.code, -32600);
    assert.match(body.error.message, /MCP-Protocol-Version/);
  }
});

test("edge HTTP handler validates optional MCP-Session-Id against length, control chars, and non-ASCII", async () => {
  const { default: worker } = await import(path.join(ROOT, "script/mcp/worker-mcp.mjs"));
  const env = { SITE_ORIGIN: "https://docs.example", ALLOWED_ORIGINS: "https://app.example", ASSETS: makeAssets() };

  // Absent header is fine.
  const noneRes = await postMcp(worker, env, { jsonrpc: "2.0", id: 1, method: "server/discover" }, { origin: "https://app.example" });
  assert.strictEqual(noneRes.status, 200);

  // Valid printable ASCII up to 128 bytes is accepted.
  const validId = "s".repeat(128);
  const okRes = await postMcp(worker, env, { jsonrpc: "2.0", id: 1, method: "server/discover" }, {
    origin: "https://app.example",
    "MCP-Session-Id": validId,
  });
  assert.strictEqual(okRes.status, 200);

  // Oversized (129 bytes) and empty session IDs rejected with HTTP 400.
  for (const badId of ["s".repeat(129), "", "has space"]) {
    const res = await postMcp(worker, env, { jsonrpc: "2.0", id: 1, method: "server/discover" }, {
      origin: "https://app.example",
      "MCP-Session-Id": badId,
    });
    assert.strictEqual(res.status, 400, `expected 400 for session id len=${badId.length}`);
    const body = await res.json();
    assert.strictEqual(body.error.code, -32600);
    assert.match(body.error.message, /MCP-Session-Id/);
  }

  // Control chars and non-ASCII rejected via synthetic headers object (bypasses Fetch header normalization).
  for (const rawBad of ["abc\x00def", "abc\r\ndef", "abc\x1fdef", "abc\x7fdef", "sess-é"]) {
    const req = {
      url: "https://docs.example/mcp",
      method: "POST",
      headers: new Map([
        ["content-type", "application/json"],
        ["origin", "https://app.example"],
        ["mcp-session-id", rawBad],
      ]),
    };
    const res = await worker.fetch(req, env);
    assert.strictEqual(res.status, 400, `expected 400 for raw session id ${JSON.stringify(rawBad)}`);
    assert.strictEqual((await res.json()).error.code, -32600);
  }
});

test("mixed-case ALLOWED_ORIGINS normalized and cross-site Sec-Fetch-Site rejected without Origin", async () => {
  const { default: worker } = await import(path.join(ROOT, "script/mcp/worker-mcp.mjs"));
  const env = { SITE_ORIGIN: "https://docs.example", ALLOWED_ORIGINS: "https://Docs.Example", ASSETS: makeAssets() };
  const ok = await postMcp(worker, env, { jsonrpc: "2.0", id: 1, method: "server/discover" }, {
    origin: "https://docs.example",
  });
  assert.strictEqual(ok.status, 200);

  const cross = await postMcp(worker, env, { jsonrpc: "2.0", id: 1, method: "server/discover" }, {
    "sec-fetch-site": "cross-site",
  });
  assert.strictEqual(cross.status, 403);
});
