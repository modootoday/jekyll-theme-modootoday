// Tests for opt-in build-time media and OpenGraph SVG generators (adr:modootoday/20261223091505).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { execFileSync, spawnSync } = require("node:child_process");

const ROOT = path.resolve(__dirname, "../../..");
const OG = path.join(ROOT, "script/media/og-cards.mjs");
const IMG = path.join(ROOT, "script/media/images.mjs");

test("og-cards.mjs generates deterministic 1200x630 XML-escaped SVGs and checks drift", () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "mt-og-"));
  try {
    const manifest = path.join(dir, "cards.json");
    const out = path.join(dir, "out");
    fs.writeFileSync(manifest, JSON.stringify([
      { slug: "guides/install", title: "Install & <Configure> \"Theme\"", subtitle: "Zero plugins", site: "Example Site" },
    ]));
    execFileSync(process.execPath, [OG, "--src", manifest, "--out", out]);
    const svgPath = path.join(out, "guides/install.svg");
    const svg = fs.readFileSync(svgPath, "utf8");
    assert.match(svg, /width="1200" height="630"/);
    assert.match(svg, /Install &amp; &lt;Configure&gt; &quot;Theme&quot;/);
    assert.doesNotMatch(svg, /<Configure>/);
    execFileSync(process.execPath, [OG, "--src", manifest, "--out", out, "--check"]);

    fs.writeFileSync(svgPath, "stale\n");
    const drift = spawnSync(process.execPath, [OG, "--src", manifest, "--out", out, "--check"], { encoding: "utf8" });
    assert.strictEqual(drift.status, 1);
    assert.match(drift.stderr, /drift detected/);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test("images.mjs builds deterministic manifest and handles --help / --check / missing encoder cleanly", () => {
  const help = execFileSync(process.execPath, [IMG, "--help"], { encoding: "utf8" });
  assert.match(help, /usage: node script\/media\/images\.mjs/);

  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "mt-img-"));
  try {
    const src = path.join(dir, "src");
    const out = path.join(dir, "out");
    fs.mkdirSync(src);
    fs.writeFileSync(path.join(src, "hero.png"), "placeholder");
    const chk = spawnSync(process.execPath, [IMG, "--src", src, "--out", out, "--widths", "480,960", "--formats", "webp", "--check"], { encoding: "utf8" });
    assert.strictEqual(chk.status, 1);
    assert.match(chk.stderr, /hero-480w\.webp/);
    assert.match(chk.stderr, /hero-960w\.webp/);

    const badFmt = spawnSync(process.execPath, [IMG, "--src", src, "--out", out, "--formats", "bmp"], { encoding: "utf8" });
    assert.strictEqual(badFmt.status, 1);
    assert.match(badFmt.stderr, /unsupported format/);

    const noAvif = spawnSync(process.execPath, [IMG, "--src", src, "--out", out, "--formats", "avif"], { encoding: "utf8" });
    assert.strictEqual(noAvif.status, 1);
    assert.match(noAvif.stderr, /AVIF resizing requires optional `sharp`/);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});
