#!/usr/bin/env node
// Deterministic content-hashed ESM manifest generator and verifier (adr:modootoday/20261221165344).
// Usage: node script/assets/esm-manifest.mjs [--write | --check] [--root DIR]
// Zero inline <script type="importmap">; Track A (GitHub Pages) and Track B (Jekyll 4) compatible.
import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";

const DEFAULT_ROOT = path.resolve(path.dirname(new URL(import.meta.url).pathname), "../..");
const STATIC_IMPORT = /^\s*(?:import|export)\s*(?:[\w$*{}\s,]+from\s*)?["'](\.{1,2}\/[^"']+)["']/gm;
const DYNAMIC_IMPORT = /\bimport\s*\(\s*["'](\.{1,2}\/[^"']+)["']\s*\)/g;
const REG_JS = /\|(\/assets\/js\/modootoday\/[^|\s]+\.js)\|/g;
const PRECACHE_JS = /"(\/assets\/js\/modootoday\/[^"]+\.js)"/g;

function walkJs(dir, out = []) {
  for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, ent.name);
    if (ent.isDirectory()) { walkJs(full, out); }
    else if (ent.name.endsWith(".js")) { out.push(full); }
  }
  return out.sort();
}

function sha12(buf) {
  return crypto.createHash("sha256").update(buf).digest("hex").slice(0, 12);
}

function extractDeps(src, webPath, allSet, errors) {
  const dir = path.posix.dirname(webPath);
  const found = new Set();
  for (const re of [STATIC_IMPORT, DYNAMIC_IMPORT]) {
    re.lastIndex = 0;
    let m;
    while ((m = re.exec(src))) {
      const target = path.posix.normalize(path.posix.join(dir, m[1]));
      if (!allSet.has(target)) {
        errors.push(`${webPath}: unresolved module import ${m[1]} -> ${target}`);
      } else {
        found.add(target);
      }
    }
  }
  return [...found].sort();
}

function collectRefs(file, re) {
  const txt = fs.readFileSync(file, "utf8");
  return [...new Set([...txt.matchAll(re)].map((m) => m[1]))].sort();
}

export function buildManifest(root = DEFAULT_ROOT) {
  const jsRoot = path.join(root, "assets/js/modootoday");
  const files = walkJs(jsRoot);
  const webPaths = files.map((f) => "/" + path.relative(root, f).split(path.sep).join("/"));
  const allSet = new Set(webPaths);
  const errors = [];
  const modules = {};
  for (let i = 0; i < files.length; i++) {
    const raw = fs.readFileSync(files[i]);
    const wp = webPaths[i];
    const deps = extractDeps(raw.toString("utf8"), wp, allSet, errors);
    modules[wp] = { hash: sha12(raw), bytes: raw.byteLength, ...(deps.length ? { deps } : {}) };
  }
  const regFile = path.join(root, "_includes/modootoday/assets/registry.html");
  if (fs.existsSync(regFile)) {
    for (const ref of collectRefs(regFile, REG_JS)) {
      if (!allSet.has(ref)) { errors.push(`registry.html: missing ESM module ${ref}`); }
    }
  }
  const pcFile = path.join(root, "_includes/modootoday/pwa/precache.html");
  if (fs.existsSync(pcFile)) {
    for (const ref of collectRefs(pcFile, PRECACHE_JS)) {
      if (!allSet.has(ref)) { errors.push(`precache.html: missing ESM module ${ref}`); }
    }
  }
  return { manifest: { schema: 1, modules }, errors };
}

export function formatManifest(manifest) {
  return `${JSON.stringify(manifest, null, 2)}\n`;
}

function main(argv) {
  let mode = "check";
  let root = DEFAULT_ROOT;
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === "--write") { mode = "write"; }
    else if (argv[i] === "--check") { mode = "check"; }
    else if (argv[i] === "--root" && argv[i + 1]) { root = path.resolve(argv[++i]); }
    else { console.error(`usage: esm-manifest.mjs [--write | --check] [--root DIR]`); process.exit(2); }
  }
  const { manifest, errors } = buildManifest(root);
  if (errors.length) {
    for (const e of errors) { console.error(`esm-manifest: ${e}`); }
    process.exit(1);
  }
  const outPath = path.join(root, "_data/esm_manifest.json");
  const expected = formatManifest(manifest);
  if (mode === "write") {
    fs.mkdirSync(path.dirname(outPath), { recursive: true });
    fs.writeFileSync(outPath, expected, "utf8");
    console.log(`esm-manifest: wrote ${Object.keys(manifest.modules).length} modules to _data/esm_manifest.json`);
    return;
  }
  const actual = fs.existsSync(outPath) ? fs.readFileSync(outPath, "utf8") : "";
  if (actual !== expected) {
    console.error("esm-manifest: _data/esm_manifest.json is out of date; run node script/assets/esm-manifest.mjs --write");
    process.exit(1);
  }
  console.log(`esm-manifest: OK (${Object.keys(manifest.modules).length} modules)`);
}

if (import.meta.url === `file://${process.argv[1]}`) {
  main(process.argv.slice(2));
}
