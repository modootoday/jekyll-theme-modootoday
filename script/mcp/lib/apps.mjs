// Optional static MCP Apps metadata helper for ui:// resources and tool _meta.ui links (adr:modootoday/20261228194504).
import { decodeUtf8, hasControlOrBackslash, MAX_INDEX_BYTES, MAX_PAGE_BYTES, truncateUtf8 } from "./utf8.mjs";

export const UI_PREFIX = "ui://";
export const APP_MANIFEST_CANDIDATES = ["/mcp-apps.json", "/_data/mcp_apps.json"];
const DEFAULT_MIME = "text/html; charset=utf-8";
const MAX_APPS = 100;
const SEG_RE = /^[A-Za-z0-9._-]+$/;
const TOOL_RE = /^[A-Za-z0-9._-]+$/;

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
    const mimeRaw = typeof item.mimeType === "string" ? cleanTextField(item.mimeType) : null;
    const toolRaw = typeof item.tool === "string" ? item.tool.trim() : "";
    const tool = toolRaw && TOOL_RE.test(toolRaw) ? toolRaw : null;
    const body = truncateUtf8(hasHtml ? item.html : item.text, MAX_PAGE_BYTES).text;
    seen.add(uri);
    out.push({
      uri,
      name,
      description,
      mimeType: mimeRaw || DEFAULT_MIME,
      ...(tool ? { tool } : {}),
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
  return { result: { contents: [{ uri: hit.uri, mimeType: hit.mimeType, text: hit.text }] } };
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
