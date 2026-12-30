// Shared MCP 2026-07-28 / 2025-03-26 tool schemas, prompt templates, and linear parsers (adr:modootoday/20261225014503, 20261227073003).
import { LATEST_PROTOCOL_VERSION, SUPPORTED_PROTOCOL_VERSIONS } from "./discover.mjs";
import { decorateToolsWithApps } from "./apps.mjs";
import { DEFAULT_CACHE_TTL_MS, cacheMeta, isCacheHintVersion, withCacheMeta } from "./cache.mjs";
import { MAX_LIMIT, hasControlOrBackslash, safePath } from "./utf8.mjs";
export const PROTOCOL_VERSION = LATEST_PROTOCOL_VERSION;
export { SUPPORTED_PROTOCOL_VERSIONS, decorateToolsWithApps, DEFAULT_CACHE_TTL_MS, cacheMeta, isCacheHintVersion, withCacheMeta };
export function buildCapabilities(apps, extra) {
  return {
    tools: {}, resources: {}, prompts: {}, skills: {},
    ...(Array.isArray(apps) && apps.length > 0 ? { ui: {} } : {}),
    ...(extra && typeof extra === "object" ? extra : {}),
  };
}
export const RESOURCE_PREFIX = "modootoday://";
export const HTTP_METHODS = ["get", "post", "put", "patch", "delete", "head", "options"];

export const TOOLS = [
  { name: "search_docs", description: "Search built site pages and headings using Search v2 JSON shards.", inputSchema: { type: "object", properties: { query: { type: "string" }, lang: { type: "string" }, limit: { type: "integer", minimum: 1, maximum: MAX_LIMIT } }, required: ["query"] } },
  { name: "list_pages", description: "List pages from llms.txt (or search shards) with optional language and URL prefix filters.", inputSchema: { type: "object", properties: { lang: { type: "string" }, prefix: { type: "string" }, limit: { type: "integer", minimum: 1, maximum: MAX_LIMIT } } } },
  { name: "get_page", description: "Read a published Markdown twin or text page (UTF-8 byte-capped).", inputSchema: { type: "object", properties: { path: { type: "string" } }, required: ["path"] } },
  { name: "get_outline", description: "Extract heading outline from a published Markdown twin (ignores fenced code).", inputSchema: { type: "object", properties: { path: { type: "string" }, max_depth: { type: "integer", minimum: 1, maximum: 6 } }, required: ["path"] } },
  { name: "search_by_tag", description: "Search built site pages matching a tag or category in Search v2 JSON shards.", inputSchema: { type: "object", properties: { tag: { type: "string" }, lang: { type: "string" }, limit: { type: "integer", minimum: 1, maximum: MAX_LIMIT } }, required: ["tag"] } },
  { name: "get_api_endpoint", description: "Look up published OpenAPI endpoints by path, HTTP method, or keyword.", inputSchema: { type: "object", properties: { path: { type: "string" }, method: { type: "string" }, query: { type: "string" }, limit: { type: "integer", minimum: 1, maximum: MAX_LIMIT } } } },
];
export const PROMPTS = [
  { name: "summarize-page", description: "Summarize a published documentation page with key takeaways.", arguments: [{ name: "path", description: "Page path (e.g. /guide/)", required: true }, { name: "lang", description: "Optional output language tag", required: false }] },
  { name: "cite-sources", description: "Answer a question using verified site sources with exact URL citations.", arguments: [{ name: "topic", description: "Question or topic to research", required: true }, { name: "lang", description: "Optional language filter", required: false }] },
  { name: "explain-api-endpoint", description: "Explain parameters, responses, and usage for a published API endpoint.", arguments: [{ name: "endpoint", description: "API route path (e.g. /v1/items)", required: true }, { name: "method", description: "Optional HTTP method", required: false }] },
];
export const textResult = (data, isError = false) => ({
  content: [{ type: "text", text: typeof data === "string" ? data : JSON.stringify(data, null, 2) }],
  ...(isError ? { isError: true } : {}),
});

export function toResourceUri(rel) {
  const safe = safePath(rel);
  return safe && safe !== "/" ? `${RESOURCE_PREFIX}${safe}` : null;
}

export function fromResourceUri(uri) {
  if (typeof uri !== "string" || !uri.startsWith(`${RESOURCE_PREFIX}/`)) { return null; }
  const raw = uri.slice(RESOURCE_PREFIX.length);
  if (raw.includes("://") || raw.includes("?") || raw.includes("#")) { return null; }
  const safe = safePath(raw);
  return safe && safe !== "/" ? safe : null;
}
export function mimeForPath(rel) {
  const lower = String(rel || "").toLowerCase();
  return lower.endsWith(".md") ? "text/markdown; charset=utf-8" : lower.endsWith(".json") ? "application/json; charset=utf-8" : "text/plain; charset=utf-8";
}
function cleanArg(val, maxLen = 512) {
  if (typeof val !== "string") { return null; }
  const trimmed = val.trim();
  return !trimmed || trimmed.length > maxLen || hasControlOrBackslash(trimmed) ? null : trimmed;
}

export function renderPrompt(name, rawArgs = {}) {
  const spec = PROMPTS.find((p) => p.name === name);
  if (!spec) { return { error: { code: -32602, message: `Unknown prompt: ${name}` } }; }
  if (!rawArgs || typeof rawArgs !== "object" || Array.isArray(rawArgs)) {
    return { error: { code: -32602, message: "Prompt arguments must be an object" } };
  }
  const vals = {};
  for (const arg of spec.arguments) {
    const raw = rawArgs[arg.name];
    if (raw === undefined || raw === null || raw === "") {
      if (arg.required) { return { error: { code: -32602, message: `Missing required argument: ${arg.name}` } }; }
      continue;
    }
    const clean = cleanArg(raw);
    if (!clean) { return { error: { code: -32602, message: `Invalid argument: ${arg.name}` } }; }
    vals[arg.name] = clean;
  }
  let text = "";
  if (name === "summarize-page") { text = `Read ${vals.path} via get_page (and optionally get_outline), then write a concise summary with bullet takeaways.${vals.lang ? ` Respond in language: ${vals.lang}.` : ""}`; }
  else if (name === "cite-sources") { text = `Search published docs via search_docs${vals.lang ? ` (lang: ${vals.lang})` : ""} and read relevant pages via get_page to answer "${vals.topic}" with exact URL citations.`; }
  else { text = `Look up ${vals.method ? `${vals.method.toUpperCase()} ` : ""}${vals.endpoint} via get_api_endpoint and explain its purpose, parameters, and response status codes clearly.`; }
  return { description: spec.description, messages: [{ role: "user", content: { type: "text", text } }] };
}

export function parseLlms(text) {
  const out = [];
  for (const rawLine of String(text || "").split(/\r?\n/)) {
    const line = rawLine.trim();
    if (!line.startsWith("- [")) { continue; }
    const mid = line.indexOf("](");
    if (mid === -1) { continue; }
    const end = line.indexOf(")", mid + 2);
    if (end === -1) { continue; }
    const title = line.slice(3, mid).trim();
    const url = line.slice(mid + 2, end).trim();
    if (!title || !url || url.includes(" ") || url.includes("\t")) { continue; }
    const rest = line.slice(end + 1);
    const desc = rest.startsWith(":") ? rest.slice(1).trim() : "";
    out.push({ title, url, description: desc });
  }
  return out;
}

function slugifyHeading(text) {
  let out = "", prevDash = false;
  for (let i = 0; i < text.length; i++) {
    const ch = text[i].toLowerCase();
    const isAlnum = (ch >= "a" && ch <= "z") || (ch >= "0" && ch <= "9") || ch.charCodeAt(0) > 127;
    if (isAlnum) { out += ch; prevDash = false; }
    else if (!prevDash && out.length > 0 && (ch === " " || ch === "-" || ch === "_")) { out += "-"; prevDash = true; }
  }
  return out.endsWith("-") ? out.slice(0, -1) : out;
}

function parseFenceOpen(line) {
  let i = 0, n = 0;
  while (i < line.length && line[i] === " " && i < 3) { i++; }
  const ch = line[i];
  if (ch !== "`" && ch !== "~") { return null; }
  while (i + n < line.length && line[i + n] === ch) { n++; }
  return n >= 3 ? { ch, n } : null;
}

export function extractOutline(markdown, maxDepth = 6) {
  const depth = Math.min(6, Math.max(1, Number.isInteger(maxDepth) ? maxDepth : 6));
  const out = [];
  let fence = null;
  for (const rawLine of String(markdown || "").split(/\r?\n/)) {
    const f = parseFenceOpen(rawLine);
    if (fence) {
      if (f && f.ch === fence.ch && f.n >= fence.n && rawLine.trim().length === f.n) { fence = null; }
      continue;
    }
    if (f) { fence = f; continue; }
    let i = 0;
    while (i < rawLine.length && rawLine[i] === " " && i < 3) { i++; }
    let level = 0;
    while (i + level < rawLine.length && rawLine[i + level] === "#") { level++; }
    if (level < 1 || level > depth) { continue; }
    const sep = rawLine[i + level];
    if (sep !== " " && sep !== "\t") { continue; }
    let text = rawLine.slice(i + level + 1).trim();
    if (text.endsWith("#")) {
      let k = text.length;
      while (k > 0 && text[k - 1] === "#") { k--; }
      if (k === 0 || text[k - 1] === " " || text[k - 1] === "\t") { text = text.slice(0, k).trim(); }
    }
    if (text) { out.push({ level, text, anchor: slugifyHeading(text) }); }
  }
  return out;
}
