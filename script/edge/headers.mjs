// Zero-dependency declarative edge response header helper (adr:modootoday/20261228194504).
// Emits Content-Usage, Content-Signal, Speculation-Rules, and RFC 8288 Link headers with CRLF/control-char guards.

const HEADER_NAME_RE = /^[!#$%&'*+\-.^_`|~0-9A-Za-z]+$/;
const CTRL_RE = /[\r\n\x00-\x1f\x7f]/;
const REL_RE = /^[A-Za-z0-9._: -]+$/;

export const hasHeaderControlChars = (value) => CTRL_RE.test(String(value));

export function assertSafeHeader(name, value) {
  if (typeof name !== "string" || !name || hasHeaderControlChars(name) || !HEADER_NAME_RE.test(name)) {
    throw new TypeError(`Invalid HTTP header name: ${JSON.stringify(name)}`);
  }
  if (typeof value !== "string" || hasHeaderControlChars(value)) {
    throw new TypeError(`Invalid HTTP header value for ${name}`);
  }
  return value;
}

function validateLinkHref(raw) {
  if (typeof raw !== "string" || !raw || hasHeaderControlChars(raw) || /[\s<>"]/.test(raw)) {
    throw new TypeError(`Invalid Link href: ${JSON.stringify(raw)}`);
  }
  if (raw.startsWith("/") && !raw.startsWith("//")) { return raw; }
  let u;
  try { u = new URL(raw); } catch { throw new TypeError(`Invalid Link href: ${JSON.stringify(raw)}`); }
  if (u.protocol !== "https:" && u.protocol !== "http:") {
    throw new TypeError(`Unsupported Link href scheme: ${JSON.stringify(raw)}`);
  }
  if (u.username || u.password) {
    throw new TypeError(`Link href must not include userinfo: ${JSON.stringify(raw)}`);
  }
  return raw;
}

function formatLinkEntry(entry, defaultRel, defaultType) {
  if (typeof entry === "string") {
    if (defaultRel) {
      return formatLinkEntry({ href: entry, rel: defaultRel, type: defaultType });
    }
    const clean = entry.trim();
    if (!clean || hasHeaderControlChars(clean)) {
      throw new TypeError(`Invalid Link entry: ${JSON.stringify(entry)}`);
    }
    return clean;
  }
  if (!entry || typeof entry !== "object") {
    throw new TypeError(`Invalid Link entry: ${JSON.stringify(entry)}`);
  }
  const href = validateLinkHref(entry.href);
  const rel = entry.rel ?? defaultRel;
  if (typeof rel !== "string" || !rel.trim() || hasHeaderControlChars(rel) || !REL_RE.test(rel)) {
    throw new TypeError(`Invalid Link rel: ${JSON.stringify(rel)}`);
  }
  const parts = [`<${href}>`, `rel="${rel.trim()}"`];
  const type = entry.type ?? defaultType;
  if (type !== undefined && type !== null && type !== "") {
    if (typeof type !== "string" || hasHeaderControlChars(type) || /["\\]/.test(type)) {
      throw new TypeError(`Invalid Link type: ${JSON.stringify(type)}`);
    }
    parts.push(`type="${type.trim()}"`);
  }
  if (entry.title !== undefined && entry.title !== null && entry.title !== "") {
    if (typeof entry.title !== "string" || hasHeaderControlChars(entry.title) || /["\\]/.test(entry.title)) {
      throw new TypeError(`Invalid Link title: ${JSON.stringify(entry.title)}`);
    }
    parts.push(`title="${entry.title.trim()}"`);
  }
  return parts.join("; ");
}

function buildLinkHeader(opts) {
  const entries = [];
  if (opts.links !== undefined && opts.links !== null) {
    if (!Array.isArray(opts.links)) {
      throw new TypeError("links option must be an array");
    }
    for (const item of opts.links) {
      entries.push(formatLinkEntry(item));
    }
  }
  if (opts.describedby !== undefined && opts.describedby !== null && opts.describedby !== "") {
    entries.push(formatLinkEntry(opts.describedby, "describedby"));
  }
  if (opts.apiCatalog !== undefined && opts.apiCatalog !== null && opts.apiCatalog !== "") {
    entries.push(formatLinkEntry(opts.apiCatalog, "api-catalog", "application/linkset+json"));
  }
  if (opts.markdownAlt !== undefined && opts.markdownAlt !== null && opts.markdownAlt !== "") {
    entries.push(formatLinkEntry(opts.markdownAlt, "alternate", "text/markdown"));
  }
  return entries.length ? [...new Set(entries)].join(", ") : "";
}

export function buildEdgeHeaders(opts = {}) {
  if (!opts || typeof opts !== "object") { return {}; }
  const out = {};
  const scalarMap = [
    ["contentUsage", "Content-Usage"],
    ["contentSignal", "Content-Signal"],
    ["speculationRules", "Speculation-Rules"],
  ];
  for (const [key, headerName] of scalarMap) {
    const raw = opts[key];
    if (raw === undefined || raw === null) { continue; }
    if (typeof raw !== "string") {
      throw new TypeError(`Header option ${key} must be a string`);
    }
    assertSafeHeader(headerName, raw);
    const trimmed = raw.trim();
    if (trimmed) { out[headerName] = trimmed; }
  }
  const link = buildLinkHeader(opts);
  if (link) {
    assertSafeHeader("Link", link);
    out.Link = link;
  }
  return out;
}

export function mergeLinkHeaders(existing, added) {
  const seen = new Set();
  for (const src of [existing, added]) {
    for (const part of String(src || "").split(",")) {
      const t = part.trim();
      if (t) { seen.add(t); }
    }
  }
  return [...seen].join(", ");
}

export function applyEdgeHeaders(response, opts) {
  if (!opts) { return response; }
  const built = buildEdgeHeaders(opts);
  const names = Object.keys(built);
  if (!names.length) { return response; }
  const headers = new Headers(response.headers);
  for (const name of names) {
    if (name === "Link") {
      headers.set("Link", mergeLinkHeaders(headers.get("link"), built.Link));
    } else {
      headers.set(name, built[name]);
    }
  }
  return new Response(response.body, { status: response.status, statusText: response.statusText, headers });
}
