// Zero-dependency RFC 9842 Use-As-Dictionary header serializer (adr:modootoday/20261229011504).
// Validates match patterns, id strings, integer ttl, and token type against injection and traversal.

const CTRL_RE = /[\r\n\x00-\x1f\x7f]/;
const NON_LATIN1_RE = /[^\x00-\xff]/;
const SF_TOKEN_RE = /^[A-Za-z*][!#$%&'*+\-.^_`|~0-9A-Za-z:/]*$/;
const ENCODED_DOTDOT_RE = /%2e%2e/i;

function assertLatin1Safe(label, value) {
  if (typeof value !== "string" || CTRL_RE.test(value) || NON_LATIN1_RE.test(value)) {
    throw new TypeError(`Invalid Use-As-Dictionary ${label}`);
  }
}

export function validateDictionaryMatch(raw) {
  assertLatin1Safe("match", raw);
  if (!raw || !raw.startsWith("/")) {
    throw new TypeError(`Use-As-Dictionary match must start with '/': ${JSON.stringify(raw)}`);
  }
  if (raw.includes("//") || raw.includes("\\") || raw.includes('"') || raw.includes("..") || ENCODED_DOTDOT_RE.test(raw)) {
    throw new TypeError(`Unsafe Use-As-Dictionary match: ${JSON.stringify(raw)}`);
  }
  let decoded;
  try {
    decoded = decodeURIComponent(raw);
  } catch {
    throw new TypeError(`Malformed percent-encoding in Use-As-Dictionary match: ${JSON.stringify(raw)}`);
  }
  if (CTRL_RE.test(decoded) || NON_LATIN1_RE.test(decoded) || decoded.includes("//") || decoded.includes("\\") || decoded.includes('"') || decoded.includes("..")) {
    throw new TypeError(`Unsafe decoded Use-As-Dictionary match: ${JSON.stringify(raw)}`);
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
    assertLatin1Safe("id", spec.id);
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
    assertLatin1Safe("type", spec.type);
    if (!SF_TOKEN_RE.test(spec.type)) {
      throw new TypeError(`Invalid Use-As-Dictionary type: ${JSON.stringify(spec.type)}`);
    }
    parts.push(`type=${spec.type}`);
  }

  return parts.join(", ");
}
