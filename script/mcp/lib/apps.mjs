// Optional static MCP Apps metadata helper for ui:// resources and tool _meta.ui links (adr:modootoday/20261228194504).
import { decodeUtf8, hasControlOrBackslash, MAX_INDEX_BYTES, MAX_PAGE_BYTES, truncateUtf8 } from "./utf8.mjs";

export const UI_PREFIX = "ui://";
export const APP_MANIFEST_CANDIDATES = ["/mcp-apps.json", "/_data/mcp_apps.json"];
export const DEFAULT_UI_CSP = "default-src 'none'; style-src 'unsafe-inline'; img-src data: https:";
const DEFAULT_MIME = "text/html; charset=utf-8";
const ALLOWED_MIME_TYPES = new Set(["text/html", "text/plain", "application/json", "image/svg+xml"]);
const NON_ASCII_PRINT_RE = /[^\x20-\x7e]/;
const MIME_PARAM_RE = /^[A-Za-z0-9!#$&^_.+-]+=[A-Za-z0-9!#$&^_.+-]+$/;
const MAX_APPS = 100;
const SEG_RE = /^[A-Za-z0-9._-]+$/;
const TOOL_RE = /^[A-Za-z0-9._-]+$/;

function isCspMime(mimeType) {
  if (typeof mimeType !== "string") { return false; }
  const base = mimeType.split(";")[0].trim().toLowerCase();
  return base === "text/html" || base === "image/svg+xml";
}

function cleanCspField(val) {
  if (typeof val !== "string" || NON_ASCII_PRINT_RE.test(val)) { return null; }
  const cleaned = cleanTextField(val);
  if (!cleaned) { return null; }
  return /(?:^|[\s;])\*(?:$|[\s;])/.test(cleaned) ? null : cleaned;
}

export function sanitizeMimeType(raw) {
  if (raw === undefined || raw === null) { return DEFAULT_MIME; }
  const cleaned = cleanTextField(raw);
  if (!cleaned) { return null; }
  const [base, ...params] = cleaned.split(";");
  if (!ALLOWED_MIME_TYPES.has(base.trim().toLowerCase())) { return null; }
  for (const param of params) {
    const p = param.trim();
    if (!p || !MIME_PARAM_RE.test(p)) { return null; }
  }
  return cleaned;
}

export function isValidUiUri(uri) {
  if (typeof uri !== "string" || !uri.startsWith(UI_PREFIX) || uri.length > 256) { return false; }
  if (hasControlOrBackslash(uri) || /\s/.test(uri) || uri.includes("?") || uri.includes("#")) { return false; }
  if (/%2f/i.test(uri)) { return false; }
  const rest = uri.slice(UI_PREFIX.length);
  if (!rest || rest.startsWith("/") || rest.includes("//") || rest.includes("://")) { return false; }
  let decoded = rest;
  for (let i = 0; i < 3; i += 1) {
    if (/%2f/i.test(decoded)) { return false; }
    let next;
    try { next = decodeURIComponent(decoded); } catch { return false; }
    if (next === decoded) { break; }
    decoded = next;
  }
  if (hasControlOrBackslash(decoded) || /\s/.test(decoded) || decoded.includes("?") || decoded.includes("#")) { return false; }
  if (decoded.startsWith("/") || decoded.includes("//") || decoded.includes("://")) { return false; }
  const segs = decoded.split("/");
  return segs.every((s) => s.length > 0 && s !== "." && s !== ".." && SEG_RE.test(s));
}

function cleanTextField(val) {
  if (typeof val !== "string") { return null; }
  const trimmed = val.trim();
  return !trimmed || hasControlOrBackslash(trimmed) ? null : trimmed;
}

export function parseAppsManifest(raw) {
  let doc;
  try { doc = typeof raw === "string" ? JSON.parse(raw) : raw; } catch { return []; }
  const list = Array.isArray(doc) ? doc : Array.isArray(doc?.apps) ? doc.apps : [];
  const out = [];
  const seen = new Set();
  for (const item of list) {
    if (!item || typeof item !== "object" || Array.isArray(item)) { continue; }
    const uri = typeof item.uri === "string" ? item.uri.trim() : "";
    if (!isValidUiUri(uri) || seen.has(uri)) { continue; }
    const name = cleanTextField(item.name);
    if (!name) { continue; }
    const hasHtml = typeof item.html === "string";
    const hasText = typeof item.text === "string";
    if (!hasHtml && !hasText) { continue; }
    const description = typeof item.description === "string" && !hasControlOrBackslash(item.description) ? item.description.trim() : "";
    const mimeType = sanitizeMimeType(item.mimeType);
    if (!mimeType) { continue; }
    const csp = cleanCspField(item._meta?.ui?.csp);
    const toolRaw = typeof item.tool === "string" ? item.tool.trim() : "";
    const tool = toolRaw && TOOL_RE.test(toolRaw) ? toolRaw : null;
    const body = truncateUtf8(hasHtml ? item.html : item.text, MAX_PAGE_BYTES).text;
    seen.add(uri);
    out.push({
      uri, name, description, mimeType,
      ...(tool ? { tool } : {}),
      ...(csp ? { csp } : {}),
      text: body,
    });
    if (out.length >= MAX_APPS) { break; }
  }
  return out;
}

export function readAppsFromSync(readBytes) {
  for (const rel of APP_MANIFEST_CANDIDATES) {
    let r;
    try { r = readBytes(rel, MAX_INDEX_BYTES); } catch { continue; }
    if (!r || r.truncated) { continue; }
    const apps = parseAppsManifest(decodeUtf8(r.bytes));
    if (apps.length) { return apps; }
  }
  return [];
}

export async function readAppsFromAsync(readBytes) {
  for (const rel of APP_MANIFEST_CANDIDATES) {
    let r;
    try { r = await readBytes(rel, MAX_INDEX_BYTES); } catch { continue; }
    if (!r || r.truncated) { continue; }
    const apps = parseAppsManifest(decodeUtf8(r.bytes));
    if (apps.length) { return apps; }
  }
  return [];
}

export function buildAppResources(apps) {
  if (!Array.isArray(apps) || !apps.length) { return []; }
  return apps.map(({ uri, name, description, mimeType }) => ({ uri, name, description, mimeType }));
}

export function readAppResource(apps, uri) {
  if (!isValidUiUri(uri)) { return { code: -32602, message: "Invalid UI resource URI" }; }
  const hit = (Array.isArray(apps) ? apps : []).find((a) => a.uri === uri);
  if (!hit) { return { code: -32002, message: "UI resource not found" }; }
  const csp = hit.csp || (isCspMime(hit.mimeType) ? DEFAULT_UI_CSP : null);
  return { result: { contents: [{ uri: hit.uri, mimeType: hit.mimeType, text: hit.text, ...(csp ? { _meta: { ui: { csp } } } : {}) }] } };
}

export function decorateToolsWithApps(tools, apps) {
  if (!Array.isArray(apps) || !apps.length) { return tools; }
  const byTool = new Map();
  for (const app of apps) {
    if (app.tool && !byTool.has(app.tool)) { byTool.set(app.tool, app.uri); }
  }
  if (!byTool.size) { return tools; }
  return tools.map((tool) => {
    const resourceUri = byTool.get(tool.name);
    if (!resourceUri) { return tool; }
    return { ...tool, _meta: { ...(tool._meta || {}), ui: { resourceUri } } };
  });
}
