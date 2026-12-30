// Skills over MCP helper: reads /.well-known/agent-skills/index.json and skill://<name> (adr:modootoday/20261225163503).
import { decodeUtf8, formatCappedBytes, hasControlOrBackslash, MAX_INDEX_BYTES, MAX_PAGE_BYTES, safePath } from "./utf8.mjs";
import { withCacheMeta } from "./cache.mjs";

export const SKILL_PREFIX = "skill://";
export const SKILLS_INDEX_PATH = "/.well-known/agent-skills/index.json";
const SKILL_NAME_RE = /^[A-Za-z0-9._-]+$/;

export function isValidSkillName(name) {
  return typeof name === "string" && name.length > 0 && name.length <= 128 && SKILL_NAME_RE.test(name) && name !== "." && name !== "..";
}

export function skillResourceUri(name) {
  return isValidSkillName(name) ? `${SKILL_PREFIX}${name}` : null;
}

export function parseSkillUri(uri) {
  if (typeof uri !== "string" || !uri.startsWith(SKILL_PREFIX)) { return null; }
  const name = uri.slice(SKILL_PREFIX.length);
  return isValidSkillName(name) ? name : null;
}

function normalizeSkillRel(raw, siteOrigin = null) {
  if (typeof raw !== "string" || !raw.trim() || hasControlOrBackslash(raw)) { return null; }
  const trimmed = raw.trim();
  if (trimmed.startsWith("//")) { return null; }
  if (trimmed.includes("://")) {
    if (!siteOrigin) { return null; }
    try {
      const u = new URL(trimmed);
      const base = new URL(siteOrigin);
      if (u.protocol !== "https:" || u.username || u.password || u.origin !== base.origin) { return null; }
      return safePath(u.pathname) && u.pathname !== "/" ? u.pathname : null;
    } catch { return null; }
  }
  const safe = safePath(trimmed);
  if (!safe || safe === "/") { return null; }
  return safe;
}

export function parseSkillsIndex(raw, siteOrigin = null) {
  let doc;
  try { doc = typeof raw === "string" ? JSON.parse(raw) : raw; } catch { return []; }
  const list = Array.isArray(doc) ? doc : Array.isArray(doc?.skills) ? doc.skills : [];
  const out = [];
  const seen = new Set();
  for (const item of list) {
    if (!item || typeof item !== "object") { continue; }
    const name = typeof item.name === "string" ? item.name.trim() : "";
    if (!isValidSkillName(name) || seen.has(name)) { continue; }
    const rel = normalizeSkillRel(item.url || item.path || `/.well-known/agent-skills/${name}/SKILL.md`, siteOrigin);
    if (!rel) { continue; }
    seen.add(name);
    out.push({
      name,
      description: typeof item.description === "string" ? item.description.trim() : "",
      uri: `${SKILL_PREFIX}${name}`,
      url: rel,
    });
    if (out.length >= 100) { break; }
  }
  return out;
}

export function buildSkillResources(skills) {
  const mimeFor = (u) => {
    const low = u.toLowerCase();
    if (low.endsWith(".json")) { return "application/json; charset=utf-8"; }
    if (low.endsWith(".zip")) { return "application/zip"; }
    return "text/markdown; charset=utf-8";
  };
  return (Array.isArray(skills) ? skills : []).map((s) => ({
    uri: s.uri,
    name: s.name,
    description: s.description,
    mimeType: mimeFor(s.url),
  }));
}

export function resolveSkillPath(skills, name) {
  const hit = (Array.isArray(skills) ? skills : []).find((s) => s.name === name);
  return hit ? hit.url : null;
}

export function readSkillsFromSync(readBytes) {
  const r = readBytes(SKILLS_INDEX_PATH, MAX_INDEX_BYTES);
  if (!r || r.truncated) { return []; }
  return parseSkillsIndex(decodeUtf8(r.bytes));
}

export async function readSkillsFromAsync(readBytes) {
  const r = await readBytes(SKILLS_INDEX_PATH, MAX_INDEX_BYTES);
  if (!r || r.truncated) { return []; }
  return parseSkillsIndex(decodeUtf8(r.bytes));
}

function bytesToBase64(bytes) {
  let bin = "";
  const u8 = bytes instanceof Uint8Array ? bytes : new Uint8Array(bytes);
  for (let i = 0; i < u8.length; i += 0x8000) {
    bin += String.fromCharCode(...u8.subarray(i, i + 0x8000));
  }
  return btoa(bin);
}

export function formatSkillRead(uri, rel, r) {
  if (!r) { return null; }
  const low = rel.toLowerCase();
  if (low.endsWith(".zip")) {
    if (r.truncated) { return null; }
    return { contents: [{ uri, mimeType: "application/zip", blob: bytesToBase64(r.bytes) }] };
  }
  const mimeType = low.endsWith(".json") ? "application/json; charset=utf-8" : "text/markdown; charset=utf-8";
  return { contents: [{ uri, mimeType, text: formatCappedBytes(r.bytes, MAX_PAGE_BYTES, r.truncated) }] };
}

export function readSkillSync(readBytes, uri, version) {
  const name = parseSkillUri(uri);
  if (!name) { return { code: -32602, message: "Invalid skill URI" }; }
  const rel = resolveSkillPath(readSkillsFromSync(readBytes), name);
  const out = rel ? formatSkillRead(uri, rel, readBytes(rel, MAX_PAGE_BYTES)) : null;
  return out ? { result: withCacheMeta(out, version) } : { code: -32002, message: "Skill not found" };
}

export async function readSkillAsync(readBytes, uri, version) {
  const name = parseSkillUri(uri);
  if (!name) { return { code: -32602, message: "Invalid skill URI" }; }
  const rel = resolveSkillPath(await readSkillsFromAsync(readBytes), name);
  const out = rel ? formatSkillRead(uri, rel, await readBytes(rel, MAX_PAGE_BYTES)) : null;
  return out ? { result: withCacheMeta(out, version) } : { code: -32002, message: "Skill not found" };
}
