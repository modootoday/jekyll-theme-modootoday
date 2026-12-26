#!/usr/bin/env node
// Two-pass headless Chromium PDF generator (adr:modootoday/20261223091503): extracts outline bookmark page numbers in
// pass 1, injects them into [data-mt-pdf-toc] via textContent (strict CSP clean), re-renders pass 2, and fails on drift.
import fs from "node:fs";
import path from "node:path";
import { createRequire } from "node:module";
import { pathToFileURL } from "node:url";
import { serveSite, CSP } from "./lib/server.mjs";
import { extractOutline } from "./outline.mjs";

const require = createRequire(import.meta.url);
const norm = (s) => String(s || "").replace(/\s+/g, " ").trim();

function parseArgs(argv) {
  const opts = { base: "", strictCsp: false, check: false };
  for (let i = 0; i < argv.length; i++) {
    const k = argv[i];
    if (k === "--site") opts.site = argv[++i];
    else if (k === "--page") opts.page = argv[++i];
    else if (k === "--out") opts.out = argv[++i];
    else if (k === "--toc-json") opts.tocJson = argv[++i];
    else if (k === "--base") opts.base = argv[++i] || "";
    else if (k === "--strict-csp") opts.strictCsp = true;
    else if (k === "--check") opts.check = true;
    else throw new Error(`Unknown flag: ${k}`);
  }
  if (!opts.site || !opts.page || !opts.out) {
    throw new Error("Usage: node script/pdf/build-pdf.mjs --site DIR --page PATH --out FILE.pdf [--toc-json FILE] [--base BASE] [--strict-csp] [--check]");
  }
  return opts;
}

export function diffOutlines(pass1, pass2) {
  const mismatches = [];
  const max = Math.max(pass1.length, pass2.length);
  for (let i = 0; i < max; i++) {
    const a = pass1[i];
    const b = pass2[i];
    if (!a || !b || a.title !== b.title || a.level !== b.level || a.page !== b.page) {
      mismatches.push({
        index: i,
        title: a?.title ?? b?.title ?? "",
        pass1Page: a?.page ?? null,
        pass2Page: b?.page ?? null,
        pass1Level: a?.level ?? null,
        pass2Level: b?.level ?? null,
      });
    }
  }
  return mismatches;
}

function attachIds(outline, headings) {
  const used = new Set();
  return outline.map((item) => {
    const key = norm(item.title);
    const idx = headings.findIndex((h, i) => !used.has(i) && norm(h.text) === key);
    if (idx !== -1) used.add(idx);
    return { ...item, id: idx !== -1 ? headings[idx].id : null };
  });
}

export async function buildPdf(opts) {
  const { chromium } = require("playwright");
  const { origin, close } = await serveSite(path.resolve(opts.site), {
    base: opts.base || "",
    ...(opts.strictCsp ? { csp: CSP } : {}),
  });
  let browser;
  try {
    browser = await chromium.launch();
    const ctx = await browser.newContext({ viewport: { width: 1024, height: 900 } });
    if (opts.strictCsp || opts.check) {
      await ctx.addInitScript(() => {
        window.mtCsp = [];
        document.addEventListener("securitypolicyviolation", (e) => window.mtCsp.push(`${e.effectiveDirective} ${e.blockedURI || "inline"}`));
      });
    }
    const page = await ctx.newPage();
    const target = opts.page.replace(/^\/+/, "");
    await page.goto(origin + target, { waitUntil: "load" });
    await page.evaluate(() => document.fonts?.ready);
    const headings = await page.evaluate(() =>
      [...document.querySelectorAll("h1[id], h2[id], h3[id], h4[id], h5[id], h6[id]")].map((h) => ({ id: h.id, text: h.textContent || "" }))
    );

    await page.emulateMedia({ media: "print" });
    const pass1Buf = await page.pdf({ preferCSSPageSize: true, printBackground: true, tagged: true, outline: true });
    const pass1 = attachIds(extractOutline(pass1Buf), headings);

    if (opts.tocJson) {
      fs.mkdirSync(path.dirname(path.resolve(opts.tocJson)), { recursive: true });
      fs.writeFileSync(opts.tocJson, JSON.stringify(pass1, null, 2) + "\n");
    }

    const applyToc = (entries) => page.evaluate((list) => {
      const toc = document.querySelector("[data-mt-pdf-toc]");
      if (!toc) return;
      for (const e of list) {
        if (!e.id || e.page == null) continue;
        const sel = `[data-mt-toc-target="${CSS.escape(e.id)}"] .mt-toc-page`;
        toc.querySelectorAll(sel).forEach((el) => { el.textContent = String(e.page); });
      }
    }, entries);

    await applyToc(pass1);
    if (opts.beforePass2) await opts.beforePass2(page, pass1);
    let finalBuf = await page.pdf({ preferCSSPageSize: true, printBackground: true, tagged: true, outline: true });
    let finalOutline = attachIds(extractOutline(finalBuf), headings);
    let mismatches = diffOutlines(pass1, finalOutline);
    if (mismatches.length > 0 && !opts.noRetry) {
      await applyToc(finalOutline);
      const pass3Buf = await page.pdf({ preferCSSPageSize: true, printBackground: true, tagged: true, outline: true });
      const pass3 = attachIds(extractOutline(pass3Buf), headings);
      mismatches = diffOutlines(finalOutline, pass3);
      finalBuf = pass3Buf;
      finalOutline = pass3;
    }
    if (mismatches.length > 0) {
      const err = new Error(`PDF outline page mismatch after convergence retry: ${JSON.stringify(mismatches)}`);
      err.mismatches = mismatches;
      throw err;
    }
    const pass2Buf = finalBuf;
    const pass2 = finalOutline;

    const cspViolations = opts.strictCsp || opts.check
      ? await page.evaluate(() => window.mtCsp || [])
      : [];
    if (opts.check && cspViolations.length > 0) {
      throw new Error(`Strict CSP violations during PDF build: ${cspViolations.join(", ")}`);
    }

    fs.mkdirSync(path.dirname(path.resolve(opts.out)), { recursive: true });
    fs.writeFileSync(opts.out, pass2Buf);
    return { entries: pass2, cspViolations, bytes: pass2Buf.length };
  } finally {
    if (browser) await browser.close();
    close();
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) {
  buildPdf(parseArgs(process.argv.slice(2)))
    .then((r) => console.log(`built PDF (${r.bytes} B, ${r.entries.length} bookmarks)`))
    .catch((err) => {
      console.error(err.message);
      process.exit(1);
    });
}
