#!/usr/bin/env node
// Zero-dependency PR checklist formatter for modootoday-check --doc-drift --report=json (adr:modootoday/20261231050004).
// Usage: node script/ci/doc-drift-comment.mjs --report FILE [--changed FILE] [--out FILE]
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";

export const MARKER = "<!-- modootoday-doc-drift -->";

export function escMd(s) {
  return String(s ?? "").replace(/[\\`*_{}[\]()#+\-.!|<>]/g, (ch) => `\\${ch}`).replace(/\r?\n/g, " ");
}

function escCode(s) {
  return String(s ?? "").replace(/`/g, "'").replace(/[\x00-\x1f\x7f]/g, " ");
}

function safeWriteUtf8(filePath, content) {
  const resolved = path.resolve(filePath);
  try {
    const st = fs.lstatSync(resolved);
    if (st.isSymbolicLink() || !st.isFile()) { throw new Error(`refusing symlink output: ${filePath}`); }
  } catch (err) {
    if (err?.code !== "ENOENT") { throw err; }
  }
  const flags = fs.constants.O_WRONLY | fs.constants.O_CREAT | fs.constants.O_TRUNC | (fs.constants.O_NOFOLLOW || 0);
  const fd = fs.openSync(resolved, flags, 0o644);
  try { fs.writeFileSync(fd, content, "utf8"); } finally { fs.closeSync(fd); }
}

function safeReadUtf8(filePath) {
  const resolved = path.resolve(filePath);
  const st = fs.lstatSync(resolved);
  if (st.isSymbolicLink() || !st.isFile()) { throw new Error(`refusing non-regular or symlink input: ${filePath}`); }
  return fs.readFileSync(resolved, "utf8");
}

function section(title, items) {
  if (!items.length) { return []; }
  return [`### ${title} (${items.length})`, "", ...items.map((x) => `- [ ] ${x}`), ""];
}

export function buildDriftComment(report = {}, changedFiles = []) {
  const drift = report.doc_drift || report;
  const missingPaths = Array.isArray(drift.missing_paths) ? drift.missing_paths : [];
  const unknownFlags = Array.isArray(drift.unknown_flags) ? drift.unknown_flags : [];
  const missingSymbols = Array.isArray(drift.missing_symbols) ? drift.missing_symbols : [];
  const stale = Array.isArray(report.stale_pages) ? report.stale_pages : (Array.isArray(report.freshness?.stale) ? report.freshness.stale : []);
  const changed = Array.isArray(changedFiles) ? changedFiles.map((f) => String(f || "").trim()).filter(Boolean) : [];
  const total = missingPaths.length + unknownFlags.length + missingSymbols.length + stale.length;

  const lines = [MARKER, "## Documentation drift check", ""];
  if (total === 0) {
    lines.push("No documentation drift or stale pages detected.", "");
    if (changed.length) {
      lines.push(...section("Changed files reviewed", changed.slice(0, 20).map((f) => `\`${escCode(f)}\``)));
    }
    lines.push("_Automated read-only checklist — no files were modified._");
    return lines.join("\n") + "\n";
  }

  lines.push(`Found **${total}** item(s) requiring human review.`, "");
  lines.push(...section("Missing documented paths", missingPaths.map((x) => `\`${escCode(typeof x === "string" ? x : x?.path || JSON.stringify(x))}\``)));
  lines.push(...section("Unknown CLI flags", unknownFlags.map((x) => `\`${escCode(typeof x === "string" ? x : x?.flag || JSON.stringify(x))}\``)));
  lines.push(...section("Missing manifest symbols", missingSymbols.map((x) => `\`${escCode(typeof x === "string" ? x : x?.symbol || JSON.stringify(x))}\``)));
  lines.push(...section("Stale pages", stale.map((x) => `\`${escCode(typeof x === "string" ? x : x?.path || JSON.stringify(x))}\``)));
  lines.push(...section("Changed source files to verify", changed.slice(0, 30).map((f) => `\`${escCode(f)}\``)));
  lines.push("_Automated read-only checklist — review and update docs manually; this workflow never auto-commits prose._");
  return lines.join("\n") + "\n";
}

if (process.argv[1] && pathToFileURL(path.resolve(process.argv[1])).href === import.meta.url) {
  const args = process.argv.slice(2);
  let reportFile = "", changedFile = "", outFile = "";
  for (let i = 0; i < args.length; i++) {
    if (args[i] === "--report" && args[i + 1]) { reportFile = args[++i]; }
    else if (args[i] === "--changed" && args[i + 1]) { changedFile = args[++i]; }
    else if (args[i] === "--out" && args[i + 1]) { outFile = args[++i]; }
    else { console.error("usage: doc-drift-comment.mjs --report FILE [--changed FILE] [--out FILE]"); process.exit(2); }
  }
  if (!reportFile) { console.error("missing --report FILE"); process.exit(2); }
  const report = JSON.parse(safeReadUtf8(reportFile));
  const changed = changedFile ? safeReadUtf8(changedFile).split(/\r?\n/).filter(Boolean) : [];
  const md = buildDriftComment(report, changed);
  if (outFile) {
    safeWriteUtf8(outFile, md);
  } else {
    process.stdout.write(md);
  }
}
