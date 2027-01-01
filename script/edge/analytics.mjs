// Zero-dependency cookieless Edge AI / MCP / search-zero analytics core (schema: modootoday.edge-analytics.v1).
import { prefersMarkdown } from "./markdown-negotiate.mjs";

export const SCHEMA_VERSION = "modootoday.edge-analytics.v1";
export const MAX_ZERO_QUERY_LEN = 80;
export const MAX_ZERO_TERMS = 100;
const UNSAFE_KEYS = new Set(["__proto__", "constructor", "prototype"]);
const PERIOD_RE = /^\d{4}-\d{2}(?:-\d{2})?$/;
const CTRL_RE = /[\x00-\x1f\x7f-\x9f]/g;
const EMAIL_RE = /(?:^|(?<=[^A-Za-z0-9._%+-]))[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+/g;
const BEARER_RE = /\bBearer\s+\S+/gi;
const URL_CREDS_OR_QS_RE = /\b[a-z][a-z0-9+.-]{0,15}:\/\/(?:[^\s/?#@]*@[^\s]+|[^\s?#]*\?[^\s]+)/gi;
const TOKEN_RE = /\b(?:sk|pk|rk)-[A-Za-z0-9_-]{4,}\b|\b(?:gh[pousr]|github_pat|glpat)_[A-Za-z0-9_-]{4,}\b|\bxox[baprs]-[A-Za-z0-9-]{4,}\b|\b(?:AKIA|ASIA)[0-9A-Z]{8,}\b|\bAIza[0-9A-Za-z_-]{10,}\b|\beyJ[A-Za-z0-9_-]{4,}\.[A-Za-z0-9_-]{4,}\.[A-Za-z0-9_-]*/gi;
const AGENT_RULES = [
  ["mcp-client", /modelcontextprotocol|mcp-client|claude-desktop|cursor\/|windsurf|\bcline\b|\bmcp\b/i],
  ["ai-assistant", /chatgpt-user|claude-user|claude-web|perplexity-user|gemini-user|copilot|mistral-user/i],
  ["ai-crawler", /gptbot|oai-searchbot|anthropic-ai|claudebot|claude-searchbot|perplexitybot|ccbot|bytespider|applebot-extended|google-extended|meta-externalagent|diffbot|amazonbot|cohere-ai/i],
  ["search-bot", /googlebot|bingbot|duckduckbot|yandexbot|baiduspider|slurp|applebot/i],
  ["cli-agent", /^curl\/|^wget\/|python-requests|python-httpx|go-http-client|^node\/|\bundici\b|httpie/i],
];
export const AGENT_KINDS = new Set([...AGENT_RULES.map(([k]) => k), "browser", "other"]);
export const SURFACES = new Set(["mcp", "llms", "md-twin", "skill", "search-zero", "api-catalog", "agent-card", "other"]);
export const STATUS_BUCKETS = new Set(["2xx", "3xx", "4xx", "5xx", "other"]);

export function classifyAgent(userAgent) {
  if (typeof userAgent !== "string") { return "other"; }
  const ua = userAgent.slice(0, 512).trim();
  if (!ua) { return "other"; }
  for (const [kind, re] of AGENT_RULES) { if (re.test(ua)) { return kind; } }
  return /mozilla\/5\.0/i.test(ua) && /(?:chrome|safari|firefox|edg)\//i.test(ua) ? "browser" : "other";
}

export function classifySurface(pathname, acceptHeader = "") {
  const clean = String(pathname || "/").split("?")[0].split("#")[0].toLowerCase();
  if (clean === "/_analytics/search-zero") { return "search-zero"; }
  if (clean === "/mcp" || clean.startsWith("/mcp/") || clean.startsWith("/.well-known/mcp") || clean.startsWith("/_mcp")) { return "mcp"; }
  if (clean === "/llms.txt" || clean === "/llms-full.txt" || clean === "/llms-small.txt" || clean.endsWith("/llms.txt")) { return "llms"; }
  if (clean === "/.well-known/api-catalog") { return "api-catalog"; }
  if (clean === "/.well-known/agent-card.json" || clean === "/.well-known/agent.json") { return "agent-card"; }
  if (clean.startsWith("/.well-known/skills") || clean.startsWith("/skills/") || clean.endsWith("/skill.md")) { return "skill"; }
  if (clean.endsWith(".md") || prefersMarkdown(String(acceptHeader || ""))) { return "md-twin"; }
  return "other";
}

function statusBucket(status) {
  if (typeof status === "string" && STATUS_BUCKETS.has(status)) { return status; }
  const code = Number(status);
  if (code >= 200 && code < 300) { return "2xx"; }
  if (code >= 300 && code < 400) { return "3xx"; }
  if (code >= 400 && code < 500) { return "4xx"; }
  return code >= 500 && code < 600 ? "5xx" : "other";
}
export function sanitizeZeroQuery(raw) {
  if (typeof raw !== "string") { return ""; }
  const cleaned = raw.slice(0, 512).replace(CTRL_RE, " ").replace(BEARER_RE, " ").replace(URL_CREDS_OR_QS_RE, " ")
    .replace(EMAIL_RE, " ").replace(TOKEN_RE, " ").replace(/\s+/g, " ").trim();
  return cleaned.length <= MAX_ZERO_QUERY_LEN ? cleaned : cleaned.slice(0, MAX_ZERO_QUERY_LEN).trim();
}
export function constantTimeEqual(a, b) {
  if (typeof a !== "string" || typeof b !== "string") { return false; }
  const enc = new TextEncoder(), bufA = enc.encode(a), bufB = enc.encode(b);
  let diff = bufA.length ^ bufB.length;
  for (let i = 0; i < bufB.length; i += 1) { diff |= (i < bufA.length ? bufA[i] : 0) ^ bufB[i]; }
  return diff === 0;
}
export function verifyBearerToken(authHeader, expectedToken) {
  if (typeof expectedToken !== "string" || !expectedToken || typeof authHeader !== "string" || authHeader.length > 1024) { return false; }
  const m = /^Bearer\s+(\S.*)$/i.exec(authHeader.trim());
  return m ? constantTimeEqual(m[1].trim(), expectedToken) : false;
}
const currentPeriod = () => new Date().toISOString().slice(0, 7);
const toCount = (v) => { const n = Number(v); return Number.isFinite(n) && n > 0 ? Math.min(Math.floor(n), 1e12) : 0; };
const incMap = (map, key, n, cap) => {
  if (!key || UNSAFE_KEYS.has(key) || n <= 0) { return; }
  if (Object.prototype.hasOwnProperty.call(map, key)) { map[key] += n; }
  else if (Object.keys(map).length < cap) { map[key] = n; }
};
export function createEmptySnapshot(period = currentPeriod()) {
  const p = typeof period === "string" && PERIOD_RE.test(period) ? period : currentPeriod();
  return { schema: SCHEMA_VERSION, period: p, totals: { requests: 0, markdown: 0, mcp: 0, searchZero: 0 }, agents: {}, surfaces: {}, statuses: {}, searchZero: {} };
}
function copyAllowMap(src, allow, cap, sanitizer) {
  const out = {};
  if (!src || typeof src !== "object" || Array.isArray(src)) { return out; }
  for (const key of Object.keys(src)) {
    if (UNSAFE_KEYS.has(key)) { continue; }
    const k = sanitizer ? sanitizer(key) : key;
    if (!k || (allow && !allow.has(k))) { continue; }
    incMap(out, k, toCount(src[key]), cap);
  }
  return out;
}
export function normalizeReport(raw) {
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) { return createEmptySnapshot(); }
  const t = raw.totals && typeof raw.totals === "object" ? raw.totals : {}, snap = createEmptySnapshot(raw.period);
  snap.totals = { requests: toCount(t.requests), markdown: toCount(t.markdown), mcp: toCount(t.mcp), searchZero: toCount(t.searchZero) };
  snap.agents = copyAllowMap(raw.agents, AGENT_KINDS, 16); snap.surfaces = copyAllowMap(raw.surfaces, SURFACES, 16);
  snap.statuses = copyAllowMap(raw.statuses, STATUS_BUCKETS, 8); snap.searchZero = copyAllowMap(raw.searchZero, null, MAX_ZERO_TERMS, sanitizeZeroQuery);
  return snap;
}

export function recordEvent(snapshot, event = {}) {
  const snap = normalizeReport(snapshot), n = toCount(event.count ?? 1) || 1;
  const surface = event.surface && SURFACES.has(event.surface) ? event.surface : classifySurface(event.pathname, event.accept);
  if (typeof event.period === "string" && PERIOD_RE.test(event.period)) { snap.period = event.period; }
  if (surface === "search-zero") {
    const q = sanitizeZeroQuery(event.query);
    if (!q) { return snap; }
    snap.totals.searchZero += n;
    incMap(snap.surfaces, "search-zero", n, 16);
    incMap(snap.searchZero, q, n, MAX_ZERO_TERMS);
    return snap;
  }
  const agent = event.agent && AGENT_KINDS.has(event.agent) ? event.agent : classifyAgent(event.userAgent);
  snap.totals.requests += n;
  if (surface === "md-twin") { snap.totals.markdown += n; }
  if (surface === "mcp") { snap.totals.mcp += n; }
  incMap(snap.agents, agent, n, 16); incMap(snap.surfaces, surface, n, 16); incMap(snap.statuses, statusBucket(event.status), n, 8);
  return snap;
}

export function mergeSnapshots(a, b) {
  const left = normalizeReport(a), right = normalizeReport(b);
  const out = createEmptySnapshot(right.period >= left.period ? right.period : left.period);
  for (const k of ["requests", "markdown", "mcp", "searchZero"]) { out.totals[k] = left.totals[k] + right.totals[k]; }
  for (const [m, cap] of [["agents", 16], ["surfaces", 16], ["statuses", 8], ["searchZero", MAX_ZERO_TERMS]]) {
    for (const src of [left[m], right[m]]) { for (const [k, v] of Object.entries(src)) { incMap(out[m], k, v, cap); } }
  }
  return out;
}

function topList(map, denom, limit = 10) {
  const entries = Object.entries(map).sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0])).slice(0, limit);
  const total = denom > 0 ? denom : entries.reduce((s, [, v]) => s + v, 0);
  return entries.map(([key, count]) => ({ key, count, pct: total > 0 ? Math.min(100, Math.round((count / total) * 1000) / 10) : 0 }));
}

export function summarizeReport(report) {
  const snap = normalizeReport(report);
  const aiTotal = (snap.agents["mcp-client"] || 0) + (snap.agents["ai-assistant"] || 0) + (snap.agents["ai-crawler"] || 0);
  const aiShare = snap.totals.requests > 0 ? Math.min(100, Math.round((aiTotal / snap.totals.requests) * 1000) / 10) : 0;
  return { schema: snap.schema, period: snap.period, totals: snap.totals, aiShare, topAgents: topList(snap.agents, snap.totals.requests), topSurfaces: topList(snap.surfaces, 0), topStatuses: topList(snap.statuses, snap.totals.requests), topZeroQueries: topList(snap.searchZero, snap.totals.searchZero) };
}
