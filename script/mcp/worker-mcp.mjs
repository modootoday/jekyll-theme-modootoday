// Zero-dep Cloudflare Worker: Streamable HTTP MCP (2025-03-26) + Accept: text/markdown (adr:modootoday/20261224135001).
const MAX_REQ_BYTES = 16384, MAX_PAGE_BYTES = 65536, MAX_LIMIT = 50, ENC = new TextEncoder();
const byteLen = (s) => ENC.encode(s).byteLength;
const safeLink = (s) => encodeURI(s).replace(/[<>;,"]/g, (c) => `%${c.charCodeAt(0).toString(16).toUpperCase()}`);
const ASSET_EXT = /\.(?:css|m?js|json|xml|svg|png|jpe?g|webp|avif|gif|ico|woff2?|ttf|pdf|zip|txt|webmanifest)$/i;
const TOOLS = [
  { name: "search_docs", description: "Search built site pages via Search v2 JSON shards.", inputSchema: { type: "object", properties: { query: { type: "string" }, lang: { type: "string" }, limit: { type: "integer", minimum: 1, maximum: MAX_LIMIT } }, required: ["query"] } },
  { name: "list_pages", description: "List pages from llms.txt (or search shards).", inputSchema: { type: "object", properties: { lang: { type: "string" }, prefix: { type: "string" }, limit: { type: "integer", minimum: 1, maximum: MAX_LIMIT } } } },
  { name: "get_page", description: "Read a published Markdown twin (byte-capped).", inputSchema: { type: "object", properties: { path: { type: "string" } }, required: ["path"] } },
];

export function safePath(raw) {
  if (typeof raw !== "string" || !raw) { return null; }
  let cur = raw.split("?")[0].split("#")[0];
  for (let i = 0; i < 3; i++) {
    let next;
    try { next = decodeURIComponent(cur); } catch { return null; }
    if (next === cur) { break; }
    cur = next;
  }
  if (/[\x00-\x1f\x7f\\]/.test(cur) || cur.startsWith("//") || cur.includes("://")) { return null; }
  const clean = cur.replace(/^\/+/, "");
  return clean && clean.split("/").some((s) => s === "." || s === "..") ? null : `/${clean}`;
}

const allowedOrigins = (env) => String(env?.ALLOWED_ORIGINS || "").split(",").map((s) => s.trim()).filter(Boolean);
const originOk = (req, env) => {
  const o = req.headers.get("origin");
  if (!o) { return true; }
  const allow = allowedOrigins(env);
  if (!allow.length) { try { return o === new URL(req.url).origin; } catch { return false; } }
  return allow.includes(o);
};
const corsHeaders = (req, env) => {
  const o = req.headers.get("origin");
  if (!o || !originOk(req, env)) { return {}; }
  return { "access-control-allow-origin": o, vary: "Origin", "access-control-allow-methods": "POST, OPTIONS", "access-control-allow-headers": "Content-Type" };
};
const baseOrigin = (req, env) => {
  try { return new URL(env?.SITE_ORIGIN || req.url).origin; } catch { return null; }
};
const fetchSite = (env, origin, rel, init) => (env?.ASSETS?.fetch ? env.ASSETS.fetch(new Request(origin + rel, init)) : fetch(origin + rel, init));
const jsonResp = (body, status = 200, extra = {}) => new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json; charset=utf-8", ...extra } });
const textResult = (data, isError = false) => ({ content: [{ type: "text", text: typeof data === "string" ? data : JSON.stringify(data, null, 2) }], ...(isError ? { isError: true } : {}) });

async function readShard(env, origin, lang) {
  const ok = typeof lang === "string" && /^[A-Za-z]{2,8}(?:-[A-Za-z0-9]{2,8})?$/.test(lang) ? lang : "";
  for (const p of ok ? [`/${ok}/search.json`, "/search.json"] : ["/search.json"]) {
    try { const r = await fetchSite(env, origin, p); if (r.ok) { const d = await r.json(); if (Array.isArray(d)) { return d; } } } catch { /* fallback */ }
  }
  return [];
}

async function callTool(env, origin, name, args = {}) {
  const limit = Math.min(MAX_LIMIT, Math.max(1, Number.isInteger(args.limit) ? args.limit : 10));
  if (name === "search_docs") {
    const q = typeof args.query === "string" ? args.query.trim().toLowerCase() : "";
    if (!q) { return textResult("query is required", true); }
    const words = q.split(/\s+/).filter(Boolean);
    const hits = (await readShard(env, origin, args.lang)).map((p) => {
      const t = String(p.title || ""), par = String(p.parent || ""), tx = String(p.text || "");
      const hay = `${par} ${t} ${tx}`.toLowerCase();
      if (!words.every((w) => hay.includes(w))) { return null; }
      const score = (t.toLowerCase().includes(q) ? 10 : 0) + (par.toLowerCase().includes(q) ? 3 : 0);
      const i = tx.toLowerCase().indexOf(words[0]);
      return { score, url: p.url, title: t, parent: par, lang: p.lang || "", snippet: i > -1 ? tx.slice(Math.max(0, i - 30), i + 120).trim() : tx.slice(0, 120).trim() };
    }).filter(Boolean).sort((a, b) => b.score - a.score || a.title.localeCompare(b.title)).slice(0, limit);
    return textResult(hits.map(({ score, ...rest }) => rest));
  }
  if (name === "list_pages") {
    const prefix = typeof args.prefix === "string" ? args.prefix : "";
    const lang = typeof args.lang === "string" ? args.lang.toLowerCase() : "";
    let items = [];
    try {
      const r = await fetchSite(env, origin, "/llms.txt");
      if (r.ok) {
        for (const line of (await r.text()).split(/\r?\n/)) {
          const m = line.match(/^\s*-\s+\[([^\]]+)\]\(([^)\s]+)\)(?::\s*(.*))?$/);
          if (m) { items.push({ title: m[1].trim(), url: m[2].trim(), description: (m[3] || "").trim() }); }
        }
      }
    } catch { /* fallback */ }
    if (!items.length) { items = (await readShard(env, origin, args.lang)).map((p) => ({ title: p.title, url: p.url, lang: p.lang || "" })); }
    return textResult(items.filter((it) => (!prefix || String(it.url).startsWith(prefix)) && (!lang || !it.lang || String(it.lang).toLowerCase().startsWith(lang))).slice(0, limit));
  }
  if (name === "get_page") {
    const p = safePath(typeof args.path === "string" ? args.path.trim() : "");
    if (!p) { return textResult("invalid path", true); }
    const noSlash = p.replace(/\/+$/, "");
    for (const rel of (p.endsWith(".md") || p.endsWith(".txt") ? [p] : [`${noSlash}/index.md`, `${noSlash}.md`, `${noSlash}/index.txt`])) {
      const r = await fetchSite(env, origin, rel);
      if (r.ok) {
        const txt = await r.text();
        return textResult(byteLen(txt) > MAX_PAGE_BYTES ? `${txt.slice(0, MAX_PAGE_BYTES)}\n\n[truncated at ${MAX_PAGE_BYTES} bytes]` : txt);
      }
    }
    return textResult(`page not found: ${p}`, true);
  }
  return textResult(`unknown tool: ${name}`, true);
}

async function handleMcp(req, env) {
  const ch = corsHeaders(req, env);
  if (req.method === "OPTIONS") { return new Response(null, { status: originOk(req, env) ? 204 : 403, headers: ch }); }
  if (req.method !== "POST") { return new Response("Method Not Allowed", { status: 405, headers: { allow: "POST, OPTIONS", ...ch } }); }
  if (!originOk(req, env)) { return jsonResp({ error: "Origin not allowed" }, 403); }
  if (!String(req.headers.get("content-type") || "").toLowerCase().includes("application/json")) { return jsonResp({ error: "Content-Type must be application/json" }, 415, ch); }
  const cl = Number(req.headers.get("content-length") || "0");
  if (Number.isFinite(cl) && cl > MAX_REQ_BYTES) { return jsonResp({ error: "Payload too large" }, 413, ch); }
  const raw = await req.text();
  if (byteLen(raw) > MAX_REQ_BYTES) { return jsonResp({ error: "Payload too large" }, 413, ch); }
  let msg;
  try { msg = JSON.parse(raw); } catch { return jsonResp({ jsonrpc: "2.0", id: null, error: { code: -32700, message: "Parse error" } }, 400, ch); }
  if (!msg || msg.jsonrpc !== "2.0" || typeof msg.method !== "string") { return jsonResp({ jsonrpc: "2.0", id: msg?.id ?? null, error: { code: -32600, message: "Invalid Request" } }, 400, ch); }
  if (msg.method === "notifications/initialized" || msg.id === undefined) { return new Response(null, { status: 202, headers: ch }); }
  if (msg.method === "initialize") { return jsonResp({ jsonrpc: "2.0", id: msg.id, result: { protocolVersion: "2025-03-26", capabilities: { tools: {} }, serverInfo: { name: "modootoday-edge-mcp", version: "1.0.0" } } }, 200, ch); }
  if (msg.method === "tools/list") { return jsonResp({ jsonrpc: "2.0", id: msg.id, result: { tools: TOOLS } }, 200, ch); }
  if (msg.method !== "tools/call" || typeof msg.params?.name !== "string") { return jsonResp({ jsonrpc: "2.0", id: msg.id, error: { code: msg.method === "tools/call" ? -32602 : -32601, message: "Unsupported method or params" } }, 200, ch); }
  const origin = baseOrigin(req, env);
  if (!origin) { return jsonResp({ jsonrpc: "2.0", id: msg.id, error: { code: -32603, message: "Upstream unavailable" } }, 502, ch); }
  try { return jsonResp({ jsonrpc: "2.0", id: msg.id, result: await callTool(env, origin, msg.params.name, msg.params.arguments || {}) }, 200, ch); }
  catch { return jsonResp({ jsonrpc: "2.0", id: msg.id, error: { code: -32603, message: "Upstream error" } }, 502, ch); }
}

export default {
  async fetch(req, env) {
    const u = new URL(req.url), p = safePath(u.pathname);
    if (!p) { return new Response("Bad Request", { status: 400 }); }
    if (p === "/mcp") { return handleMcp(req, env); }
    if (req.method !== "GET" && req.method !== "HEAD") { return new Response("Method Not Allowed", { status: 405, headers: { allow: "GET, HEAD" } }); }
    const origin = baseOrigin(req, env);
    if (!origin) { return new Response("Bad Gateway", { status: 502 }); }
    const isAsset = ASSET_EXT.test(p) || p.endsWith(".md");
    const twin = isAsset ? null : `${p.replace(/\/+$/, "")}/index.md`;
    const link = twin ? `<${safeLink(twin)}>; rel="alternate"; type="text/markdown", </llms.txt>; rel="describedby"; type="text/plain"` : `</llms.txt>; rel="describedby"; type="text/plain"`;
    const wantsMd = !isAsset && String(req.headers.get("accept") || "").toLowerCase().includes("text/markdown");
    try {
      if (wantsMd && twin) {
        const md = await fetchSite(env, origin, twin, { method: req.method });
        if (md.ok) { return new Response(req.method === "HEAD" ? null : md.body, { status: 200, headers: { "content-type": "text/markdown; charset=utf-8", vary: "Accept", link } }); }
      }
      const res = await fetchSite(env, origin, p + u.search, { method: req.method });
      const h = new Headers(res.headers);
      if (!isAsset) { h.set("vary", "Accept"); h.set("link", link); }
      return new Response(req.method === "HEAD" ? null : res.body, { status: res.status, headers: h });
    } catch { return new Response("Bad Gateway", { status: 502 }); }
  },
};
