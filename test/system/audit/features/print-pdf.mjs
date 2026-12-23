// Real headless Chromium PDF check for print extensions (adr:modootoday/20261223000001): serves the prebuilt fixture
// (test/system/site/build-print.sh) under the strict CSP, prints workbook and paper via page.pdf(), and checks all 8 criteria.
import fs from "node:fs";
import path from "node:path";
import { serveSite } from "../../site/server.mjs";
import { CSP, PRINT_SITE } from "../config.mjs";
import { inspectPdf } from "./pdf-inspect.mjs";

const pageWith = (pages, token) => pages.findIndex((p) => p.text.replace(/\s+/g, "").includes(token));
const compact = (p) => p.text.replace(/\s+/g, "");

export async function checkPrintPdf(browser, fails) {
  if (!fs.existsSync(path.join(PRINT_SITE, "workbook/index.html")) || !fs.existsSync(path.join(PRINT_SITE, "paper/index.html"))) {
    fails.push(`print-pdf: no fixture build in ${PRINT_SITE}; run test/system/site/build-print.sh`);
    return 0;
  }
  const { origin, close } = await serveSite(PRINT_SITE, { csp: CSP, base: "" });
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
    const wbPages = inspectPdf(await page.pdf({ preferCSSPageSize: true, printBackground: true }));
    checked += 1;
    const coverIdx = pageWith(wbPages, "COVERLEAD");
    if (coverIdx !== 0) fails.push(`print-pdf /workbook/: COVERLEAD expected page 1, got ${coverIdx + 1}`);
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
      tables: [...document.querySelectorAll("table > caption[data-table-label]")].map((c) => getComputedStyle(c, "::before").content),
    }));
    if (counters.figs.length !== 2 || counters.eqs.length !== 1 || counters.tables.length !== 1 ||
        !counters.figs.every((c) => c.includes("counter(mt-f)")) || !counters.eqs[0].includes("counter(mt-e)") ||
        !counters.tables[0].includes("counter(mt-t)")) {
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
    if (!/Table1\.Summarymetrics/.test(allPaperText)) fails.push("print-pdf /paper/: Table 1 caption missing in PDF");
    const pCsp = await page.evaluate(() => window.mtCsp.filter((v) => !v.startsWith("style-src-attr")));
    if (pCsp.length) fails.push(`print-pdf /paper/: CSP violations: ${pCsp.join(", ")}`);
  } finally {
    await ctx.close();
    close();
  }
  return checked;
}
