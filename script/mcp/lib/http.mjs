// Shared Web Fetch Streamable HTTP MCP handler for edge runtimes (adr:modootoday/20261225014503, 20261227073003, 20261229104504).
import { createAsyncHandler } from "./protocol.mjs";
import { protocolHeaders } from "./discover.mjs";
import { cacheResponseHeaders, computeWeakEtag, ifNoneMatchHit, isCacheableRpcResponse } from "./cache.mjs";
import { corsHeaders, originOk, validateProtocolHeader, validateSessionId } from "./origin.mjs";
import { prefersMarkdown } from "../../edge/markdown-negotiate.mjs";
import { MAX_PAGE_BYTES, MAX_REQ_BYTES, decodeUtf8, safeLink, safePath } from "./utf8.mjs";

const ASSET_EXT = /\.(?:css|m?js|json|xml|svg|png|jpe?g|webp|avif|gif|ico|woff2?|ttf|pdf|zip|txt|webmanifest)$/i;
const UPSTREAM_METHODS = new Set(["tools/call", "resources/list", "resources/read", "skills/list", "skills/get"]);
const jsonResp = (body, status = 200, extra = {}) => new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json; charset=utf-8", ...extra } });

function baseOrigin(req, env) {
  try { return new URL(env?.SITE_ORIGIN || req.url).origin; } catch { return null; }
}

const fetchSite = (env, origin, rel, init) => (env?.ASSETS?.fetch ? env.ASSETS.fetch(new Request(origin + rel, init)) : fetch(origin + rel, init));

async function readBoundedBytes(res, maxBytes = MAX_PAGE_BYTES) {
  if (!res.body || typeof res.body.getReader !== "function") {
    const buf = new Uint8Array(await res.arrayBuffer());
    return buf.byteLength > maxBytes ? { bytes: buf.subarray(0, maxBytes), truncated: true } : { bytes: buf, truncated: false };
  }
  const reader = res.body.getReader();
  const chunks = [];
  let total = 0;
  let truncated = false;
  try {
    while (true) {
      const { value, done } = await reader.read();
      if (done) { break; }
      if (!value || !value.byteLength) { continue; }
      const remain = maxBytes + 1 - total;
      if (value.byteLength >= remain) {
        chunks.push(value.subarray(0, remain));
        total += remain;
        truncated = true;
        await reader.cancel();
        break;
      }
      chunks.push(value);
      total += value.byteLength;
    }
  } finally {
    reader.releaseLock();
  }
  const out = new Uint8Array(Math.min(total, maxBytes));
  let offset = 0;
  for (const c of chunks) {
    if (offset >= out.byteLength) { break; }
    const take = Math.min(c.byteLength, out.byteLength - offset);
    out.set(c.subarray(0, take), offset);
    offset += take;
  }
  return { bytes: out, truncated };
}

export function createEdgeHandler({ serverName = "modootoday-edge-mcp", version = "1.0.0" } = {}) {
  async function handleMcp(req, env) {
    const ch = corsHeaders(req, env);
    if (req.method === "OPTIONS") { return new Response(null, { status: originOk(req, env) ? 204 : 403, headers: ch }); }
    if (req.method !== "POST") { return new Response("Method Not Allowed", { status: 405, headers: { allow: "POST, OPTIONS", ...ch } }); }
    if (!originOk(req, env)) { return jsonResp({ error: "Origin not allowed" }, 403, { vary: "Origin" }); }
    if (!validateSessionId(req).ok) {
      return jsonResp({ jsonrpc: "2.0", id: null, error: { code: -32600, message: "Invalid MCP-Session-Id header" } }, 400, ch);
    }
    const pv = validateProtocolHeader(req);
    if (!pv.ok) {
      return jsonResp({ jsonrpc: "2.0", id: null, error: { code: -32600, message: "Unsupported MCP-Protocol-Version" } }, 400, ch);
    }
    if (!String(req.headers.get("content-type") || "").toLowerCase().includes("application/json")) {
      return jsonResp({ error: "Content-Type must be application/json" }, 415, ch);
    }
    const cl = Number(req.headers.get("content-length") || "0");
    if (Number.isFinite(cl) && cl > MAX_REQ_BYTES) { return jsonResp({ error: "Payload too large" }, 413, ch); }
    const body = await readBoundedBytes(req, MAX_REQ_BYTES);
    if (body.truncated) { return jsonResp({ error: "Payload too large" }, 413, ch); }
    const raw = decodeUtf8(body.bytes);
    let msg;
    try { msg = JSON.parse(raw); } catch { return jsonResp({ jsonrpc: "2.0", id: null, error: { code: -32700, message: "Parse error" } }, 400, ch); }
    if (!msg || typeof msg !== "object" || msg.jsonrpc !== "2.0" || typeof msg.method !== "string") {
      return jsonResp({ jsonrpc: "2.0", id: msg?.id ?? null, error: { code: -32600, message: "Invalid Request" } }, 400, ch);
    }
    const { version: proto, headers: mh } = protocolHeaders(req, msg, ch);
    if (msg.method === "notifications/initialized" || msg.id === undefined) { return new Response(null, { status: 202, headers: mh }); }
    const origin = baseOrigin(req, env);
    if (UPSTREAM_METHODS.has(msg.method) && !origin) {
      return jsonResp({ jsonrpc: "2.0", id: msg.id, error: { code: -32603, message: "Upstream unavailable" } }, 502, mh);
    }
    const dispatch = createAsyncHandler({
      serverName, version, protocolVersion: proto,
      readBytes: async (rel, maxBytes = MAX_PAGE_BYTES) => {
        const res = await fetchSite(env, origin, rel);
        return res.ok ? readBoundedBytes(res, maxBytes) : null;
      },
    });
    try {
      const result = await dispatch(msg);
      if (result === null) { return new Response(null, { status: 202, headers: mh }); }
      const payload = JSON.stringify(result);
      if (isCacheableRpcResponse(msg.method, proto, result)) {
        const etag = computeWeakEtag(payload);
        const ch2 = cacheResponseHeaders(mh, etag);
        if (ifNoneMatchHit(req, etag)) { return new Response(null, { status: 304, headers: ch2 }); }
        return new Response(payload, { status: 200, headers: { "content-type": "application/json; charset=utf-8", ...ch2 } });
      }
      return new Response(payload, { status: 200, headers: { "content-type": "application/json; charset=utf-8", ...mh } });
    } catch {
      return jsonResp({ jsonrpc: "2.0", id: msg.id, error: { code: -32603, message: "Upstream error" } }, 502, mh);
    }
  }

  return async function fetchHandler(req, env) {
    let u; try { u = new URL(req.url); } catch { return new Response("Bad Request", { status: 400 }); }
    const p = safePath(u.pathname); if (!p) { return new Response("Bad Request", { status: 400 }); }
    if (p === "/mcp") { return handleMcp(req, env); }
    if (req.method !== "GET" && req.method !== "HEAD") { return new Response("Method Not Allowed", { status: 405, headers: { allow: "GET, HEAD" } }); }
    const origin = baseOrigin(req, env); if (!origin) { return new Response("Bad Gateway", { status: 502 }); }
    const isAsset = ASSET_EXT.test(p) || p.endsWith(".md");
    const twin = isAsset ? null : `${p.replace(/\/+$/, "")}/index.md`;
    const link = twin ? `<${safeLink(twin)}>; rel="alternate"; type="text/markdown", </llms.txt>; rel="describedby"; type="text/plain"` : `</llms.txt>; rel="describedby"; type="text/plain"`;
    const wantsMd = !isAsset && prefersMarkdown(req.headers.get("accept"));
    const cs = env?.CONTENT_SIGNAL ? String(env.CONTENT_SIGNAL).replace(/[\r\n]+/g, " ").trim() : "";
    try {
      if (wantsMd && twin) {
        const md = await fetchSite(env, origin, twin, { method: req.method });
        if (md.ok) {
          const mh = { "content-type": "text/markdown; charset=utf-8", vary: "Accept", link, ...(cs ? { "content-signal": cs } : {}) };
          return new Response(req.method === "HEAD" ? null : md.body, { status: 200, headers: mh });
        }
      }
      const res = await fetchSite(env, origin, p + u.search, { method: req.method });
      const h = new Headers(res.headers);
      if (!isAsset) {
        h.set("vary", [...new Set([...String(h.get("vary") || "").split(",").map((s) => s.trim()).filter(Boolean), "Accept"])].join(", "));
        h.set("link", link);
        if (cs) { h.set("content-signal", cs); }
      }
      return new Response(req.method === "HEAD" ? null : res.body, { status: res.status, headers: h });
    } catch { return new Response("Bad Gateway", { status: 502 }); }
  };
}
