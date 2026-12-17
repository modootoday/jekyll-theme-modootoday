// Page features of 1.13 in Chromium, on a build of test/fixtures/sites/page-features: the reading bar (empty on a page
// that cannot scroll, above the showcase, kept for reduced motion), content-visibility against :target, and image zoom
// (names, decorative images, no dead Tab stop without popovers). Prints one line per problem; exit 1 on any, 2 without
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

// Zoom: one button, named by the alt text and the enlarge label; decorative images stay images.
await page.goto(`${base}/zoom.html`);
const zoom = await page.evaluate(() => ({
  buttons: [...document.querySelectorAll("main .mt-zoom")].map((b) => b.getAttribute("aria-label")),
  bare: [...document.querySelectorAll("main img[alt='']")].filter((i) => !i.closest(".mt-zoom-pop")).map((i) => !!i.closest("button")),
}));
expect(zoom.buttons.length == 1, `${zoom.buttons.length} zoom buttons, expected 1 (decorative images get none)`);
expect(/^A small chart, \S/.test(zoom.buttons[0] || ""), `the zoom button is named "${zoom.buttons[0]}", not "<alt>, <enlarge>"`);
expect(zoom.bare.length == 3 && !zoom.bare.some(Boolean), `decorative images inside buttons: ${JSON.stringify(zoom.bare)}`);
const tabTo = async () => {
  await page.evaluate(() => Object.assign(document.querySelector("main h1"), { tabIndex: -1 }).focus());
  await page.keyboard.press("Tab");
  return page.evaluate(() => document.activeElement.className);
};
expect((await tabTo()) == "mt-zoom", "with popovers the zoom button is not the next Tab stop");
await page.click(".mt-zoom");
expect(await page.evaluate(() => document.querySelector(".mt-zoom-pop").matches(":popover-open")), "the zoom button does not open its popover");
await page.keyboard.press("Escape");
expect(await page.evaluate(() => document.activeElement.className == "mt-zoom"), "Esc does not return focus to the zoom button");
// A browser without popovers drops every rule that names :popover-open; rename it to see that sheet.
await page.evaluate(async () => {
  const link = document.querySelector('link[href*="media/zoom.css"]');
  const css = (await (await fetch(link.href)).text()).replaceAll(":popover-open", ":xx-popover-open");
  link.replaceWith(Object.assign(document.createElement("style"), { textContent: css }));
});
const old = await page.evaluate(() => {
  const b = document.querySelector(".mt-zoom");
  return { button: getComputedStyle(b).visibility, img: getComputedStyle(b.querySelector("img")).visibility };
});
expect(old.button == "hidden" && old.img == "visible", `without popovers the button is ${old.button} and its image ${old.img}`);
expect((await tabTo()) != "mt-zoom", "without popovers the zoom button is still a Tab stop");

await browser.close();
server.close();
problems.forEach((p) => console.log(`page-features: ${p}`));
console.log(`page-features: ${problems.length} problem(s)`);
process.exit(problems.length ? 1 : 0);
