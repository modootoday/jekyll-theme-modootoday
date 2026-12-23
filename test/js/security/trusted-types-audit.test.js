// Unit + optional Chromium tests for test/system/audit/a11y/trusted-types.mjs and theme-init.js (adr:modootoday/20261223091504).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "../../..");

function hasChromium() {
  try {
    const { chromium } = require("playwright");
    return fs.existsSync(chromium.executablePath());
  } catch {
    return false;
  }
}

test("theme-init.js stays free of Trusted Types sinks", () => {
  const src = fs.readFileSync(path.join(ROOT, "assets/js/modootoday/chrome/theme-init.js"), "utf8");
  for (const re of [/\.\s*innerHTML\s*=/, /\.\s*outerHTML\s*=/, /\.\s*insertAdjacentHTML\s*\(/, /document\s*\.\s*write/, /\beval\s*\(/, /\bnew\s+Function\b/]) {
    assert.doesNotMatch(src, re);
  }
});

test("trusted-types.mjs exports TT_POLICY and checkTrustedTypes", async () => {
  const mod = await import(path.join(ROOT, "test/system/audit/a11y/trusted-types.mjs"));
  assert.match(mod.TT_POLICY, /require-trusted-types-for 'script'/);
  assert.match(mod.TT_POLICY, /trusted-types modootoday-mermaid/);
  assert.strictEqual(typeof mod.checkTrustedTypes, "function");
});

test("checkTrustedTypes passes on clean static page in Chromium", { skip: !hasChromium() }, async () => {
  const { chromium } = require("playwright");
  const { checkTrustedTypes } = await import(path.join(ROOT, "test/system/audit/a11y/trusted-types.mjs"));
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "mt-tt-"));
  let browser;
  try {
    fs.writeFileSync(path.join(tmp, "index.html"), "<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\"><title>TT</title></head><body><p>ok</p></body></html>");
    const fails = [];
    browser = await chromium.launch();
    const rows = await checkTrustedTypes(browser, tmp, fails, [""], "");
    assert.strictEqual(rows.length, 1);
    assert.deepStrictEqual(fails, []);
  } finally {
    if (browser) await browser.close();
    fs.rmSync(tmp, { recursive: true, force: true });
  }
});
