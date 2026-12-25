// Tests for Skills over MCP (skills/list, skill:// resources, containment, and UTF-8 cap) (adr:modootoday/20261225163503).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "../../..");

const SKILLS_INDEX = JSON.stringify({
  skills: [
    { name: "search-docs", description: "Search published docs.", url: "/.well-known/agent-skills/search-docs/SKILL.md" },
    { name: "bad-traversal", description: "Evil", url: "/../secret.md" },
    { name: "bad-ext", description: "External", url: "https://evil.example/SKILL.md" },
    { name: "sym-skill", description: "Symlink", url: "/.well-known/agent-skills/sym-skill/SKILL.md" },
  ],
});

function makeFixture() {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "mt-mcp-skills-"));
  const site = path.join(dir, "site");
  fs.mkdirSync(path.join(site, ".well-known/agent-skills/search-docs"), { recursive: true });
  fs.mkdirSync(path.join(site, ".well-known/agent-skills/sym-skill"), { recursive: true });
  fs.writeFileSync(path.join(site, "llms.txt"), "- [Home](/index.md): Home\n");
  fs.writeFileSync(path.join(site, ".well-known/agent-skills/index.json"), SKILLS_INDEX);
  fs.writeFileSync(path.join(site, ".well-known/agent-skills/search-docs/SKILL.md"), "# Search Docs\n\nUse `search_docs` tool.\n");
  fs.writeFileSync(path.join(dir, "secret.md"), "TOP SECRET");
  fs.symlinkSync(path.join(dir, "secret.md"), path.join(site, ".well-known/agent-skills/sym-skill/SKILL.md"));
  return { dir, site };
}

test("docs-mcp exposes skills/list and skill:// resources with traversal and symlink guards", async () => {
  const { createServer } = await import(path.join(ROOT, "script/mcp/docs-mcp.mjs"));
  const { dir, site } = makeFixture();
  try {
    const handle = createServer(site);
    const list = handle({ jsonrpc: "2.0", id: 1, method: "skills/list" }).result.skills;
    assert.deepStrictEqual(list.map((s) => s.name), ["search-docs", "sym-skill"]);
    assert.strictEqual(list[0].uri, "skill://search-docs");

    const resources = handle({ jsonrpc: "2.0", id: 2, method: "resources/list" }).result.resources;
    assert.ok(resources.some((r) => r.uri === "skill://search-docs"));
    assert.ok(!resources.some((r) => r.uri === "skill://bad-traversal"));

    const readOk = handle({ jsonrpc: "2.0", id: 3, method: "resources/read", params: { uri: "skill://search-docs" } });
    assert.match(readOk.result.contents[0].text, /Use `search_docs` tool/);
    assert.match(readOk.result.contents[0].mimeType, /^text\/markdown/);

    assert.strictEqual(handle({ jsonrpc: "2.0", id: 4, method: "resources/read", params: { uri: "skill://../secret" } }).error.code, -32602);
    assert.strictEqual(handle({ jsonrpc: "2.0", id: 5, method: "resources/read", params: { uri: "skill://missing" } }).error.code, -32002);
    assert.strictEqual(handle({ jsonrpc: "2.0", id: 6, method: "resources/read", params: { uri: "skill://sym-skill" } }).error.code, -32002);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test("worker-mcp supports skills/list and UTF-8 capped skill:// reads", async () => {
  const { default: worker } = await import(path.join(ROOT, "script/mcp/worker-mcp.mjs"));
  const bigSkill = "한글".repeat(20000);
  const files = {
    "/llms.txt": "- [Home](/index.md): Home\n",
    "/.well-known/agent-skills/index.json": JSON.stringify({
      skills: [{ name: "ko-big", description: "Big Korean skill", url: "/.well-known/agent-skills/ko-big/SKILL.md" }],
    }),
    "/.well-known/agent-skills/ko-big/SKILL.md": bigSkill,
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

  const sl = await post({ jsonrpc: "2.0", id: 1, method: "skills/list" });
  assert.strictEqual(sl.result.skills[0].uri, "skill://ko-big");

  const sr = await post({ jsonrpc: "2.0", id: 2, method: "resources/read", params: { uri: "skill://ko-big" } });
  const text = sr.result.contents[0].text;
  assert.ok(Buffer.byteLength(text, "utf8") <= 65536);
  assert.ok(!text.includes("\uFFFD"));
  assert.match(text, /\[truncated at 65536 bytes\]$/);
});
