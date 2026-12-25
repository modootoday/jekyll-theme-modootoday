// UTF-8 byte-boundary truncation and URL/path guards (adr:modootoday/20261225014503).
export const MAX_REQ_BYTES = 16384;
export const MAX_PAGE_BYTES = 65536;
export const MAX_INDEX_BYTES = 2097152;
export const MAX_LIMIT = 50;

const ENC = new TextEncoder();
const DEC = new TextDecoder("utf-8", { fatal: false });
const LANG_RE = /^[A-Za-z]{2,8}(?:-[A-Za-z0-9]{2,8})?$/;

export const byteLen = (s) => ENC.encode(String(s ?? "")).byteLength;
export const decodeUtf8 = (bytes) => DEC.decode(bytes);
export const safeLang = (lang) => (typeof lang === "string" && LANG_RE.test(lang) ? lang : "");
export const safeLink = (s) => encodeURI(s).replace(/[<>;,"]/g, (c) => `%${c.charCodeAt(0).toString(16).toUpperCase()}`);

function seqLength(leadByte) {
  if ((leadByte & 0x80) === 0) { return 1; }
  if ((leadByte & 0xE0) === 0xC0) { return 2; }
  if ((leadByte & 0xF0) === 0xE0) { return 3; }
  if ((leadByte & 0xF8) === 0xF0) { return 4; }
  return 1;
}

export function utf8BoundaryEnd(bytes, maxBytes) {
  if (maxBytes <= 0) { return 0; }
  if (bytes.byteLength <= maxBytes) { return bytes.byteLength; }
  let end = maxBytes;
  let lead = end - 1;
  while (lead > 0 && (bytes[lead] & 0xC0) === 0x80 && end - lead < 4) { lead--; }
  const needed = seqLength(bytes[lead]);
  if (end - lead < needed) { end = lead; }
  return end;
}

export function truncateUtf8Bytes(bytes, maxBytes = MAX_PAGE_BYTES) {
  const buf = bytes instanceof Uint8Array ? bytes : new Uint8Array(bytes);
  if (buf.byteLength <= maxBytes) {
    return { text: DEC.decode(buf), truncated: false };
  }
  const end = utf8BoundaryEnd(buf, maxBytes);
  return { text: DEC.decode(buf.subarray(0, end)), truncated: true };
}

export function truncateUtf8(str, maxBytes = MAX_PAGE_BYTES) {
  return truncateUtf8Bytes(ENC.encode(String(str ?? "")), maxBytes);
}

export function formatCappedBytes(bytes, maxBytes = MAX_PAGE_BYTES, forceTruncated = false) {
  const buf = bytes instanceof Uint8Array ? bytes : new Uint8Array(bytes);
  if (!forceTruncated && buf.byteLength <= maxBytes) {
    return DEC.decode(buf);
  }
  const notice = `\n\n[truncated at ${maxBytes} bytes]`;
  const budget = Math.max(0, maxBytes - byteLen(notice));
  const end = utf8BoundaryEnd(buf, budget);
  return `${DEC.decode(buf.subarray(0, end))}${notice}`;
}

export function hasControlOrBackslash(str) {
  for (let i = 0; i < str.length; i++) {
    const c = str.charCodeAt(i);
    if (c <= 0x1f || c === 0x7f || c === 0x5c) { return true; }
  }
  return false;
}

export function safePath(raw) {
  if (typeof raw !== "string" || !raw) { return null; }
  const qIdx = raw.indexOf("?");
  const hIdx = raw.indexOf("#");
  const cut = qIdx === -1 ? hIdx : hIdx === -1 ? qIdx : Math.min(qIdx, hIdx);
  let cur = cut === -1 ? raw : raw.slice(0, cut);
  for (let i = 0; i < 3; i++) {
    let next;
    try { next = decodeURIComponent(cur); } catch { return null; }
    if (next === cur) { break; }
    cur = next;
  }
  if (hasControlOrBackslash(cur) || cur.startsWith("//") || cur.includes("://")) { return null; }
  const clean = cur.replace(/^\/+/, "");
  return clean && clean.split("/").some((s) => s === "." || s === "..") ? null : `/${clean}`;
}
