#!/usr/bin/env node
// Zero-dependency deterministic post-build minifier for built _site/ HTML, SVG, and JS.
// Usage: node script/assets/minify-site.mjs --site DIR [--js] [--html] [--svg] [--json]
// Rejects symlinks and paths outside --site; preserves verbatim HTML/SVG elements.
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";

const KEEP_TAGS = new Set(["pre", "code", "textarea", "script", "style", "title", "text", "tspan"]);
const REGEX_PREV = new Set(["", "(", "[", "{", ",", ";", ":", "=", "!", "&", "|", "?", "+", "-", "*", "%", "<", ">", "~", "^", "/", "\n"]);
const REGEX_KW = new Set(["return", "throw", "case", "in", "of", "typeof", "void", "delete", "new", "yield", "await", "else", "do"]);
const COND_KW = new Set(["if", "while", "for", "with"]);
const isIdent = (c) => c !== "" && /[A-Za-z0-9_$]/.test(c);
const isSpace = (c) => c === " " || c === "\t" || c === "\r" || c === "\n";

function skipString(src, i, q) {
  let j = i + 1;
  while (j < src.length) { if (src[j] === "\\") j += 2; else if (src[j] === q) return j + 1; else j++; }
  return j;
}

function skipRegex(src, i) {
  let j = i + 1, cls = false;
  while (j < src.length) {
    if (src[j] === "\\") { j += 2; continue; }
    if (src[j] === "[") cls = true;
    else if (src[j] === "]") cls = false;
    else if (src[j] === "/" && !cls) { j++; while (j < src.length && /[a-z]/i.test(src[j])) j++; return j; }
    else if (src[j] === "\n") return i + 1;
    j++;
  }
  return j;
}

function scanJs(src, start, emit, stopBrace) {
  let out = "", i = start, last = "", lastWord = "", afterDot = false, sawNl = false, depth = 0;
  const condStack = [];
  const needSpace = (p, n) => (isIdent(p) && isIdent(n)) || (p === "+" && n === "+") || (p === "-" && n === "-") || (p === "/" && n === "/");
  const gap = (nx) => { if (!emit || !out) return; if (sawNl && !";{,:".includes(last)) out += "\n"; else if (needSpace(last, nx)) out += " "; };
  const put = (tok, l, lw = "", dot = false) => { if (emit) { gap(tok[0]); out += tok; } last = l; lastWord = lw; afterDot = dot; sawNl = false; };
  while (i < src.length) {
    const c = src[i], n = src[i + 1] || "";
    if (isSpace(c)) { if (c === "\n" || c === "\r") sawNl = true; i++; continue; }
    if (c === "/" && n === "/") { while (i < src.length && src[i] !== "\n") i++; sawNl = true; continue; }
    if (c === "/" && n === "*") { const e = src.indexOf("*/", i + 2); if (e < 0) break; if (src.slice(i, e).includes("\n")) sawNl = true; i = e + 2; continue; }
    if (stopBrace && c === "}" && depth === 0) return { out, next: i + 1 };
    if (c === "'" || c === '"') { const end = skipString(src, i, c); put(src.slice(i, end), c); i = end; continue; }
    if (c === "`") {
      let j = i + 1;
      while (j < src.length) {
        if (src[j] === "\\") j += 2; else if (src[j] === "`") { j++; break; }
        else if (src[j] === "$" && src[j + 1] === "{") j = scanJs(src, j + 2, false, true).next; else j++;
      }
      put(src.slice(i, j), "`"); i = j; continue;
    }
    if (c === "/" && (REGEX_PREV.has(last) || REGEX_KW.has(lastWord))) {
      const end = skipRegex(src, i); if (end > i + 1) { put(src.slice(i, end), "/"); i = end; continue; }
    }
    if ((c === "+" && n === "+") || (c === "-" && n === "-")) { put(c + n, c + n); i += 2; continue; }
    if (isIdent(c)) {
      let j = i + 1; while (j < src.length && isIdent(src[j])) j++;
      const w = src.slice(i, j); put(w, w[w.length - 1], afterDot ? "" : w); i = j; continue;
    }
    if (c === "{") depth++; else if (c === "}" && depth > 0) depth--;
    else if (c === "(") condStack.push(COND_KW.has(lastWord));
    else if (c === ")") { put(c, condStack.pop() ? "\n" : ")"); i++; continue; }
    put(c, c, "", c === "."); i++;
  }
  return { out: emit ? out + (out ? "\n" : "") : "", next: i };
}

export const minifyJs = (src) => scanJs(src, 0, true, false).out;

function matchOpenTag(src, pos) {
  let j = pos + 1;
  while (j < src.length && /[A-Za-z]/.test(src[j])) j++;
  const tag = src.slice(pos + 1, j).toLowerCase();
  return KEEP_TAGS.has(tag) && (j === src.length || ">/ \t\r\n".includes(src[j])) ? tag : "";
}

function minifyMarkup(src) {
  let out = "", i = 0, seg = 0, inWs = false;
  const flush = (end) => {
    for (const ch of src.slice(seg, end)) {
      if (isSpace(ch)) { if (!inWs && out) { out += " "; inWs = true; } } else { inWs = false; out += ch; }
    }
  };
  while (i < src.length) {
    if (src[i] !== "<") { i++; continue; }
    if (src.startsWith("<!--", i)) {
      flush(i);
      const keep = src[i + 4] === "!" || src[i + 4] === "[", e = src.indexOf("-->", i + 4);
      if (e < 0) { out += src.slice(i); seg = i = src.length; break; }
      if (keep) { out += src.slice(i, e + 3); inWs = false; }
      seg = i = e + 3; continue;
    }
    const tag = matchOpenTag(src, i);
    if (tag) {
      flush(i);
      const re = new RegExp(`</${tag}\\s*>`, "gi"); re.lastIndex = i + 1 + tag.length;
      const m = re.exec(src), end = m ? m.index + m[0].length : src.length;
      out += src.slice(i, end); inWs = false; seg = i = end; continue;
    }
    i++;
  }
  if (seg < src.length) flush(src.length);
  const t = out.trim();
  return t ? `${t}\n` : "";
}

export const minifyHtml = minifyMarkup;
export const minifySvg = minifyMarkup;

function walkFiles(root, dir, out = []) {
  for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, ent.name), st = fs.lstatSync(full);
    if (st.isSymbolicLink()) throw new Error(`refusing symlink: ${full}`);
    if (!path.resolve(full).startsWith(root + path.sep)) throw new Error(`path escape: ${full}`);
    if (st.isDirectory()) walkFiles(root, full, out); else if (st.isFile()) out.push(full);
  }
  return out.sort();
}

export function minifySite(siteDir, { js = true, html = true, svg = true } = {}) {
  if (fs.lstatSync(siteDir).isSymbolicLink()) throw new Error(`refusing symlink site dir: ${siteDir}`);
  const root = fs.realpathSync(siteDir);
  let files = 0, rawBytes = 0, minBytes = 0;
  for (const file of walkFiles(root, root)) {
    const ext = path.extname(file).toLowerCase();
    const fn = ext === ".js" && js ? minifyJs : (ext === ".html" || ext === ".htm") && html ? minifyHtml : ext === ".svg" && svg ? minifySvg : null;
    if (!fn) continue;
    const raw = fs.readFileSync(file, "utf8"), min = fn(raw), rb = Buffer.byteLength(raw), mb = Buffer.byteLength(min);
    files++; rawBytes += rb; if (mb < rb) { fs.writeFileSync(file, min, "utf8"); minBytes += mb; } else minBytes += rb;
  }
  return { files, rawBytes, minBytes, savedPct: rawBytes ? Number(((rawBytes - minBytes) * 100 / rawBytes).toFixed(1)) : 0 };
}

if (process.argv[1] && pathToFileURL(path.resolve(process.argv[1])).href === import.meta.url) {
  const args = process.argv.slice(2); let site = "", asJson = false; const picked = { js: false, html: false, svg: false };
  for (let i = 0; i < args.length; i++) {
    if (args[i] === "--site" && args[i + 1]) site = args[++i];
    else if (args[i] === "--js") picked.js = true; else if (args[i] === "--html") picked.html = true; else if (args[i] === "--svg") picked.svg = true; else if (args[i] === "--json") asJson = true;
    else { console.error("usage: minify-site.mjs --site DIR [--js] [--html] [--svg] [--json]"); process.exit(2); }
  }
  if (!site) { console.error("missing --site DIR"); process.exit(2); }
  const res = minifySite(site, picked.js || picked.html || picked.svg ? picked : { js: true, html: true, svg: true });
  console.log(asJson ? JSON.stringify(res) : `minify-site: ${res.files} files, ${res.rawBytes} -> ${res.minBytes} B (-${res.savedPct}%)`);
}
