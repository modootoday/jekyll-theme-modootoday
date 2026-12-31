#!/usr/bin/env node
// Zero-dependency deterministic Brotli (q11) + Gzip (level 9) precompressor for static _site/ outputs.
// Usage: node script/assets/precompress.mjs --site DIR [--min-bytes N] [--json]
// Rejects symlinks and skips incompressible binaries; writes .br/.gz sidecars only when saving >= 5% and >= 64 B.
import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";
import { pathToFileURL } from "node:url";

const COMPRESSIBLE = new Set([".html", ".htm", ".css", ".js", ".mjs", ".svg", ".json", ".xml", ".txt", ".md", ".webmanifest"]);
const INCOMPRESSIBLE = new Set([".webp", ".avif", ".png", ".jpg", ".jpeg", ".gif", ".ico", ".woff", ".woff2", ".pdf", ".zip", ".gz", ".br", ".mp3", ".mp4"]);
const MIN_SAVING_PCT = 5;
const MIN_SAVING_BYTES = 64;

export function gzipDeterministic(buf) {
  const out = Buffer.from(zlib.gzipSync(buf, { level: 9 }));
  if (out.length >= 10) { out[4] = 0; out[5] = 0; out[6] = 0; out[7] = 0; out[9] = 3; }
  return out;
}

export function brotliDeterministic(buf) {
  return zlib.brotliCompressSync(buf, {
    params: {
      [zlib.constants.BROTLI_PARAM_MODE]: zlib.constants.BROTLI_MODE_TEXT,
      [zlib.constants.BROTLI_PARAM_QUALITY]: 11,
      [zlib.constants.BROTLI_PARAM_SIZE_HINT]: buf.length,
    },
  });
}

function shouldKeep(rawLen, compLen) {
  const saved = rawLen - compLen;
  return saved >= MIN_SAVING_BYTES && (saved * 100) / rawLen >= MIN_SAVING_PCT;
}

function walkFiles(root, dir, out = []) {
  for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, ent.name);
    const st = fs.lstatSync(full);
    if (st.isSymbolicLink()) { throw new Error(`refusing symlink: ${full}`); }
    if (!path.resolve(full).startsWith(root + path.sep)) { throw new Error(`path escape: ${full}`); }
    if (st.isDirectory()) { walkFiles(root, full, out); }
    else if (st.isFile()) { out.push(full); }
  }
  return out.sort();
}

export function precompressSite(siteDir, { minBytes = 256 } = {}) {
  if (fs.lstatSync(siteDir).isSymbolicLink()) { throw new Error(`refusing symlink site dir: ${siteDir}`); }
  const root = fs.realpathSync(siteDir);
  let files = 0; let rawBytes = 0; let gzipBytes = 0; let brotliBytes = 0; let gzWritten = 0; let brWritten = 0;
  for (const file of walkFiles(root, root)) {
    const ext = path.extname(file).toLowerCase();
    if (INCOMPRESSIBLE.has(ext) || !COMPRESSIBLE.has(ext)) { continue; }
    const raw = fs.readFileSync(file);
    if (raw.length < minBytes) { continue; }
    files++; rawBytes += raw.length;
    const gz = gzipDeterministic(raw);
    if (shouldKeep(raw.length, gz.length)) {
      fs.writeFileSync(`${file}.gz`, gz);
      gzipBytes += gz.length; gzWritten++;
    } else { gzipBytes += raw.length; }
    const br = brotliDeterministic(raw);
    if (shouldKeep(raw.length, br.length)) {
      fs.writeFileSync(`${file}.br`, br);
      brotliBytes += br.length; brWritten++;
    } else { brotliBytes += raw.length; }
  }
  const pct = (c) => (rawBytes ? Number(((rawBytes - c) * 100 / rawBytes).toFixed(1)) : 0);
  return { files, gzWritten, brWritten, rawBytes, gzipBytes, brotliBytes, gzipSavedPct: pct(gzipBytes), brotliSavedPct: pct(brotliBytes) };
}

if (process.argv[1] && pathToFileURL(path.resolve(process.argv[1])).href === import.meta.url) {
  const args = process.argv.slice(2);
  let site = ""; let minBytes = 256; let asJson = false;
  for (let i = 0; i < args.length; i++) {
    if (args[i] === "--site" && args[i + 1]) { site = args[++i]; }
    else if (args[i] === "--min-bytes" && args[i + 1]) { minBytes = Number(args[++i]); }
    else if (args[i] === "--json") { asJson = true; }
    else { console.error("usage: precompress.mjs --site DIR [--min-bytes N] [--json]"); process.exit(2); }
  }
  if (!site || !Number.isFinite(minBytes) || minBytes < 0) { console.error("invalid arguments"); process.exit(2); }
  const res = precompressSite(site, { minBytes });
  console.log(asJson ? JSON.stringify(res) : `precompress: ${res.files} files, raw ${res.rawBytes} B, gz ${res.gzipBytes} B (-${res.gzipSavedPct}%, ${res.gzWritten} written), br ${res.brotliBytes} B (-${res.brotliSavedPct}%, ${res.brWritten} written)`);
}
