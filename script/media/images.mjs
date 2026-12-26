#!/usr/bin/env node
// Opt-in build-time responsive image generator (adr:modootoday/20261223091505).
// Uses sharp when available, else cwebp/avifenc on PATH; zero heavy deps in package.json.
import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { pathToFileURL } from "node:url";

const USAGE = "usage: node script/media/images.mjs --src DIR --out DIR [--widths 480,960,1440] [--formats webp,avif] [--manifest FILE.json] [--check]";
const IMG_EXT = /\.(png|jpe?g)$/i;

export function parseArgs(argv) {
  const opts = { widths: [480, 960, 1440], formats: ["webp", "avif"], check: false, help: false };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === "--help" || a === "-h") { opts.help = true; }
    else if (a === "--src") { opts.src = argv[++i]; }
    else if (a === "--out") { opts.out = argv[++i]; }
    else if (a === "--widths") { opts.widths = argv[++i].split(",").map(Number).filter((n) => Number.isInteger(n) && n > 0); }
    else if (a === "--formats") { opts.formats = argv[++i].split(",").map((f) => f.trim().toLowerCase()).filter(Boolean); }
    else if (a === "--manifest") { opts.manifest = argv[++i]; }
    else if (a === "--check") { opts.check = true; }
    else { throw new Error(`unknown flag: ${a}\n${USAGE}`); }
  }
  if (!opts.help && (!opts.src || !opts.out)) { throw new Error(USAGE); }
  const badFmt = opts.formats.filter((f) => !["webp", "avif"].includes(f));
  if (badFmt.length) { throw new Error(`unsupported format(s): ${badFmt.join(", ")} (allowed: webp, avif)`); }
  return opts;
}

function hasBin(cmd) {
  try { execFileSync("which", [cmd], { stdio: "ignore" }); return true; } catch { return false; }
}

async function loadSharp() {
  try { return (await import("sharp")).default; } catch { return null; }
}

function listImages(root, base = root) {
  if (!fs.existsSync(root)) { return []; }
  const realRoot = fs.realpathSync(root);
  return fs.readdirSync(root, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name)).flatMap((ent) => {
    if (ent.isSymbolicLink()) { return []; }
    const full = path.join(root, ent.name);
    const resolved = fs.realpathSync(full);
    if (!resolved.startsWith(realRoot + path.sep)) { return []; }
    if (ent.isDirectory()) { return listImages(full, base); }
    return IMG_EXT.test(ent.name) ? [path.relative(base, full).split(path.sep).join("/")] : [];
  });
}

export function buildManifest(files, widths, formats) {
  const out = {};
  for (const rel of files) {
    const stem = rel.replace(IMG_EXT, "");
    out[rel] = formats.reduce((acc, fmt) => {
      acc[fmt] = widths.map((w) => ({ width: w, path: `${stem}-${w}w.${fmt}` }));
      return acc;
    }, {});
  }
  return out;
}

async function run(opts) {
  if (opts.help) { console.log(USAGE); return 0; }
  const files = listImages(opts.src);
  const manifest = buildManifest(files, opts.widths, opts.formats);
  const manifestText = JSON.stringify(manifest, null, 2) + "\n";

  if (opts.check) {
    const drift = [];
    for (const [, fmts] of Object.entries(manifest)) {
      for (const items of Object.values(fmts)) {
        for (const it of items) {
          if (!fs.existsSync(path.join(opts.out, it.path))) { drift.push(it.path); }
        }
      }
    }
    if (opts.manifest && (!fs.existsSync(opts.manifest) || fs.readFileSync(opts.manifest, "utf8") !== manifestText)) {
      drift.push(opts.manifest);
    }
    if (drift.length) { console.error(`media-images: missing/stale outputs:\n  ${drift.join("\n  ")}`); return 1; }
    console.log(`media-images: ok (${files.length} source image(s))`);
    return 0;
  }

  const sharp = await loadSharp();
  const canWebp = hasBin("cwebp");
  if (!sharp && files.length && opts.formats.includes("avif")) {
    throw new Error("AVIF resizing requires optional `sharp` (`npm install --no-save sharp`); `avifenc` does not resize");
  }
  if (!sharp && files.length && opts.formats.includes("webp") && !canWebp) {
    throw new Error("no WebP encoder available; install optional `sharp` (`npm install --no-save sharp`) or system `cwebp`");
  }

  for (const rel of files) {
    const input = path.join(opts.src, rel);
    for (const [fmt, items] of Object.entries(manifest[rel])) {
      for (const it of items) {
        const dest = path.join(opts.out, it.path);
        fs.mkdirSync(path.dirname(dest), { recursive: true });
        if (sharp) {
          await sharp(input).resize({ width: it.width, withoutEnlargement: true })[fmt]({ quality: fmt === "avif" ? 55 : 80 }).toFile(dest);
        } else {
          execFileSync("cwebp", ["-quiet", "-resize", String(it.width), "0", "-q", "80", input, "-o", dest]);
        }
      }
    }
  }
  if (opts.manifest) {
    fs.mkdirSync(path.dirname(opts.manifest), { recursive: true });
    fs.writeFileSync(opts.manifest, manifestText);
  }
  console.log(`media-images: processed ${files.length} image(s) into ${opts.out}`);
  return 0;
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) {
  run(parseArgs(process.argv.slice(2))).then((c) => process.exit(c)).catch((e) => { console.error(`media-images: ${e.message}`); process.exit(1); });
}
