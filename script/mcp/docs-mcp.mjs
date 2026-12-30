#!/usr/bin/env node
// Zero-dependency stdio JSON-RPC 2.0 MCP server for built modootoday sites (adr:modootoday/20261224084502, 20261225014503).
// Usage: node script/mcp/docs-mcp.mjs [--site DIR]
import fs from "node:fs";
import path from "node:path";
import readline from "node:readline";
import { pathToFileURL } from "node:url";
import { createSyncHandler } from "./lib/protocol.mjs";
import { MAX_PAGE_BYTES } from "./lib/utf8.mjs";

function safeSiteFile(siteRoot, rel) {
  if (typeof rel !== "string" || !rel || rel.includes("\0") || rel.includes("\\")) { return null; }
  const clean = rel.replace(/^\/+/, "").split("?")[0].split("#")[0];
  if (!clean) { return null; }
  const segs = clean.split("/");
  if (segs.some((s) => !s || s === "." || s === "..")) { return null; }
  let rootReal;
  try { rootReal = fs.realpathSync(siteRoot); } catch { return null; }
  let cur = rootReal;
  for (const seg of segs) {
    cur = path.join(cur, seg);
    let st;
    try { st = fs.lstatSync(cur); } catch { return null; }
    if (st.isSymbolicLink()) { return null; }
  }
  let real;
  try { real = fs.realpathSync(cur); } catch { return null; }
  if (!real.startsWith(rootReal + path.sep)) { return null; }
  return fs.statSync(real).isFile() ? real : null;
}

function readSiteBytes(siteRoot, rel, maxBytes = MAX_PAGE_BYTES) {
  const file = safeSiteFile(siteRoot, rel);
  if (!file) { return null; }
  const fd = fs.openSync(file, "r");
  const buf = Buffer.alloc(maxBytes + 1);
  let total = 0;
  try {
    while (total < buf.length) {
      const n = fs.readSync(fd, buf, total, buf.length - total, total);
      if (n <= 0) { break; }
      total += n;
    }
  } finally {
    fs.closeSync(fd);
  }
  return { bytes: buf.subarray(0, Math.min(total, maxBytes)), truncated: total > maxBytes };
}

export function createServer(siteRoot, opts = {}) {
  return createSyncHandler({
    serverName: "modootoday-docs-mcp",
    protocolVersion: opts?.protocolVersion,
    readBytes: (rel, maxBytes) => readSiteBytes(siteRoot, rel, maxBytes),
  });
}

function main(argv) {
  let site = "docs/_site";
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === "--site" && argv[i + 1]) { site = argv[++i]; }
    else { process.stderr.write("usage: docs-mcp.mjs [--site DIR]\n"); process.exit(2); }
  }
  const handle = createServer(path.resolve(site));
  const rl = readline.createInterface({ input: process.stdin, crlfDelay: Infinity });
  rl.on("line", (line) => {
    if (!line.trim()) { return; }
    let res;
    try { res = handle(JSON.parse(line)); } catch { res = { jsonrpc: "2.0", id: null, error: { code: -32700, message: "Parse error" } }; }
    if (res) { process.stdout.write(`${JSON.stringify(res)}\n`); }
  });
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) { main(process.argv.slice(2)); }
