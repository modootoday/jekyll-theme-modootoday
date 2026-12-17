// Dev-only: shoots the layout previews of the docs site (docs/assets/images/layouts/<name>.webp and <name>-dark.webp)
// from the starter demo builds, with the theme of this checkout. The previews are generated, never edited by hand.
//
//   node script/docs/previews.mjs [--built DIR] [--only name,name] [--out DIR] [--quality 0.8]
//
//   --built  a folder of demo builds from `rake starters:demo[NAME,DIR]` (default: build the needed starters into
//            pkg/previews, one at a time)
//   --only   shoot these preview names (the basename of a docs/_data/starters.yml key, such as jobs)
//
// Each shot is the top 1440 x 900 CSS pixels of the page at device scale 1, with the showcase dismissed, animations
// frozen and the colour scheme set both as the media feature and as the theme's stored choice, scaled to 800 x 500.
import { chromium } from "playwright";
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { serveSites } from "../../test/system/site/server.mjs";

export const VIEWPORT = { width: 1440, height: 900 };
export const SIZE = { width: 800, height: 500 };
export const SCHEMES = { light: "", dark: "-dark" };
export const DIR = "docs/assets/images/layouts";

// docs/_data/starters.yml (written by script/docs-index): one flow map per reference page, keyed by its source path.
export function rows(yaml) {
  return yaml.split("\n").flatMap((line) => {
    const m = line.match(/^([\w/-]+): \{starter: ([\w-]+), url: "([^"]+)"/);
    if (!m) return [];
    const u = new URL(m[3]);
    const base = `/${u.pathname.split("/")[1]}`;
    return [{ name: path.basename(m[1]), starter: m[2], base, path: u.pathname.slice(base.length + 1) }];
  });
}

export const files = (name) => Object.values(SCHEMES).map((s) => `${name}${s}.webp`);

// Freeze what changes between runs or covers content; the theme's own switch dismisses the showcase before paint.
const FREEZE = "*,*::before,*::after{animation:none!important;transition:none!important;caret-color:transparent!important}";
const init = (scheme) => {
  try {
    sessionStorage.setItem("mt-showcase", "1");
    localStorage.setItem("mt-theme", scheme);
  } catch (e) {}
};

async function shoot(browser, origin, row, scheme) {
  const ctx = await browser.newContext({ viewport: VIEWPORT, deviceScaleFactor: 1, colorScheme: scheme, reducedMotion: "reduce", locale: "en-US", timezoneId: "UTC" });
  await ctx.addInitScript(init, scheme);
  const page = await ctx.newPage();
  const res = await page.goto(`${origin}${row.base}/${row.path}`, { waitUntil: "networkidle" });
  if (!res || res.status() !== 200) throw new Error(`previews: ${row.name}: ${row.base}/${row.path} answered ${res && res.status()}`);
  await page.addStyleTag({ content: FREEZE });
  await page.evaluate(() => document.fonts.ready);
  await page.evaluate(() => Promise.all([...document.images].map((i) => { i.loading = "eager"; return i.decode().catch(() => null); })));
  const shown = await page.evaluate(() => document.documentElement.dataset.mtShowcase || "off");
  if (shown !== "off") throw new Error(`previews: ${row.name}: the showcase is still ${shown}`);
  const png = await page.screenshot({ animations: "disabled", caret: "hide" });
  await ctx.close();
  return png;
}

// Chromium encodes WebP itself, so the script needs no image package: draw the PNG scaled down on a canvas.
async function webp(page, png, quality) {
  const url = await page.evaluate(async ({ src, size, q }) => {
    const img = new Image();
    img.src = src;
    await img.decode();
    const c = document.createElement("canvas");
    Object.assign(c, size);
    const g = c.getContext("2d");
    g.imageSmoothingQuality = "high";
    g.drawImage(img, 0, 0, size.width, size.height);
    return c.toDataURL("image/webp", q);
  }, { src: `data:image/png;base64,${png.toString("base64")}`, size: SIZE, q: quality });
  return Buffer.from(url.slice(url.indexOf(",") + 1), "base64");
}

function build(starters, dir) {
  for (const s of starters) {
    if (fs.existsSync(path.join(dir, s, "index.html"))) continue;
    execFileSync("bundle", ["exec", "rake", `starters:demo[${s},${dir}]`], { stdio: "inherit" });
  }
}

async function main(argv) {
  const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 ? argv[i + 1] : d; };
  const out = path.resolve(opt("--out", DIR));
  const quality = Number(opt("--quality", "0.8"));
  const only = opt("--only", "").split(",").filter(Boolean);
  const list = rows(fs.readFileSync("docs/_data/starters.yml", "utf8")).filter((r) => !only.length || only.includes(r.name));
  if (!list.length) throw new Error("previews: no rows to shoot");
  const built = path.resolve(opt("--built", "pkg/previews"));
  const starters = [...new Set(list.map((r) => r.starter))];
  build(starters, built);
  const bases = Object.fromEntries(list.map((r) => [r.base, path.join(built, r.starter)]));
  const server = await serveSites(bases);
  const browser = await chromium.launch();
  const enc = await (await browser.newContext()).newPage();
  try {
    fs.mkdirSync(out, { recursive: true });
    for (const row of list) {
      for (const [scheme, suffix] of Object.entries(SCHEMES)) {
        const file = path.join(out, `${row.name}${suffix}.webp`);
        fs.writeFileSync(file, await webp(enc, await shoot(browser, server.root, row, scheme), quality));
        console.log(`${path.relative(process.cwd(), file)} ${fs.statSync(file).size}`);
      }
    }
  } finally {
    await browser.close();
    server.close();
  }
}

if (import.meta.url === `file://${process.argv[1]}`) {
  main(process.argv.slice(2)).catch((e) => { console.error(e.message); process.exit(1); });
}
