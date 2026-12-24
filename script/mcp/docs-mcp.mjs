#!/usr/bin/env node
// Zero-dependency stdio JSON-RPC 2.0 MCP server for built modootoday sites (adr:modootoday/20261224084502).
// Usage: node script/mcp/docs-mcp.mjs [--site DIR]
import fs from "node:fs";
import path from "node:path";
import readline from "node:readline";

const MAX_PAGE_BYTES = 65536;
const MAX_LIMIT = 50;
const TOOLS = [
  { name: "search_docs", description: "Search built site pages and headings using Search v2 JSON shards.", inputSchema: { type: "object", properties: { query: { type: "string" }, lang: { type: "string" }, limit: { type: "integer", minimum: 1, maximum: MAX_LIMIT } }, required: ["query"] } },
  { name: "list_pages", description: "List pages from llms.txt (or search shards) with optional language and URL prefix filters.", inputSchema: { type: "object", properties: { lang: { type: "string" }, prefix: { type: "string" }, limit: { type: "integer", minimum: 1, maximum: MAX_LIMIT } } } },
  { name: "get_page", description: "Read a Markdown twin or text page strictly inside the built site root (byte-capped).", inputSchema: { type: "object", properties: { path: { type: "string" } }, required: ["path"] } },
];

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

function readShard(siteRoot, lang) {
  const safeLang = typeof lang === "string" && /^[A-Za-z]{2,8}(?:-[A-Za-z0-9]{2,8})?$/.test(lang) ? lang : "";
  const candidates = safeLang ? [`${safeLang}/search.json`, "search.json"] : ["search.json"];
  for (const rel of candidates) {
    const f = safeSiteFile(siteRoot, rel);
    if (!f) { continue; }
    try {
      const data = JSON.parse(fs.readFileSync(f, "utf8"));
      if (Array.isArray(data)) { return data; }
    } catch { /* try fallback */ }
  }
  return [];
}

function parseLlms(siteRoot) {
  const f = safeSiteFile(siteRoot, "llms.txt");
  if (!f) { return []; }
  const out = [];
  for (const line of fs.readFileSync(f, "utf8").split(/\r?\n/)) {
    const m = line.match(/^\s*-\s+\[([^\]]+)\]\(([^)\s]+)\)(?::\s*(.*))?$/);
    if (m) { out.push({ title: m[1].trim(), url: m[2].trim(), description: (m[3] || "").trim() }); }
  }
  return out;
}

function textResult(data, isError = false) {
  return { content: [{ type: "text", text: typeof data === "string" ? data : JSON.stringify(data, null, 2) }], ...(isError ? { isError: true } : {}) };
}

export function createServer(siteRoot) {
  const callTool = (name, args = {}) => {
    const limit = Math.min(MAX_LIMIT, Math.max(1, Number.isInteger(args.limit) ? args.limit : 10));
    if (name === "search_docs") {
      const q = typeof args.query === "string" ? args.query.trim().toLowerCase() : "";
      if (!q) { return textResult("query is required", true); }
      const words = q.split(/\s+/).filter(Boolean);
      const hits = readShard(siteRoot, args.lang).map((p) => {
        const title = String(p.title || ""), parent = String(p.parent || ""), text = String(p.text || "");
        const hay = `${parent} ${title} ${text}`.toLowerCase();
        if (!words.every((w) => hay.includes(w))) { return null; }
        const score = (title.toLowerCase().includes(q) ? 10 : 0) + (parent.toLowerCase().includes(q) ? 3 : 0);
        const idx = text.toLowerCase().indexOf(words[0]);
        const snippet = idx > -1 ? text.slice(Math.max(0, idx - 30), idx + 120).trim() : text.slice(0, 120).trim();
        return { score, url: p.url, title, parent, lang: p.lang || "", snippet };
      }).filter(Boolean).sort((a, b) => b.score - a.score || String(a.title).localeCompare(String(b.title))).slice(0, limit);
      return textResult(hits.map(({ score, ...rest }) => rest));
    }
    if (name === "list_pages") {
      const prefix = typeof args.prefix === "string" ? args.prefix : "";
      const lang = typeof args.lang === "string" ? args.lang.toLowerCase() : "";
      let items = parseLlms(siteRoot);
      if (!items.length) { items = readShard(siteRoot, args.lang).map((p) => ({ title: p.title, url: p.url, lang: p.lang || "" })); }
      items = items.filter((it) => (!prefix || String(it.url).startsWith(prefix)) && (!lang || !it.lang || String(it.lang).toLowerCase().startsWith(lang)));
      return textResult(items.slice(0, limit));
    }
    if (name === "get_page") {
      const raw = typeof args.path === "string" ? args.path.trim() : "";
      if (!raw || raw.includes("\0") || raw.includes("\\")) { return textResult("invalid path", true); }
      const p = raw.replace(/^\/+/, "").split("?")[0].split("#")[0];
      const cands = p.endsWith(".md") || p.endsWith(".txt") ? [p] : [`${p.replace(/\/+$/, "")}/index.md`, `${p.replace(/\/+$/, "")}.md`, `${p.replace(/\/+$/, "")}/index.txt`];
      for (const rel of cands.filter(Boolean)) {
        const file = safeSiteFile(siteRoot, rel);
        if (!file) { continue; }
        const fd = fs.openSync(file, "r");
        let n = 0;
        const buf = Buffer.alloc(MAX_PAGE_BYTES + 1);
        try { n = fs.readSync(fd, buf, 0, buf.length, 0); } finally { fs.closeSync(fd); }
        const body = buf.subarray(0, Math.min(n, MAX_PAGE_BYTES)).toString("utf8");
        return textResult(n > MAX_PAGE_BYTES ? `${body}\n\n[truncated at ${MAX_PAGE_BYTES} bytes]` : body);
      }
      return textResult(`page not found: ${raw}`, true);
    }
    return textResult(`unknown tool: ${name}`, true);
  };

  return function handle(msg) {
    if (!msg || typeof msg !== "object" || msg.jsonrpc !== "2.0" || typeof msg.method !== "string") {
      return { jsonrpc: "2.0", id: msg?.id ?? null, error: { code: -32600, message: "Invalid Request" } };
    }
    if (msg.method === "notifications/initialized" || msg.id === undefined) { return null; }
    if (msg.method === "initialize") {
      return { jsonrpc: "2.0", id: msg.id, result: { protocolVersion: "2025-03-26", capabilities: { tools: {} }, serverInfo: { name: "modootoday-docs-mcp", version: "1.0.0" } } };
    }
    if (msg.method === "tools/list") { return { jsonrpc: "2.0", id: msg.id, result: { tools: TOOLS } }; }
    if (msg.method === "tools/call") {
      const p = msg.params || {};
      if (typeof p.name !== "string") { return { jsonrpc: "2.0", id: msg.id, error: { code: -32602, message: "Missing tool name" } }; }
      return { jsonrpc: "2.0", id: msg.id, result: callTool(p.name, p.arguments || {}) };
    }
    return { jsonrpc: "2.0", id: msg.id, error: { code: -32601, message: `Method not found: ${msg.method}` } };
  };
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

if (import.meta.url === `file://${process.argv[1]}`) { main(process.argv.slice(2)); }
