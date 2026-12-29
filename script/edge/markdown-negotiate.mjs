// Zero-dependency edge Markdown negotiation core (adr:modootoday/20261225233501).
// Serves pre-built .md twins when Accept prefers text/markdown over text/html.
import { buildEdgeHeaders, mergeLinkHeaders } from "./headers.mjs";

export function estimateMarkdownTokens(text) {
  let ascii = 0;
  let nonAscii = 0;
  for (const ch of String(text || "")) {
    if (ch.codePointAt(0) < 128) { ascii += 1; } else { nonAscii += 1; }
  }
  return Math.ceil(ascii / 4 + nonAscii / 1.5);
}

export function parseAccept(header) {
  if (!header || typeof header !== "string") { return []; }
  const out = [];
  for (const part of header.split(",")) {
    const segs = part.split(";").map((s) => s.trim()).filter(Boolean);
    if (!segs.length) { continue; }
    const type = segs[0].toLowerCase();
    let q = 1;
    let valid = true;
    for (let i = 1; i < segs.length; i += 1) {
      const m = /^q=([0-9]+(?:\.[0-9]+)?)$/i.exec(segs[i]);
      if (m) {
        q = Number(m[1]);
        if (!Number.isFinite(q) || q < 0 || q > 1) { valid = false; }
      }
    }
    if (valid) { out.push({ type, q }); }
  }
  return out;
}

function qualityFor(entries, target) {
  const [tMain] = target.split("/");
  let bestSpec = -1;
  let bestQ = 0;
  for (const { type, q } of entries) {
    let spec = -1;
    if (type === target) { spec = 2; }
    else if (type === `${tMain}/*`) { spec = 1; }
    else if (type === "*/*") { spec = 0; }
    if (spec > bestSpec || (spec === bestSpec && q > bestQ)) {
      bestSpec = spec;
      bestQ = q;
    }
  }
  return { explicit: bestSpec === 2, q: bestSpec >= 0 ? bestQ : 0 };
}

export function prefersMarkdown(acceptHeader) {
  const entries = parseAccept(acceptHeader);
  if (!entries.length) { return false; }
  const md = qualityFor(entries, "text/markdown");
  const html = qualityFor(entries, "text/html");
  if (!md.explicit || md.q <= 0) { return false; }
  return md.q > html.q;
}

export function isUnsafePath(rawPath) {
  if (typeof rawPath !== "string" || !rawPath.startsWith("/")) { return true; }
  if (rawPath.includes("\\") || rawPath.includes("\0") || rawPath.includes("//")) { return true; }
  let decoded = rawPath;
  try { decoded = decodeURIComponent(rawPath); } catch { return true; }
  if (decoded.includes("\\") || decoded.includes("\0") || decoded.includes("//")) { return true; }
  return decoded.split("/").some((s) => s === "." || s === "..");
}

export function mapMarkdownCandidates(pathname) {
  if (isUnsafePath(pathname)) { return null; }
  if (pathname.endsWith(".md")) { return []; }
  if (pathname === "/") { return ["/index.md"]; }
  if (pathname.endsWith("/")) { return [`${pathname}index.md`]; }
  const last = pathname.slice(pathname.lastIndexOf("/") + 1);
  if (last.includes(".")) {
    return last.endsWith(".html") ? [`${pathname.slice(0, -5)}.md`, `${pathname.slice(0, -5)}/index.md`] : [];
  }
  return [`${pathname}/index.md`, `${pathname}.md`];
}

export function mergeVary(existing) {
  const vals = new Set(String(existing || "").split(",").map((s) => s.trim()).filter(Boolean));
  vals.add("Accept");
  return [...vals].join(", ");
}

export function withVaryAccept(response) {
  const headers = new Headers(response.headers);
  headers.set("Vary", mergeVary(headers.get("vary")));
  return new Response(response.body, { status: response.status, statusText: response.statusText, headers });
}

function safeLinkPath(pathname) {
  return String(pathname || "/").replace(/[\r\n\x00-\x1f\x7f\s<>"]/g, "");
}

function rawPathname(rawUrl) {
  const afterScheme = String(rawUrl || "").replace(/^[a-zA-Z][a-zA-Z0-9+.-]*:\/\/[^/?#]*/, "");
  return afterScheme.split(/[?#]/, 1)[0] || "/";
}

export async function negotiateMarkdown(request, fetchAsset, options = {}) {
  const method = String(request.method || "GET").toUpperCase();
  if (method !== "GET" && method !== "HEAD") { return null; }
  if (!prefersMarkdown(request.headers.get("accept"))) { return null; }
  if (isUnsafePath(rawPathname(request.url))) {
    return new Response("Bad Request", { status: 400, headers: { "Content-Type": "text/plain; charset=utf-8" } });
  }
  const url = new URL(request.url);
  if (isUnsafePath(url.pathname)) {
    return new Response("Bad Request", { status: 400, headers: { "Content-Type": "text/plain; charset=utf-8" } });
  }
  const cands = mapMarkdownCandidates(url.pathname);
  if (!cands || !cands.length) { return null; }
  for (const cand of cands) {
    const res = await fetchAsset(cand);
    if (!res || !res.ok) { continue; }
    const ct = String(res.headers?.get("content-type") || "").toLowerCase();
    if (ct.includes("text/html")) { continue; }
    const headers = new Headers();
    headers.set("Content-Type", "text/markdown; charset=utf-8");
    headers.set("Vary", mergeVary(res.headers?.get("vary")));
    const altLink = `<${safeLinkPath(url.pathname)}>; rel="alternate"; type="text/html"`;
    const baseOpts = options.headers && typeof options.headers === "object" ? options.headers : {};
    const extra = buildEdgeHeaders({
      ...baseOpts,
      contentUsage: baseOpts.contentUsage ?? options.contentUsage,
      contentSignal: baseOpts.contentSignal ?? options.contentSignal,
      useAsDictionary: baseOpts.useAsDictionary ?? options.useAsDictionary,
    });
    headers.set("Link", extra.Link ? mergeLinkHeaders(altLink, extra.Link) : altLink);
    for (const [k, v] of Object.entries(extra)) {
      if (k !== "Link") { headers.set(k, v); }
    }
    const body = await res.text();
    headers.set("x-markdown-tokens", String(estimateMarkdownTokens(body)));
    return new Response(method === "HEAD" ? null : body, { status: 200, headers });
  }
  return null;
}