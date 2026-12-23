// Real headless Chromium PDF check for print extensions (adr:modootoday/20261223000001): builds a tiny fixture site,
// serves it under the strict CSP, prints workbook and paper via page.pdf(), and checks all 8 semantic criteria.
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { serveSite } from "../../site/server.mjs";
import { CSP } from "../config.mjs";
import { inspectPdf } from "./pdf-inspect.mjs";

const ROOT = process.cwd();
const CFG = `title: Print Fixture\nlang: en\nmarkdown: kramdown\npermalink: pretty\n` +
  `sass: {silence_deprecations: [import, global-builtin]}\n` +
  `modootoday: {csp: strict, print: {size: A4, footer: '© 2026 "Example" \\ Press'}, math: {mode: static}}\n` +
  `defaults: [{scope: {path: ""}, values: {layout: doc, toc: false, breadcrumb: false, pagination: false}}]\n`;

const WORKBOOK = `---\ntitle: Workbook\nprint: workbook\nsections:\n  - {c: steps, name: ch1}\n  - ch2\n` +
  `  - {name: wide, print: {page: landscape}}\n  - {c: faq, name: faq}\n  - {name: check, print: {break: none}}\n` +
  `  - {name: more, print: false}\n  - {name: answers, print: only}\n---\n# Workbook\n\nCOVERLEAD intro.\n\n` +
  `## 1. Plan\n\nStep text.\n\n### One\n\n![A plan](/assets/a.svg)\n\n## 2. Write\n\nBEFORECUT text.\n\n---\n\nAFTERCUT text.\n\n` +
  `## 3. Wide\n\n| A | B | C | D | E | F |\n|---|---|---|---|---|---|\n| WIDECELL | 1 | 2 | 3 | 4 | 5 |\n\n` +
  `## Questions\n\n### Q1?\n\nFAQANSWER yes.\n\n### Q2?\n\nFAQANSWERTWO yes.\n\n## Checklist\n\n- [ ] RUNONCHECK item\n\n` +
  `## Screen\n\nSCREENONLY text.\n\n## Answers\n\nPRINTONLY text.\n`;

const PAPER = `---\ntitle: Paper\nprint: paper\nauthor: Alex Kim\naffiliations: [Example Lab]\n` +
  `keywords: [print, web]\nsections: [intro, method, results, refs]\n---\n# Paper\n\nABSTRACT text.\n\n` +
  `## Intro\n\nBody[^1].\n\n## Method\n\nAnother[^2].\n\n![Setup](/assets/a.svg)\n\n*Setup cap*\n\n$$\nE = mc^2\n$$\n\n` +
  `## Results\n\n![Outcome](/assets/a.svg)\n\n*Outcome cap*\n\n## References\n\n1. Ref one.\n\n[^1]: NOTEONE text.\n[^2]: NOTETWO text.\n`;

const SVG = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 100" width="200" height="100"><rect width="200" height="100" fill="#eee"/></svg>\n`;
const MATH = `- src: sha256-2820951a377c18ce3e89093ca7c31c204b1196a7e571781c6080f8207524a8dc\n` +
  `  html: '<math display="block"><mrow><mi>E</mi><mo>=</mo><mi>m</mi><msup><mi>c</mi><mn>2</mn></msup></mrow></math>'\n`;

function buildFixture() {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "mt-print-pdf-"));
  const src = path.join(dir, "src");
  const out = path.join(dir, "_site");
  fs.mkdirSync(path.join(src, "assets"), { recursive: true });
  fs.mkdirSync(path.join(src, "_data/math"), { recursive: true });
  for (const d of ["_layouts", "_includes", "_sass", "assets"]) fs.cpSync(path.join(ROOT, d), path.join(src, d), { recursive: true });
  fs.writeFileSync(path.join(src, "_config.yml"), CFG);
  fs.writeFileSync(path.join(src, "workbook.md"), WORKBOOK);
  fs.writeFileSync(path.join(src, "paper.md"), PAPER);
  fs.writeFileSync(path.join(src, "assets/a.svg"), SVG);
  fs.writeFileSync(path.join(src, "_data/math/paper.yml"), MATH);
  const rb = 'require "jekyll"; cfg = Jekyll.configuration("source" => ARGV[0], "destination" => ARGV[1], "quiet" => true); Jekyll.logger.log_level = :error; Dir.chdir(ARGV[0]) { Jekyll::Site.new(cfg).process }';
  execFileSync("bundle", ["exec", "ruby", "-e", rb, src, out], { cwd: ROOT });
  return { dir, out };
}

const pageWith = (pages, token) => pages.findIndex((p) => p.text.replace(/\s+/g, "").includes(token));

export async function checkPrintPdf(browser, fails) {
  const { dir, out } = buildFixture();
  const { origin, close } = await serveSite(out, { csp: CSP, base: "" });
  const ctx = await browser.newContext({ viewport: { width: 1024, height: 900 } });
  let checked = 0;
  try {
    await ctx.addInitScript(() => {
      window.mtCsp = [];
      document.addEventListener("securitypolicyviolation", (e) => window.mtCsp.push(`${e.effectiveDirective} ${e.blockedURI || "inline"}`));
      try { localStorage.setItem("mt-theme", "dark"); } catch {}
    });
    const page = await ctx.newPage();
    await page.goto(`${origin}workbook/`, { waitUntil: "load" });
    const screenHidden = await page.evaluate(() => {
      const el = document.querySelector(".mt-print-only");
      return el ? getComputedStyle(el).display === "none" : false;
    });
    if (!screenHidden) fails.push("print-pdf /workbook/: print-only section visible on screen");
    const wbColors = await page.evaluate(() => document.documentElement.getAttribute("data-theme"));
    if (wbColors !== "dark") fails.push(`print-pdf /workbook/: expected dark theme before print check, got ${wbColors}`);
    await page.emulateMedia({ media: "print" });
    const printBg = await page.evaluate(() => [getComputedStyle(document.body).color, getComputedStyle(document.body).backgroundColor]);
    if (printBg[0] !== "rgb(0, 0, 0)" || printBg[1] !== "rgb(255, 255, 255)") {
      fails.push(`print-pdf /workbook/: dark mode (${wbColors}) printed ${printBg.join(" on ")}`);
    }
    const wbPdf = await page.pdf({ preferCSSPageSize: true, printBackground: true });
    const wbPages = inspectPdf(wbPdf);
    checked += 1;
    const coverIdx = pageWith(wbPages, "COVERLEAD");
    if (coverIdx !== 0) fails.push(`print-pdf /workbook/: COVERLEAD expected page 1, got ${coverIdx + 1}`);
    const compact = (p) => p.text.replace(/\s+/g, "");
    if (wbPages[0] && (/Example/.test(compact(wbPages[0])) || /1\/\d+/.test(compact(wbPages[0])))) fails.push("print-pdf /workbook/: footer or counter leaked onto cover page");
    const nonCoverFooter = wbPages.length > 1 && wbPages.slice(1).every((p) => compact(p).includes('©2026"Example"\\Press'));
    if (!nonCoverFooter) fails.push("print-pdf /workbook/: escaped footer missing from one or more non-cover pages");
    const beforeIdx = pageWith(wbPages, "BEFORECUT");
    const afterIdx = pageWith(wbPages, "AFTERCUT");
    if (beforeIdx < 0 || afterIdx <= beforeIdx) fails.push(`print-pdf /workbook/: hr break failed (before=${beforeIdx + 1}, after=${afterIdx + 1})`);
    if (pageWith(wbPages, "SCREENONLY") !== -1) fails.push("print-pdf /workbook/: SCREENONLY appeared in PDF");
    if (pageWith(wbPages, "PRINTONLY") === -1) fails.push("print-pdf /workbook/: PRINTONLY missing from PDF");
    const faqIdx = pageWith(wbPages, "FAQANSWER");
    if (faqIdx === -1 || pageWith(wbPages, "FAQANSWERTWO") === -1) fails.push("print-pdf /workbook/: collapsed FAQ answers missing from PDF");
    if (faqIdx !== pageWith(wbPages, "RUNONCHECK")) fails.push("print-pdf /workbook/: run-on checklist did not stay with FAQ page");
    const wideIdx = pageWith(wbPages, "WIDECELL");
    if (wideIdx < 0 || !(wbPages[wideIdx].width > wbPages[wideIdx].height)) fails.push(`print-pdf /workbook/: WIDECELL page not landscape (idx=${wideIdx + 1})`);
    wbPages.forEach((p, i) => {
      if (i !== wideIdx && !(p.height > p.width)) fails.push(`print-pdf /workbook/: page ${i + 1} unexpectedly landscape (${p.width}x${p.height})`);
    });
    const wbCsp = await page.evaluate(() => window.mtCsp.filter((v) => !v.startsWith("style-src-attr")));
    if (wbCsp.length) fails.push(`print-pdf /workbook/: CSP violations: ${wbCsp.join(", ")}`);

    await page.emulateMedia({ media: "screen" });
    await page.goto(`${origin}paper/`, { waitUntil: "load" });
    const counters = await page.evaluate(() => ({
      figs: [...document.querySelectorAll("figure.mt-figure:not(.mt-math) figcaption")].map((f) => getComputedStyle(f, "::before").content),
      eqs: [...document.querySelectorAll("figure.mt-math")].map((f) => getComputedStyle(f, "::after").content),
    }));
    if (counters.figs.length !== 2 || counters.eqs.length !== 1 || !counters.figs.every((c) => c.includes("counter(mt-f)")) || !counters.eqs[0].includes("counter(mt-e)")) {
      fails.push(`print-pdf /paper/: unexpected screen counters ${JSON.stringify(counters)}`);
    }
    await page.emulateMedia({ media: "print" });
    const pPages = inspectPdf(await page.pdf({ preferCSSPageSize: true, printBackground: true }));
    checked += 1;
    pPages.forEach((p, i) => {
      if (!(p.height > p.width)) fails.push(`print-pdf /paper/: page ${i + 1} unexpectedly landscape (${p.width}x${p.height})`);
    });
    const allPaperText = pPages.map(compact).join("\n");
    if (!/NOTEONE/.test(allPaperText) || !/NOTETWO/.test(allPaperText)) fails.push("print-pdf /paper/: footnotes missing from PDF");
    if (!/Figure1/.test(allPaperText) || !/Figure2/.test(allPaperText) || !/\(1\)/.test(allPaperText)) fails.push("print-pdf /paper/: figure/equation counters missing in PDF");
    const pCsp = await page.evaluate(() => window.mtCsp.filter((v) => !v.startsWith("style-src-attr")));
    if (pCsp.length) fails.push(`print-pdf /paper/: CSP violations: ${pCsp.join(", ")}`);
  } finally {
    await ctx.close();
    close();
    fs.rmSync(dir, { recursive: true, force: true });
  }
  return checked;
}
