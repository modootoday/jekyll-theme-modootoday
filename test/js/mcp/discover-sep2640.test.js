// Tests for MCP 2026-07-28 stateless core, server/discover, MCP-Protocol-Version, and SEP-2640 skills RPC (adr:modootoday/20261227073003).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "../../..");

const SKILLS_INDEX = JSON.stringify({
  skills: [
    { name: "search-docs", description: "Search published docs.", url: "/.well-known/agent-skills/search-docs/SKILL.md" },
    { name: "cfg-skill", description: "JSON skill metadata.", url: "/.well-known/agent-skills/cfg-skill/skill.json" },
    { name: "pack-skill", description: "Zip skill bundle.", url: "/.well-known/agent-skills/pack-skill/bundle.zip" },
  ],
});

const ZIP_BYTES = new Uint8Array([0x50, 0x4b, 0x03, 0x04, 0x14, 0x00, 0x00, 0x00]);

function makeSiteFixture() {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "mt-mcp-v213-"));
  const site = path.join(dir, "site");
  fs.mkdirSync(path.join(site, ".well-known/agent-skills/search-docs"), { recursive: true });
  fs.mkdirSync(path.join(site, ".well-known/agent-skills/cfg-skill"), { recursive: true });
  fs.mkdirSync(path.join(site, ".well-known/agent-skills/pack-skill"), { recursive: true });
  fs.writeFileSync(path.join(site, "llms.txt"), "- [Home](/index.md): Home\n");
  fs.writeFileSync(path.join(site, ".well-known/agent-skills/index.json"), SKILLS_INDEX);
  fs.writeFileSync(path.join(site, ".well-known/agent-skills/search-docs/SKILL.md"), "# Search Docs\n\nUse `search_docs`.\n");
  fs.writeFileSync(path.join(site, ".well-known/agent-skills/cfg-skill/skill.json"), JSON.stringify({ name: "cfg-skill" }));
  fs.writeFileSync(path.join(site, ".well-known/agent-skills/pack-skill/bundle.zip"), ZIP_BYTES);
  return { dir, site };
}

function makeMockAssets(extra = {}) {
  const files = {
    "/llms.txt": "- [Home](/index.md): Home\n",
    "/search.json": JSON.stringify([{ title: "Guide", url: "/guide/", lang: "en", text: "Stateless MCP guide." }]),
    "/.well-known/agent-skills/index.json": SKILLS_INDEX,
    "/.well-known/agent-skills/search-docs/SKILL.md": "# Search Docs\n\nEdge skill body.\n",
    "/.well-known/agent-skills/cfg-skill/skill.json": JSON.stringify({ name: "cfg-skill" }),
    "/.well-known/agent-skills/pack-skill/bundle.zip": ZIP_BYTES,
    ...extra,
  };
  return {
    async fetch(req) {
      const p = new URL(req.url).pathname;
      if (!Object.hasOwn(files, p)) { return new Response("Not Found", { status: 404 }); }
      return new Response(files[p], { status: 200 });
    },
  };
}

test("discover.mjs and capabilities.mjs export 2026-07-28 defaults with 2025-03-26 fallback", async () => {
  const disc = await import(path.join(ROOT, "script/mcp/lib/discover.mjs"));
  const caps = await import(path.join(ROOT, "script/mcp/lib/capabilities.mjs"));

  assert.deepStrictEqual(disc.SUPPORTED_PROTOCOL_VERSIONS, ["2026-07-28", "2025-03-26"]);
  assert.strictEqual(disc.LATEST_PROTOCOL_VERSION, "2026-07-28");
  assert.strictEqual(caps.PROTOCOL_VERSION, "2026-07-28");
  assert.deepStrictEqual(caps.SUPPORTED_PROTOCOL_VERSIONS, ["2026-07-28", "2025-03-26"]);

  assert.strictEqual(disc.negotiateProtocol("2026-07-28"), "2026-07-28");
  assert.strictEqual(disc.negotiateProtocol("2025-03-26"), "2025-03-26");
  assert.strictEqual(disc.negotiateProtocol(" 2025-03-26 "), "2025-03-26");
  assert.strictEqual(disc.negotiateProtocol("2024-11-05"), "2026-07-28");
  assert.strictEqual(disc.negotiateProtocol(undefined), "2026-07-28");
  assert.strictEqual(disc.negotiateProtocol(null), "2026-07-28");

  const d = disc.buildDiscoverResult({ name: "demo", version: "2.0.0" }, { protocolVersion: "2025-03-26" });
  assert.strictEqual(d.protocolVersion, "2025-03-26");
  assert.deepStrictEqual(d.supportedProtocolVersions, ["2026-07-28", "2025-03-26"]);
  assert.deepStrictEqual(d.serverInfo, { name: "demo", version: "2.0.0" });
  assert.strictEqual(d.capabilities.stateless, true);
  assert.ok(d.capabilities.tools && d.capabilities.resources && d.capabilities.prompts && d.capabilities.skills);

  assert.deepStrictEqual(disc.handleSkillsList([{ name: "a" }]), { result: { skills: [{ name: "a" }] } });
  assert.deepStrictEqual(disc.handleSkillsList(null), { result: { skills: [] } });
  let reads = 0;
  const bad = disc.handleSkillsGet({ name: "../etc" }, [], () => { reads++; return null; });
  assert.strictEqual(bad.code, -32602);
  assert.strictEqual(reads, 0);
});

test("docs-mcp supports server/discover, version negotiation, skills/list, and skills/get (text, json, zip blob)", async () => {
  const { createServer } = await import(path.join(ROOT, "script/mcp/docs-mcp.mjs"));
  const { dir, site } = makeSiteFixture();
  try {
    const handle = createServer(site);

    const disc = handle({ jsonrpc: "2.0", id: 1, method: "server/discover" });
    assert.strictEqual(disc.result.protocolVersion, "2026-07-28");
    assert.deepStrictEqual(disc.result.supportedProtocolVersions, ["2026-07-28", "2025-03-26"]);
    assert.strictEqual(disc.result.serverInfo.name, "modootoday-docs-mcp");
    assert.strictEqual(disc.result.capabilities.stateless, true);
    assert.ok(disc.result.capabilities.skills);

    const initOld = handle({ jsonrpc: "2.0", id: 2, method: "initialize", params: { protocolVersion: "2025-03-26" } });
    assert.strictEqual(initOld.result.protocolVersion, "2025-03-26");

    const initUnknown = handle({ jsonrpc: "2.0", id: 3, method: "initialize", params: { protocolVersion: "1999-01-01" } });
    assert.strictEqual(initUnknown.result.protocolVersion, "2026-07-28");

    const list = handle({ jsonrpc: "2.0", id: 4, method: "skills/list" });
    assert.deepStrictEqual(list.result.skills.map((s) => s.name), ["search-docs", "cfg-skill", "pack-skill"]);

    const getMd = handle({ jsonrpc: "2.0", id: 5, method: "skills/get", params: { name: "search-docs" } });
    assert.strictEqual(getMd.result.name, "search-docs");
    assert.strictEqual(getMd.result.description, "Search published docs.");
    assert.strictEqual(getMd.result.uri, "skill://search-docs");
    assert.match(getMd.result.mimeType, /^text\/markdown/);
    assert.match(getMd.result.text, /Use `search_docs`/);
    assert.strictEqual(getMd.result.blob, undefined);

    const getJson = handle({ jsonrpc: "2.0", id: 6, method: "skills/get", params: { name: "cfg-skill" } });
    assert.match(getJson.result.mimeType, /^application\/json/);
    assert.strictEqual(JSON.parse(getJson.result.text).name, "cfg-skill");

    const getZip = handle({ jsonrpc: "2.0", id: 7, method: "skills/get", params: { name: "pack-skill" } });
    assert.strictEqual(getZip.result.mimeType, "application/zip");
    assert.strictEqual(getZip.result.text, undefined);
    assert.deepStrictEqual(new Uint8Array(Buffer.from(getZip.result.blob, "base64")), ZIP_BYTES);

    // Invalid and traversal skill names fail closed with -32602.
    for (const badName of ["../secret", "a/b", "..", ".", "", "a\\b", "x".repeat(129), 42, null, undefined]) {
      const res = handle({ jsonrpc: "2.0", id: 8, method: "skills/get", params: { name: badName } });
      assert.strictEqual(res.error.code, -32602, `expected -32602 for ${JSON.stringify(badName)}`);
    }

    const missing = handle({ jsonrpc: "2.0", id: 9, method: "skills/get", params: { name: "does-not-exist" } });
    assert.strictEqual(missing.error.code, -32002);

    // skill:// resource read remains intact.
    const rRead = handle({ jsonrpc: "2.0", id: 10, method: "resources/read", params: { uri: "skill://search-docs" } });
    assert.match(rRead.result.contents[0].text, /Use `search_docs`/);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test("worker/deno/vercel HTTP adapters negotiate MCP-Protocol-Version and serve stateless requests", async () => {
  const { default: worker } = await import(path.join(ROOT, "script/mcp/worker-mcp.mjs"));
  const deno = await import(path.join(ROOT, "script/mcp/deno-mcp.mjs"));
  const vercel = await import(path.join(ROOT, "script/mcp/vercel-mcp.mjs"));
  const assets = makeMockAssets();
  const origFetch = globalThis.fetch;
  globalThis.fetch = (input) => assets.fetch(typeof input === "string" ? new Request(input) : input);
  try {
    const adapters = [
      ["modootoday-edge-mcp", (req) => worker.fetch(req, { SITE_ORIGIN: "https://docs.example", ALLOWED_ORIGINS: "https://app.example", ASSETS: assets })],
      ["modootoday-deno-mcp", (req) => deno.fetch(req, { SITE_ORIGIN: "https://docs.example", ALLOWED_ORIGINS: "https://app.example" })],
      ["modootoday-vercel-mcp", (req) => vercel.default(req, { SITE_ORIGIN: "https://docs.example", ALLOWED_ORIGINS: "https://app.example" })],
    ];
    for (const [expectedName, invoke] of adapters) {
      const post = (body, headers = {}) => invoke(new Request("https://docs.example/mcp", {
        method: "POST",
        headers: { "content-type": "application/json", origin: "https://app.example", ...headers },
        body: JSON.stringify(body),
      }));

      // Stateless server/discover without prior initialize.
      const discRes = await post({ jsonrpc: "2.0", id: 1, method: "server/discover" });
      assert.strictEqual(discRes.status, 200);
      assert.strictEqual(discRes.headers.get("mcp-protocol-version"), "2026-07-28");
      assert.match(discRes.headers.get("access-control-allow-headers"), /MCP-Protocol-Version/);
      assert.match(discRes.headers.get("access-control-expose-headers"), /MCP-Protocol-Version/);
      const disc = await discRes.json();
      assert.strictEqual(disc.result.serverInfo.name, expectedName);
      assert.strictEqual(disc.result.capabilities.stateless, true);

      // Header-based negotiation to 2025-03-26 echoes header and matches body.
      const oldRes = await post({ jsonrpc: "2.0", id: 2, method: "server/discover" }, { "MCP-Protocol-Version": "2025-03-26" });
      assert.strictEqual(oldRes.headers.get("mcp-protocol-version"), "2025-03-26");
      assert.strictEqual((await oldRes.json()).result.protocolVersion, "2025-03-26");

      // Unsupported header falls back to latest 2026-07-28.
      const fbRes = await post({ jsonrpc: "2.0", id: 3, method: "tools/list" }, { "MCP-Protocol-Version": "2020-01-01" });
      assert.strictEqual(fbRes.headers.get("mcp-protocol-version"), "2026-07-28");
      assert.strictEqual((await fbRes.json()).result.tools.length, 6);

      // Stateless skills/get without prior initialize.
      const skRes = await post({ jsonrpc: "2.0", id: 4, method: "skills/get", params: { name: "search-docs" } });
      assert.strictEqual(skRes.headers.get("mcp-protocol-version"), "2026-07-28");
      const sk = await skRes.json();
      assert.match(sk.result.text, /Edge skill body/);

      // Invalid traversal name fails closed with -32602.
      const badRes = await post({ jsonrpc: "2.0", id: 5, method: "skills/get", params: { name: "../secret" } });
      assert.strictEqual((await badRes.json()).error.code, -32602);
    }

    // Stateless skills/get without valid origin fails closed with 502 (upstream required).
    const noOrigin = await worker.fetch(new Request("https://docs.example/mcp", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ jsonrpc: "2.0", id: 6, method: "skills/get", params: { name: "search-docs" } }),
    }), { SITE_ORIGIN: "not-a-url" });
    assert.strictEqual(noOrigin.status, 502);
    assert.strictEqual(noOrigin.headers.get("mcp-protocol-version"), "2026-07-28");
  } finally {
    globalThis.fetch = origFetch;
  }
});
