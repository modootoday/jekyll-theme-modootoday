// Tests for script/assets/esm-manifest.mjs and search module split (adr:modootoday/20261221165344).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "../../..");

test("esm-manifest builds cleanly with zero unresolved imports and matches _data/esm_manifest.json and esm-hashes.html", async () => {
  const { buildManifest, formatManifest, formatHashInclude } = await import(path.join(ROOT, "script/assets/esm-manifest.mjs"));
  const { manifest, errors } = buildManifest(ROOT);
  assert.deepStrictEqual(errors, []);
  assert.strictEqual(manifest.schema, 1);
  const search = manifest.modules["/assets/js/modootoday/chrome/search.js"];
  assert.ok(search && /^[0-9a-f]{12}$/.test(search.hash));
  assert.deepStrictEqual(search.deps, [
    "/assets/js/modootoday/chrome/search/hybrid.js",
    "/assets/js/modootoday/chrome/search/loader.js",
    "/assets/js/modootoday/chrome/search/pagefind.js",
    "/assets/js/modootoday/chrome/search/query.js",
    "/assets/js/modootoday/chrome/search/zero.js",
    "/assets/js/modootoday/chrome/webmcp.js",
    "/assets/js/modootoday/text/normalize.js",
  ]);
  const actual = fs.readFileSync(path.join(ROOT, "_data/esm_manifest.json"), "utf8");
  assert.strictEqual(actual, formatManifest(manifest));
  const actualInc = fs.readFileSync(path.join(ROOT, "_includes/modootoday/assets/esm-hashes.html"), "utf8");
  assert.strictEqual(actualInc, formatHashInclude(manifest));
});

test("esm-manifest catches unresolved import and missing registry reference", async () => {
  const { buildManifest } = await import(path.join(ROOT, "script/assets/esm-manifest.mjs"));
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "mt-esm-"));
  try {
    fs.mkdirSync(path.join(tmp, "assets/js/modootoday"), { recursive: true });
    fs.mkdirSync(path.join(tmp, "_includes/modootoday/assets"), { recursive: true });
    fs.writeFileSync(path.join(tmp, "assets/js/modootoday/a.js"), 'import { x } from "./missing.js";\n');
    fs.writeFileSync(path.join(tmp, "_includes/modootoday/assets/registry.html"), "ghost|module|/assets/js/modootoday/ghost.js|||512\n");
    const { errors } = buildManifest(tmp);
    assert.ok(errors.some((e) => e.includes("unresolved module import ./missing.js")));
    assert.ok(errors.some((e) => e.includes("missing ESM module /assets/js/modootoday/ghost.js")));
  } finally {
    fs.rmSync(tmp, { recursive: true, force: true });
  }
});
