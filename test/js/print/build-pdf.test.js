// Tests for script/pdf/outline.mjs and script/pdf/build-pdf.mjs (2-pass PDF TOC + mismatch fail guard).
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { createRequire } from "node:module";
import { extractOutline } from "../../../script/pdf/outline.mjs";
import { buildPdf, diffOutlines } from "../../../script/pdf/build-pdf.mjs";

const require = createRequire(import.meta.url);
function hasChromium() {
  try {
    const { chromium } = require("playwright");
    return fs.existsSync(chromium.executablePath());
  } catch {
    return false;
  }
}

function makeOutlinePdf() {
  const utf16 = (s) => "FEFF" + [...s].map((c) => c.charCodeAt(0).toString(16).padStart(4, "0")).join("").toUpperCase();
  const objs = [
    "1 0 obj\n<< /Type /Catalog /Pages 2 0 R /Outlines 5 0 R >>\nendobj\n",
    "2 0 obj\n<< /Type /Pages /Kids [3 0 R 4 0 R] /Count 2 >>\nendobj\n",
    "3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] >>\nendobj\n",
    "4 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] >>\nendobj\n",
    "5 0 obj\n<< /Type /Outlines /First 6 0 R /Last 6 0 R /Count 2 >>\nendobj\n",
    "6 0 obj\n<< /Title (Chapter 1) /Parent 5 0 R /Dest [3 0 R /Fit] /First 7 0 R /Last 7 0 R >>\nendobj\n",
    `7 0 obj\n<< /Title <${utf16("안내 요약")}> /Parent 6 0 R /A << /S /GoTo /D [4 0 R /XYZ 0 0 0] >> >>\nendobj\n`,
  ];
  return Buffer.from("%PDF-1.4\n" + objs.join("") + "%%EOF\n", "latin1");
}

test("extractOutline decodes nested literal and UTF-16BE bookmarks with 1-based pages", () => {
  const entries = extractOutline(makeOutlinePdf());
  assert.deepStrictEqual(entries, [
    { level: 1, title: "Chapter 1", page: 1 },
    { level: 2, title: "안내 요약", page: 2 },
  ]);
});

test("diffOutlines reports page, level, title, and length mismatches", () => {
  const a = [{ level: 1, title: "Intro", page: 1 }, { level: 2, title: "Plan", page: 2 }];
  const b = [{ level: 1, title: "Intro", page: 1 }, { level: 2, title: "Plan", page: 3 }];
  const diff = diffOutlines(a, b);
  assert.strictEqual(diff.length, 1);
  assert.deepStrictEqual(diff[0], { index: 1, title: "Plan", pass1Page: 2, pass2Page: 3, pass1Level: 2, pass2Level: 2 });
  assert.deepStrictEqual(diffOutlines(a, a), []);
});

test("buildPdf runs 2-pass TOC injection under strict CSP and fails on pass-1/pass-2 mismatch", { skip: !hasChromium() && "Playwright Chromium not installed" }, async () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "mt-pdf-test-"));
  fs.writeFileSync(path.join(dir, "style.css"), "@page{size:A4;margin:15mm}section{break-before:page}");
  const html = `<!doctype html><html><head><link rel="stylesheet" href="style.css"></head><body>
    <h1 id="guide">Guide</h1>
    <nav data-mt-pdf-toc><ol>
      <li data-mt-toc-target="ch-one">One <span class="mt-toc-page"></span></li>
      <li data-mt-toc-target="ch-two">Two <span class="mt-toc-page"></span></li>
    </ol></nav>
    <section><h2 id="ch-one">One</h2><p>First chapter.</p></section>
    <section><h2 id="ch-two">Two</h2><p>Second chapter.</p></section>
  </body></html>`;
  fs.writeFileSync(path.join(dir, "index.html"), html);
  const outPdf = path.join(dir, "out.pdf");
  const tocJson = path.join(dir, "toc.json");
  try {
    const res = await buildPdf({ site: dir, page: "index.html", out: outPdf, tocJson, strictCsp: true, check: true });
    assert.ok(res.bytes > 500);
    assert.ok(fs.existsSync(outPdf));
    assert.deepStrictEqual(res.cspViolations, []);
    const toc = JSON.parse(fs.readFileSync(tocJson, "utf8"));
    assert.ok(toc.length >= 2);
    const two = toc.find((e) => e.id === "ch-two");
    assert.ok(two && two.page >= 2, `expected ch-two on page >=2, got ${JSON.stringify(toc)}`);

    const badOut = path.join(dir, "bad.pdf");
    await assert.rejects(
      () => buildPdf({
        site: dir,
        page: "index.html",
        out: badOut,
        noRetry: true,
        beforePass2: async (page) => {
          await page.evaluate(() => {
            const extra = document.createElement("div");
            extra.style.height = "1200px";
            document.querySelector("#ch-two").before(extra);
          });
        },
      }),
      (err) => {
        assert.match(err.message, /outline page mismatch/);
        assert.ok(err.mismatches.length > 0);
        return true;
      }
    );
    assert.strictEqual(fs.existsSync(badOut), false, "mismatched pass 2 must not write output PDF");
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});
