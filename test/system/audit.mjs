// Dev-only visual + accessibility audit of the docs/ site (not shipped in the gem).
// Usage: node test/system/audit.mjs SITE_DIR [OUT_DIR]   (SITE_DIR built by test/system/site/build-docs.sh)
// Assembles the checks in test/system/audit/: redirects, budgets, contrast, pages (shots, overflow, RTL, axe), parts, first paint, keyboard, mobile, CSP, features, component examples, report.
import { chromium } from "playwright";
import path from "node:path";
import { serveSite } from "./site/server.mjs";
import { SCHEMES, PAGES, RTL_PAGES, EN_ONLY, JOBS, CONTRAST_PAGES, langsOf } from "./audit/config.mjs";
import { checkBudgets } from "./audit/budgets.mjs";
import { checkContrast } from "./audit/contrast.mjs";
import { checkPage } from "./audit/pages.mjs";
import { checkParts } from "./audit/parts.mjs";
import { checkFirstPaint } from "./audit/first-paint.mjs";
import { writeReport } from "./audit/report.mjs";
import { checkKeyboard } from "./audit/keyboard.mjs";
import { checkMobile } from "./audit/mobile.mjs";
import { checkRedirects } from "./audit/redirects.mjs";
import { checkCsp } from "./audit/csp.mjs";
import { checkTrustedTypes } from "./audit/a11y/trusted-types.mjs";
import { checkFeatures } from "./audit/features.mjs";
import { checkComponents } from "./audit/features/components.mjs";

const site = path.resolve(process.argv[2] || "docs/_site");
const out = path.resolve(process.argv[3] || "qa-out");
const shard = process.env.QA_SHARD || "";
const SHARDS = {
  "": { schemes: SCHEMES, suite: true },
  "pages-light": { schemes: ["light"], suite: false },
  "pages-dark": { schemes: ["dark"], suite: false },
  suite: { schemes: [], suite: true },
};
if (!Object.hasOwn(SHARDS, shard)) {
  console.error(`unknown QA_SHARD "${shard}" (expected: pages-light, pages-dark, suite, or unset)`);
  process.exit(2);
}
const plan = SHARDS[shard];
const langs = langsOf(site);
const fails = [];
const warns = [];
// Theme files are cacheable as on GitHub Pages; the first-paint check needs that for its warm case.
const { origin, close } = await serveSite(site, { cache: "max-age=600" });
const report = {
  origin,
  ...(shard ? { shard } : {}),
  ...(plan.suite ? { redirects: checkRedirects(site, fails), sizes: checkBudgets(site, fails, warns) } : {}),
  contrast: [],
  axe: [],
  shots: 0,
  http: [],
};

const browser = await chromium.launch();
const ctxs = [], tasks = [];
for (const scheme of plan.schemes) {
  const ctx = await browser.newContext({ colorScheme: scheme });
  ctxs.push(ctx);
  const page = await ctx.newPage();
  for (const p of CONTRAST_PAGES) {
    await page.goto(origin + p);
    await checkContrast(page, `${scheme} /${p}`, report.contrast, fails);
  }
  await page.close();
  for (const lang of langs) for (const p of [...PAGES, ...(lang ? [] : [...RTL_PAGES, ...EN_ONLY])]) tasks.push({ ctx, scheme, lang, p });
}
if (ctxs.length) {
  // a pool of JOBS pages per scheme drains one shared queue
  const env = { origin, out, report, fails };
  await Promise.all(ctxs.flatMap((ctx) => Array.from({ length: JOBS }, async () => {
    const page = await ctx.newPage();
    for (let t; (t = tasks.find((x) => x.ctx === ctx && !x.taken)); ) { t.taken = true; await checkPage(page, env, t); }
    await page.close();
  })));
  for (const ctx of ctxs) await ctx.close();
}
if (plan.suite) {
  report.parts = await checkParts(browser, origin, langs, fails);
  report.firstPaint = await checkFirstPaint(browser, origin, fails);
  report.keyboard = await checkKeyboard(browser, origin, fails);
  report.mobile = (await checkMobile(browser, origin, out, fails)).length;
  report.csp = await checkCsp(browser, site, fails);
  if (process.env.QA_TT === "1") {
    report.trustedTypes = await checkTrustedTypes(browser, site, fails);
  }
  report.features = await checkFeatures(browser, site, fails, warns);
  report.components = await checkComponents(browser, origin, site, out, fails);
}
await browser.close(); close();
process.exit(writeReport(out, report, fails, warns));
