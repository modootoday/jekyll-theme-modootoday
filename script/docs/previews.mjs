// Dev-only: writes the docs layout previews from fresh starter demo builds, so no preview is ever edited by hand
// (adr:modootoday/20261217113142). `node script/docs/previews.mjs --help` prints the options.
import { chromium } from "playwright";
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { serveSites } from "../../test/system/site/server.mjs";

export const ROOT = path.resolve(fileURLToPath(new URL("../..", import.meta.url)));
export const VIEWPORT = { width: 1440, height: 900 };
export const SIZE = { width: 800, height: 500 };
export const SCHEMES = { light: "", dark: "-dark" };
export const DIR = "docs/assets/images/layouts";
const BUILD = "pkg/previews";
const HELP = `node script/docs/previews.mjs [--only name,name] [--built DIR] [--out DIR] [--quality 0.8]
  --only   shoot only these previews (the basename of a docs/_data/starters.yml key, such as jobs)
  --built  reuse the demo builds in DIR (rake starters:demo[NAME,DIR]); without it ${BUILD} is removed and rebuilt
  --out    where the WebP files go (default ${DIR})`;

// The generated data, not the map: the previews then match exactly the rows the reference pages print.
export function rows(yaml) {
  return yaml.split("\n").flatMap((line) => {
    const m = line.match(/^([\w/-]+): \{starter: ([\w-]+), url: "([^"]+)"/);
    if (!m) return [];
    const u = new URL(m[3]);
    const base = `/${u.pathname.split("/")[1]}`;
    return [{ name: path.basename(m[1]), starter: m[2], base, path: u.pathname.slice(base.length + 1) }];
  });
}

const FREEZE = "*,*::before,*::after{animation:none!important;transition:none!important;caret-color:transparent!important}";
// The theme's own switches: theme-init.js reads both before paint, so the showcase never shows and the scheme holds.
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
  const bad = [];
  page.on("response", (r) => { if (r.url().startsWith(origin) && r.status() >= 400) bad.push(`${r.status()} ${r.url().slice(origin.length)}`); });
  await page.goto(`${origin}${row.base}/${row.path}`, { waitUntil: "networkidle" });
  await page.addStyleTag({ content: FREEZE });
  await page.evaluate(() => document.fonts.ready);
  const broken = await page.evaluate(() => Promise.all([...document.images].map((i) => {
    i.loading = "eager";
    return i.decode().then(() => null, () => i.currentSrc || i.src);
  })).then((l) => l.filter(Boolean)));
  await page.waitForLoadState("networkidle");
  const shown = await page.evaluate(() => document.documentElement.dataset.mtShowcase);
  const fail = [...bad, ...broken.map((s) => `undecodable ${s}`), ...(shown === "off" ? [] : [`showcase ${shown}`])];
  if (fail.length) throw new Error(`previews: ${row.name} (${scheme}): ${fail.join(", ")}`);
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

// A stale build would shoot yesterday's theme: the default folder is always removed and built again.
function build(starters) {
  const dir = path.join(ROOT, BUILD);
  if (path.relative(ROOT, dir).startsWith("..") || dir === ROOT) throw new Error(`previews: refusing to remove ${dir}`);
  fs.rmSync(dir, { recursive: true, force: true });
  for (const s of starters) execFileSync("bundle", ["exec", "rake", `starters:demo[${s},${dir}]`], { stdio: "inherit", cwd: ROOT });
  return dir;
}

async function main(argv) {
  if (argv.includes("--help")) return console.log(HELP);
  const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 ? argv[i + 1] : d; };
  const out = path.resolve(ROOT, opt("--out", DIR));
  const quality = Number(opt("--quality", "0.8"));
  const only = opt("--only", "").split(",").filter(Boolean);
  const list = rows(fs.readFileSync(path.join(ROOT, "docs/_data/starters.yml"), "utf8")).filter((r) => !only.length || only.includes(r.name));
  const unknown = only.filter((n) => !list.some((r) => r.name === n));
  if (!list.length || unknown.length) throw new Error(`previews: no row named ${unknown.join(", ") || "at all"}`);
  const starters = [...new Set(list.map((r) => r.starter))];
  const built = opt("--built", null) ? path.resolve(opt("--built")) : build(starters);
  const server = await serveSites(Object.fromEntries(list.map((r) => [r.base, path.join(built, r.starter)])));
  const browser = await chromium.launch();
  try {
    const enc = await (await browser.newContext()).newPage();
    fs.mkdirSync(out, { recursive: true });
    for (const row of list) {
      for (const [scheme, suffix] of Object.entries(SCHEMES)) {
        const file = path.join(out, `${row.name}${suffix}.webp`);
        fs.writeFileSync(file, await webp(enc, await shoot(browser, server.root, row, scheme), quality));
        console.log(`${path.relative(ROOT, file)} ${fs.statSync(file).size}`);
      }
    }
  } finally {
    await browser.close();
    server.close();
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) {
  main(process.argv.slice(2)).catch((e) => { console.error(e.message); process.exit(1); });
}
