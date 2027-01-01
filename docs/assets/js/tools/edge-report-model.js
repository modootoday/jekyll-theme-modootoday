// Pure model, validator, sample snapshot, and CSV/Markdown exporters for <edge-analytics-report>.
export const SCHEMA_VERSION = "modootoday.edge-analytics.v1";
export const MAX_ROWS = 20;
export const MAX_LABEL_LEN = 80;
const UNSAFE_KEYS = new Set(["__proto__", "constructor", "prototype"]);
const FORMULA_RE = /^[=+\-@\t\r]/;
const CTRL_RE = /[\x00-\x1f\x7f-\x9f]/g;
const PERIOD_RE = /^\d{4}-\d{2}(?:-\d{2})?$/;

export const SAMPLE_REPORT = Object.freeze({
  schema: SCHEMA_VERSION,
  period: "2026-12",
  totals: { requests: 1240, markdown: 412, mcp: 185, searchZero: 37 },
  agents: { "ai-crawler": 340, "ai-assistant": 215, "mcp-client": 185, "search-bot": 160, browser: 290, "cli-agent": 50 },
  surfaces: { "md-twin": 412, other: 423, mcp: 185, llms: 118, "api-catalog": 42, skill: 36, "agent-card": 24, "search-zero": 37 },
  statuses: { "2xx": 1120, "3xx": 64, "4xx": 51, "5xx": 5 },
  searchZero: { "custom domain tls": 12, "openapi webhook": 9, "rtl sidebar": 7, "mcp auth header": 5, "pdf print css": 4 },
});

export function sanitizeLabel(raw, maxLen = MAX_LABEL_LEN) {
  if (typeof raw !== "string") { return ""; }
  const cleaned = raw.replace(CTRL_RE, " ").replace(/\s+/g, " ").trim();
  return cleaned.length > maxLen ? cleaned.slice(0, maxLen).trim() : cleaned;
}

const toCount = (v) => { const n = Number(v); return Number.isFinite(n) && n > 0 ? Math.min(Math.floor(n), 1e12) : 0; };

function sanitizeMap(src, limit = MAX_ROWS) {
  const out = {};
  if (!src || typeof src !== "object" || Array.isArray(src)) { return out; }
  let count = 0;
  for (const key of Object.keys(src)) {
    if (UNSAFE_KEYS.has(key)) { continue; }
    const label = sanitizeLabel(key);
    const val = toCount(src[key]);
    if (!label || val <= 0) { continue; }
    if (Object.prototype.hasOwnProperty.call(out, label)) { out[label] += val; }
    else if (count < limit) { count += 1; out[label] = val; }
  }
  return out;
}

export function validateReport(raw) {
  let obj = raw;
  if (typeof raw === "string") {
    if (raw.length > 262144) { return { ok: false, error: "Report JSON exceeds 256 KB limit." }; }
    try { obj = JSON.parse(raw); } catch { return { ok: false, error: "Invalid JSON syntax." }; }
  }
  if (!obj || typeof obj !== "object" || Array.isArray(obj)) { return { ok: false, error: "Report must be a JSON object." }; }
  if (obj.schema !== SCHEMA_VERSION) { return { ok: false, error: `Expected schema "${SCHEMA_VERSION}".` }; }
  const period = typeof obj.period === "string" && PERIOD_RE.test(obj.period.trim()) ? obj.period.trim() : "unknown";
  const t = obj.totals && typeof obj.totals === "object" && !Array.isArray(obj.totals) ? obj.totals : {};
  return {
    ok: true,
    report: {
      schema: SCHEMA_VERSION,
      period,
      totals: { requests: toCount(t.requests), markdown: toCount(t.markdown), mcp: toCount(t.mcp), searchZero: toCount(t.searchZero) },
      agents: sanitizeMap(obj.agents),
      surfaces: sanitizeMap(obj.surfaces),
      statuses: sanitizeMap(obj.statuses),
      searchZero: sanitizeMap(obj.searchZero),
    },
  };
}

function toRows(map, denom) {
  const entries = Object.entries(map || {}).sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0])).slice(0, MAX_ROWS);
  const total = denom > 0 ? denom : entries.reduce((sum, [, v]) => sum + v, 0);
  return entries.map(([key, count]) => ({ key, count, pct: total > 0 ? Math.min(100, Math.round((count / total) * 1000) / 10) : 0 }));
}

export function summarizeReport(report) {
  const r = report?.schema === SCHEMA_VERSION ? report : SAMPLE_REPORT;
  const reqTotal = toCount(r.totals?.requests);
  const aiTotal = toCount(r.agents?.["ai-crawler"]) + toCount(r.agents?.["ai-assistant"]) + toCount(r.agents?.["mcp-client"]);
  const aiShare = reqTotal > 0 ? Math.min(100, Math.round((aiTotal / reqTotal) * 1000) / 10) : 0;
  return {
    period: r.period,
    totals: { ...r.totals },
    aiShare,
    agents: toRows(r.agents, reqTotal),
    surfaces: toRows(r.surfaces, 0),
    statuses: toRows(r.statuses, reqTotal),
    searchZero: toRows(r.searchZero, r.totals?.searchZero || 0),
  };
}

export function escapeCsvCell(value) {
  let s = String(value ?? "").replace(/\r?\n/g, " ");
  if (FORMULA_RE.test(s)) { s = `'${s}`; }
  if (/[",\r\n]/.test(s) || s.startsWith("'")) { return `"${s.replace(/"/g, '""')}"`; }
  return s;
}

export function formatCsv(report) {
  const sum = summarizeReport(report);
  const lines = ["section,key,count,pct"];
  for (const [sec, rows] of [["agents", sum.agents], ["surfaces", sum.surfaces], ["statuses", sum.statuses], ["searchZero", sum.searchZero]]) {
    for (const row of rows) { lines.push([sec, row.key, row.count, row.pct].map(escapeCsvCell).join(",")); }
  }
  return lines.join("\n");
}

const mdCell = (v) => String(v ?? "").replace(/[\r\n]+/g, " ").replace(/\\/g, "\\\\").replace(/\|/g, "\\|");
const mdTable = (title, rows) => rows.length
  ? [`## ${title}`, "", "| Key | Count | Share |", "| --- | ---: | ---: |", ...rows.map((r) => `| ${mdCell(r.key)} | ${r.count} | ${r.pct}% |`), ""]
  : [`## ${title}`, "", "_No data._", ""];

export function formatMarkdown(report) {
  const sum = summarizeReport(report);
  return [
    `# Edge Analytics Report (${mdCell(sum.period)})`, "",
    `- Schema: \`${SCHEMA_VERSION}\``, `- Requests: ${sum.totals.requests}`, `- Markdown twins: ${sum.totals.markdown}`,
    `- MCP calls: ${sum.totals.mcp}`, `- Search-zero queries: ${sum.totals.searchZero}`, `- AI / MCP share: ${sum.aiShare}%`, "",
    ...mdTable("Agents", sum.agents), ...mdTable("Surfaces", sum.surfaces), ...mdTable("Statuses", sum.statuses), ...mdTable("Search-zero queries", sum.searchZero),
  ].join("\n").trimEnd();
}
