// Pure tool execution and resource listing helpers (adr:modootoday/20261225014503).
import { HTTP_METHODS, extractOutline, mimeForPath, textResult, toResourceUri } from "./capabilities.mjs";
import { MAX_LIMIT, safeLang, safePath } from "./utf8.mjs";

export const API_SPEC_CANDIDATES = ["/openapi.json", "/api/openapi.json", "/api-docs/openapi.json"];

export function normalizeLimit(args = {}) {
  return Math.min(MAX_LIMIT, Math.max(1, Number.isInteger(args.limit) ? args.limit : 10));
}

export function shardCandidates(lang) {
  const ok = safeLang(lang);
  return ok ? [`/${ok}/search.json`, `/search-${ok}.json`, "/search.json"] : ["/search.json"];
}

export function pageCandidates(raw) {
  const safe = safePath(typeof raw === "string" ? raw.trim() : "");
  if (!safe) { return null; }
  const clean = safe.replace(/\/+$/, "");
  if (!clean) { return ["/index.md", "/index.txt"]; }
  if (safe.endsWith(".md") || safe.endsWith(".txt")) { return [safe]; }
  return [`${clean}/index.md`, `${clean}.md`, `${clean}/index.txt`];
}

function makeSnippet(text, needle) {
  const idx = text.toLowerCase().indexOf(needle);
  return idx > -1 ? text.slice(Math.max(0, idx - 30), idx + 120).trim() : text.slice(0, 120).trim();
}

export function runSearchDocs(shard, args = {}) {
  const q = typeof args.query === "string" ? args.query.trim().toLowerCase() : "";
  if (!q) { return textResult("query is required", true); }
  const words = q.split(/\s+/).filter(Boolean);
  const limit = normalizeLimit(args);
  const hits = (Array.isArray(shard) ? shard : []).map((p) => {
    const title = String(p.title || ""), parent = String(p.parent || ""), text = String(p.text || "");
    const hay = `${parent} ${title} ${text}`.toLowerCase();
    if (!words.every((w) => hay.includes(w))) { return null; }
    const score = (title.toLowerCase().includes(q) ? 10 : 0) + (parent.toLowerCase().includes(q) ? 3 : 0);
    return { score, url: p.url, title, parent, lang: p.lang || "", snippet: makeSnippet(text, words[0]) };
  }).filter(Boolean).sort((a, b) => b.score - a.score || String(a.title).localeCompare(String(b.title))).slice(0, limit);
  return textResult(hits.map(({ score, ...rest }) => rest));
}

export function runListPages(llmsItems, shard, args = {}) {
  const prefix = typeof args.prefix === "string" ? args.prefix : "";
  const lang = typeof args.lang === "string" ? args.lang.toLowerCase() : "";
  let items = Array.isArray(llmsItems) && llmsItems.length ? llmsItems : [];
  if (!items.length) {
    items = (Array.isArray(shard) ? shard : []).map((p) => ({ title: p.title, url: p.url, lang: p.lang || "" }));
  }
  const filtered = items.filter((it) => (!prefix || String(it.url).startsWith(prefix)) && (!lang || !it.lang || String(it.lang).toLowerCase().startsWith(lang)));
  return textResult(filtered.slice(0, normalizeLimit(args)));
}

function entryTags(p) {
  const out = [];
  if (Array.isArray(p.tags)) {
    for (const t of p.tags) { if (typeof t === "string" && t.trim()) { out.push(t.trim()); } }
  } else if (typeof p.tags === "string") {
    for (const t of p.tags.split(",")) { if (t.trim()) { out.push(t.trim()); } }
  }
  if (typeof p.category === "string" && p.category.trim()) { out.push(p.category.trim()); }
  return out;
}

export function runSearchByTag(shard, args = {}) {
  const tag = typeof args.tag === "string" ? args.tag.trim().toLowerCase() : "";
  if (!tag) { return textResult("tag is required", true); }
  const limit = normalizeLimit(args);
  const hits = (Array.isArray(shard) ? shard : []).map((p) => {
    const tags = entryTags(p);
    if (!tags.some((t) => t.toLowerCase() === tag)) { return null; }
    const text = String(p.text || "");
    return { url: p.url, title: String(p.title || ""), parent: String(p.parent || ""), lang: p.lang || "", tags, snippet: text.slice(0, 120).trim() };
  }).filter(Boolean).sort((a, b) => a.title.localeCompare(b.title)).slice(0, limit);
  return textResult(hits);
}

export function runGetOutline(markdown, args = {}) {
  return textResult(extractOutline(markdown, args.max_depth));
}

export function runGetApiEndpoint(spec, args = {}) {
  if (!spec || typeof spec !== "object" || !spec.paths || typeof spec.paths !== "object") {
    return textResult("OpenAPI spec not found", true);
  }
  const pathFilter = typeof args.path === "string" ? args.path.trim().toLowerCase() : "";
  const methodFilter = typeof args.method === "string" ? args.method.trim().toLowerCase() : "";
  const query = typeof args.query === "string" ? args.query.trim().toLowerCase() : "";
  const limit = normalizeLimit(args);
  const out = [];
  for (const [route, item] of Object.entries(spec.paths)) {
    if (!item || typeof item !== "object") { continue; }
    if (pathFilter && !route.toLowerCase().includes(pathFilter)) { continue; }
    for (const m of HTTP_METHODS) {
      if (methodFilter && m !== methodFilter) { continue; }
      const op = item[m];
      if (!op || typeof op !== "object") { continue; }
      const tags = Array.isArray(op.tags) ? op.tags.map(String) : [];
      const hay = `${route} ${op.summary || ""} ${op.description || ""} ${op.operationId || ""} ${tags.join(" ")}`.toLowerCase();
      if (query && !hay.includes(query)) { continue; }
      const parameters = Array.isArray(op.parameters) ? op.parameters.map((p) => ({ name: p?.name, in: p?.in, required: Boolean(p?.required), description: String(p?.description || "") })) : [];
      const responses = {};
      if (op.responses && typeof op.responses === "object") {
        for (const [code, r] of Object.entries(op.responses)) { responses[code] = String(r?.description || ""); }
      }
      out.push({ path: route, method: m.toUpperCase(), summary: String(op.summary || ""), description: String(op.description || ""), operationId: String(op.operationId || ""), tags, parameters, responses });
      if (out.length >= limit) { return textResult(out); }
    }
  }
  return textResult(out);
}

export function buildResourceList(llmsItems, hasLlms, hasLlmsFull) {
  const seen = new Set();
  const resources = [];
  const add = (rel, name, description) => {
    const uri = toResourceUri(rel);
    if (!uri || seen.has(uri)) { return; }
    seen.add(uri);
    resources.push({ uri, name, description, mimeType: mimeForPath(rel) });
  };
  if (hasLlms) { add("/llms.txt", "llms.txt", "Site index for language models."); }
  if (hasLlmsFull) { add("/llms-full.txt", "llms-full.txt", "Full concatenated site docs for language models."); }
  for (const it of Array.isArray(llmsItems) ? llmsItems : []) {
    if (resources.length >= 200) { break; }
    const url = String(it.url || "").trim();
    if (!url || url.includes("://") || url.startsWith("//")) { continue; }
    const rel = url.endsWith(".md") || url.endsWith(".txt") ? url : `${url.replace(/\/+$/, "")}/index.md`;
    add(rel, String(it.title || rel), String(it.description || ""));
  }
  return resources;
}
