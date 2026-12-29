// Zero-dependency RFC 9842 Use-As-Dictionary header serializer (adr:modootoday/20261229011504).
// Validates match patterns, id strings, integer ttl, and token type against injection and traversal.

const CTRL_RE = /[\r\n\x00-\x1f\x7f]/;
const NON_ASCII_PRINT_RE = /[^\x20-\x7e]/;
const SF_TOKEN_RE = /^[A-Za-z*][!#$%&'*+\-.^_`|~0-9A-Za-z:/]*$/;
const ENCODED_DOTDOT_RE = /%2e%2e/i;

function assertSfStringSafe(label, value) {
  if (typeof value !== "string" || CTRL_RE.test(value) || NON_ASCII_PRINT_RE.test(value)) {
    throw new TypeError(`Invalid Use-As-Dictionary ${label}`);
  }
}

function assertSafeMatchPass(raw, cur) {
  if (CTRL_RE.test(cur) || NON_ASCII_PRINT_RE.test(cur) || cur.includes("//") || cur.includes("\\") || cur.includes('"') || cur.includes("..") || ENCODED_DOTDOT_RE.test(cur)) {
    throw new TypeError(`Unsafe Use-As-Dictionary match: ${JSON.stringify(raw)}`);
  }
}

export function validateDictionaryMatch(raw) {
  assertSfStringSafe("match", raw);
  if (!raw || !raw.startsWith("/")) {
    throw new TypeError(`Use-As-Dictionary match must start with '/': ${JSON.stringify(raw)}`);
  }
  assertSafeMatchPass(raw, raw);
  let cur = raw;
  for (let pass = 0; pass < 3; pass += 1) {
    let next;
    try {
      next = decodeURIComponent(cur);
    } catch {
      throw new TypeError(`Malformed percent-encoding in Use-As-Dictionary match: ${JSON.stringify(raw)}`);
    }
    if (next === cur) { return raw; }
    assertSafeMatchPass(raw, next);
    cur = next;
  }
  let extra;
  try {
    extra = decodeURIComponent(cur);
  } catch {
    throw new TypeError(`Malformed percent-encoding in Use-As-Dictionary match: ${JSON.stringify(raw)}`);
  }
  if (extra !== cur) {
    throw new TypeError(`Excessive percent-encoding in Use-As-Dictionary match: ${JSON.stringify(raw)}`);
  }
  return raw;
}

export function buildUseAsDictionaryHeader(opt) {
  if (opt === undefined || opt === null) { return ""; }
  const spec = typeof opt === "string" ? { match: opt } : opt;
  if (!spec || typeof spec !== "object" || Array.isArray(spec)) {
    throw new TypeError("useAsDictionary must be a string or plain object");
  }
  const match = validateDictionaryMatch(spec.match);
  const parts = [`match="${match}"`];

  if (spec.id !== undefined && spec.id !== null) {
    assertSfStringSafe("id", spec.id);
    if (!spec.id.trim() || spec.id.includes('"') || spec.id.includes("\\")) {
      throw new TypeError(`Invalid Use-As-Dictionary id: ${JSON.stringify(spec.id)}`);
    }
    parts.push(`id="${spec.id}"`);
  }

  if (spec.ttl !== undefined && spec.ttl !== null) {
    if (typeof spec.ttl !== "number" || !Number.isSafeInteger(spec.ttl) || spec.ttl < 0) {
      throw new TypeError(`Invalid Use-As-Dictionary ttl: ${JSON.stringify(spec.ttl)}`);
    }
    parts.push(`ttl=${spec.ttl}`);
  }

  if (spec.type !== undefined && spec.type !== null) {
    assertSfStringSafe("type", spec.type);
    if (!SF_TOKEN_RE.test(spec.type)) {
      throw new TypeError(`Invalid Use-As-Dictionary type: ${JSON.stringify(spec.type)}`);
    }
    parts.push(`type=${spec.type}`);
  }

  return parts.join(", ");
}
