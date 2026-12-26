#!/usr/bin/env node
// Opt-in deterministic OpenGraph 1200x630 SVG social card generator (adr:modootoday/20261223091505).
// Pure Node stdlib: XML-escapes all text, zero external fonts/network, supports --check drift detection.
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";

const USAGE = "usage: node script/media/og-cards.mjs --src MANIFEST.json --out DIR [--width 1200] [--height 630] [--bg #0f172a] [--fg #f8fafc] [--accent #2563eb] [--check]";

const escXml = (s) => String(s || "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&apos;" }[c]));

export function parseArgs(argv) {
  const opts = { width: 1200, height: 630, bg: "#0f172a", fg: "#f8fafc", accent: "#2563eb", check: false, help: false };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === "--help" || a === "-h") { opts.help = true; }
    else if (a === "--src") { opts.src = argv[++i]; }
    else if (a === "--out") { opts.out = argv[++i]; }
    else if (a === "--width") { opts.width = Number(argv[++i]); }
    else if (a === "--height") { opts.height = Number(argv[++i]); }
    else if (a === "--bg") { opts.bg = argv[++i]; }
    else if (a === "--fg") { opts.fg = argv[++i]; }
    else if (a === "--accent") { opts.accent = argv[++i]; }
    else if (a === "--check") { opts.check = true; }
    else { throw new Error(`unknown flag: ${a}\n${USAGE}`); }
  }
  if (!opts.help && (!opts.src || !opts.out)) { throw new Error(USAGE); }
  return opts;
}

const hasCjk = (s) => /[\u3000-\u9fff\uac00-\ud7af]/.test(String(s || ""));

export function wrapLines(text, maxChars = 34, maxLines = 3) {
  const raw = String(text || "").trim();
  if (!raw) { return []; }
  const units = hasCjk(raw) ? [...raw] : raw.split(/\s+/).filter(Boolean);
  const sep = hasCjk(raw) ? "" : " ";
  const limit = hasCjk(raw) ? Math.max(8, Math.floor(maxChars * 0.65)) : maxChars;
  const lines = [];
  let cur = "";
  for (const u of units) {
    const next = cur ? `${cur}${sep}${u}` : u;
    if (next.length <= limit || !cur) { cur = next; }
    else { lines.push(cur); cur = u; }
    if (lines.length === maxLines - 1 && cur.length > limit) { break; }
  }
  if (cur && lines.length < maxLines) { lines.push(cur); }
  const full = units.join(sep);
  return lines.map((l, i) => (i === maxLines - 1 && full.length > lines.join(sep).length ? `${l.slice(0, limit - 1)}…` : l));
}

export function renderCardSvg(card, opts) {
  const w = opts.width, h = opts.height;
  const titleLines = wrapLines(card.title, 30, 3);
  const titleSvg = titleLines.map((l, i) => `<text x="72" y="${250 + i * 74}" fill="${escXml(opts.fg)}" font-family="system-ui, -apple-system, sans-serif" font-size="60" font-weight="700">${escXml(l)}</text>`).join("\n");
  const subLines = card.subtitle ? wrapLines(card.subtitle, 54, 2) : [];
  const sub = subLines.map((l, i) => `<text x="72" y="${275 + titleLines.length * 74 + i * 40}" fill="${escXml(opts.fg)}" fill-opacity="0.78" font-family="system-ui, -apple-system, sans-serif" font-size="30">${escXml(l)}</text>`).join("\n");
  const site = card.site ? `<text x="72" y="${h - 72}" fill="${escXml(opts.fg)}" fill-opacity="0.88" font-family="system-ui, -apple-system, sans-serif" font-size="28" font-weight="600">${escXml(card.site)}</text>` : "";
  return [
    `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" role="img" aria-label="${escXml(card.title)}">`,
    `<rect width="${w}" height="${h}" fill="${escXml(opts.bg)}"/>`,
    `<rect x="0" y="0" width="${w}" height="12" fill="${escXml(opts.accent)}"/>`,
    titleSvg,
    sub,
    site,
    "</svg>\n",
  ].filter(Boolean).join("\n");
}

function safeSlug(slug) {
  const s = String(slug || "").toLowerCase().replace(/[^a-z0-9/_-]+/g, "-").replace(/^\/+|\/+$/g, "");
  if (!s || s.split("/").includes("..")) { throw new Error(`invalid card slug: ${JSON.stringify(slug)}`); }
  return s;
}

export function run(opts) {
  if (opts.help) { console.log(USAGE); return 0; }
  const cards = JSON.parse(fs.readFileSync(opts.src, "utf8"));
  if (!Array.isArray(cards)) { throw new Error("manifest must be a JSON array of {slug, title, subtitle?, site?}"); }
  const drift = [];
  for (const card of cards) {
    const dest = path.join(opts.out, `${safeSlug(card.slug)}.svg`);
    const svg = renderCardSvg(card, opts);
    if (opts.check) {
      if (!fs.existsSync(dest) || fs.readFileSync(dest, "utf8") !== svg) { drift.push(path.relative(opts.out, dest)); }
    } else {
      fs.mkdirSync(path.dirname(dest), { recursive: true });
      fs.writeFileSync(dest, svg);
    }
  }
  if (opts.check && drift.length) { console.error(`og-cards: drift detected:\n  ${drift.join("\n  ")}`); return 1; }
  console.log(`og-cards: ${opts.check ? "ok" : "wrote"} ${cards.length} card(s)`);
  return 0;
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) {
  try { process.exit(run(parseArgs(process.argv.slice(2)))); }
  catch (e) { console.error(`og-cards: ${e.message}`); process.exit(1); }
}
