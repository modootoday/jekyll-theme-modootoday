// Unit tests for script/assets/css-manifest.mjs (adr:modootoday/20261224084504).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "../../..");

test("css-manifest matches committed _data/css_manifest.json and css-hashes.html", async () => {
  const { buildCssManifest, formatCssManifest, formatCssHashInclude } = await import(path.join(ROOT, "script/assets/css-manifest.mjs"));
  const manifest = buildCssManifest(ROOT);
  assert.strictEqual(manifest.schema, 1);
  assert.ok(manifest.stylesheets["/assets/css/modootoday.css"]);
  assert.match(manifest.stylesheets["/assets/css/modootoday.css"].hash, /^[0-9a-f]{12}$/);
  assert.strictEqual(fs.readFileSync(path.join(ROOT, "_data/css_manifest.json"), "utf8"), formatCssManifest(manifest));
  assert.strictEqual(fs.readFileSync(path.join(ROOT, "_includes/modootoday/assets/css-hashes.html"), "utf8"), formatCssHashInclude(manifest));
});

test("css-manifest hash changes when an imported Sass partial changes", async () => {
  const { buildCssManifest } = await import(path.join(ROOT, "script/assets/css-manifest.mjs"));
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "mt-cssm-"));
  try {
    fs.mkdirSync(path.join(tmp, "assets/css"), { recursive: true });
    fs.mkdirSync(path.join(tmp, "_sass/modootoday"), { recursive: true });
    fs.writeFileSync(path.join(tmp, "assets/css/modootoday.scss"), '@import "modootoday/part";\n');
    fs.writeFileSync(path.join(tmp, "_sass/modootoday/_part.scss"), "a{color:red}\n");
    const h1 = buildCssManifest(tmp).stylesheets["/assets/css/modootoday.css"].hash;
    fs.writeFileSync(path.join(tmp, "_sass/modootoday/_part.scss"), "a{color:blue}\n");
    const h2 = buildCssManifest(tmp).stylesheets["/assets/css/modootoday.css"].hash;
    assert.notStrictEqual(h1, h2);
  } finally {
    fs.rmSync(tmp, { recursive: true, force: true });
  }
});

test("css-manifest ignores @import traversal outside root", async () => {
  const { buildCssManifest } = await import(path.join(ROOT, "script/assets/css-manifest.mjs"));
  const parent = fs.mkdtempSync(path.join(os.tmpdir(), "mt-cssm-trav-"));
  try {
    const tmp = path.join(parent, "site");
    fs.mkdirSync(path.join(tmp, "assets/css"), { recursive: true });
    fs.mkdirSync(path.join(tmp, "_sass"), { recursive: true });
    fs.writeFileSync(path.join(parent, "secret.scss"), "a{color:purple}\n");
    fs.writeFileSync(path.join(tmp, "assets/css/modootoday.scss"), '@import "../../secret";\n');
    const entry = buildCssManifest(tmp).stylesheets["/assets/css/modootoday.css"];
    assert.strictEqual(entry.deps, undefined);
  } finally {
    fs.rmSync(parent, { recursive: true, force: true });
  }
});
