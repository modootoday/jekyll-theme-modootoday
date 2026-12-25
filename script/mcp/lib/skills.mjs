// Skills over MCP helper: reads /.well-known/agent-skills/index.json and skill://<name> (adr:modootoday/20261225163503).
import { decodeUtf8, formatCappedBytes, hasControlOrBackslash, MAX_INDEX_BYTES, MAX_PAGE_BYTES, safePath } from "./utf8.mjs";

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

function normalizeSkillRel(raw) {
  if (typeof raw !== "string" || !raw.trim() || hasControlOrBackslash(raw)) { return null; }
  const trimmed = raw.trim();
  if (trimmed.includes("://") || trimmed.startsWith("//")) { return null; }
  const safe = safePath(trimmed);
  if (!safe || safe === "/") { return null; }
  return safe;
}

export function parseSkillsIndex(raw) {
  let doc;
  try { doc = typeof raw === "string" ? JSON.parse(raw) : raw; } catch { return []; }
  const list = Array.isArray(doc) ? doc : Array.isArray(doc?.skills) ? doc.skills : [];
  const out = [];
  const seen = new Set();
  for (const item of list) {
    if (!item || typeof item !== "object") { continue; }
    const name = typeof item.name === "string" ? item.name.trim() : "";
    if (!isValidSkillName(name) || seen.has(name)) { continue; }
    const rel = normalizeSkillRel(item.url || item.path || `/.well-known/agent-skills/${name}/SKILL.md`);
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
  return (Array.isArray(skills) ? skills : []).map((s) => ({
    uri: s.uri,
    name: s.name,
    description: s.description,
    mimeType: s.url.toLowerCase().endsWith(".json") ? "application/json; charset=utf-8" : "text/markdown; charset=utf-8",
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

export function formatSkillRead(uri, rel, r) {
  if (!r) { return null; }
  const mimeType = rel.toLowerCase().endsWith(".json") ? "application/json; charset=utf-8" : "text/markdown; charset=utf-8";
  return { contents: [{ uri, mimeType, text: formatCappedBytes(r.bytes, MAX_PAGE_BYTES, r.truncated) }] };
}

export function readSkillSync(readBytes, uri) {
  const name = parseSkillUri(uri);
  if (!name) { return { code: -32602, message: "Invalid skill URI" }; }
  const rel = resolveSkillPath(readSkillsFromSync(readBytes), name);
  const out = rel ? formatSkillRead(uri, rel, readBytes(rel, MAX_PAGE_BYTES)) : null;
  return out ? { result: out } : { code: -32002, message: "Skill not found" };
}

export async function readSkillAsync(readBytes, uri) {
  const name = parseSkillUri(uri);
  if (!name) { return { code: -32602, message: "Invalid skill URI" }; }
  const rel = resolveSkillPath(await readSkillsFromAsync(readBytes), name);
  const out = rel ? formatSkillRead(uri, rel, await readBytes(rel, MAX_PAGE_BYTES)) : null;
  return out ? { result: out } : { code: -32002, message: "Skill not found" };
}
