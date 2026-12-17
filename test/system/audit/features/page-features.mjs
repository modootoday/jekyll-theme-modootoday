// Page features of 1.13 in Chromium, on a build of test/fixtures/sites/page-features: the reading bar (empty on a page
// that cannot scroll, above the showcase, kept for reduced motion) and content-visibility against :target. Prints one line per problem; exit 1 on any, 2 without
// a browser. Run: node test/system/audit/features/page-features.mjs SITE
import { serveSites } from "../../site/server.mjs";

let chromium;
try {
  ({ chromium } = await import("playwright"));
} catch (e) {
  console.log("page-features: playwright is not installed");
  process.exit(2);
}
const site = process.argv[2];
const problems = [];
const expect = (ok, msg) => ok || problems.push(msg);
const server = await serveSites({ "": site });
const base = server.root;
let browser;
try {
  browser = await chromium.launch();
} catch (e) {
  console.log(`page-features: no browser (${e.message.split("\n")[0]})`);
  server.close();
  process.exit(2);
}
const page = await browser.newPage({ viewport: { width: 1200, height: 800 } });
const bar = () => page.evaluate(() => {
  const cs = getComputedStyle(document.body, "::before");
  const m = cs.transform.match(/^matrix\(([-\d.e]+)/);
  return { content: cs.content, scale: cs.transform == "none" ? 1 : m ? Number(m[1]) : NaN, z: Number(cs.zIndex) };
});
const settle = () => page.evaluate(() => new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r))));

// Reading bar: nothing on a page that cannot scroll, a share of the width half way down, in both motion settings.
for (const motion of ["no-preference", "reduce"]) {
  await page.emulateMedia({ reducedMotion: motion });
  await page.goto(`${base}/short.html`);
  const s = await bar();
  expect(s.content == '""', `${motion}: the bar is missing on the short page (content ${s.content})`);
  expect(s.scale < 0.01, `${motion}: the bar on a page that cannot scroll is drawn at scale ${s.scale}, not 0`);
  await page.goto(`${base}/long.html`);
  await page.evaluate(() => scrollTo(0, (document.documentElement.scrollHeight - innerHeight) / 2));
  await settle();
  const m = await bar();
  expect(m.scale > 0.2 && m.scale < 0.8, `${motion}: half way down a long page the bar is at scale ${m.scale}`);
}
await page.emulateMedia({ reducedMotion: "no-preference" });
const z = await page.evaluate(() => Number(getComputedStyle(document.querySelector(".mt-showcase-region") || document.body).zIndex));
const zb = (await bar()).z;
expect(zb > z && zb < 30, `the bar's z-index ${zb} is not above the showcase region (${z}) and below the menus and dialogs (30)`);

// content-visibility: off-screen sections skip, the one that holds :target renders.
await page.goto(`${base}/long.html#deep-target`);
await settle();
const cv = await page.evaluate(() => {
  const sec = (el) => getComputedStyle(el.closest("section")).contentVisibility;
  return { target: sec(document.getElementById("deep-target")), other: sec(document.getElementById("section-3")) };
});
expect(cv.target == "visible", `the section that holds :target has content-visibility ${cv.target}`);
expect(cv.other == "auto", `a plain section has content-visibility ${cv.other}, not auto`);

await browser.close();
server.close();
problems.forEach((p) => console.log(`page-features: ${p}`));
console.log(`page-features: ${problems.length} problem(s)`);
process.exit(problems.length ? 1 : 0);
