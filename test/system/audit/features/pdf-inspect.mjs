// Zero-dependency PDF inspector for real Chromium page.pdf() output: extracts per-page MediaBox dimensions
// and visible text (handling FlateDecode streams, literal/hex PDF strings, and ToUnicode CMaps).
import zlib from "node:zlib";

function parseObjects(buf) {
  const raw = buf.toString("latin1"), objs = new Map(), re = /(\d+)\s+(\d+)\s+obj\b/g;
  let m;
  while ((m = re.exec(raw))) {
    const start = m.index + m[0].length, end = raw.indexOf("endobj", start);
    if (end !== -1) objs.set(Number(m[1]), buf.subarray(start, end));
  }
  return objs;
}

function getStream(objBuf) {
  const lat = objBuf.toString("latin1"), si = lat.indexOf("stream");
  if (si === -1) return null;
  let dataStart = si + 6;
  if (objBuf[dataStart] === 0x0d && objBuf[dataStart + 1] === 0x0a) dataStart += 2;
  else if (objBuf[dataStart] === 0x0a || objBuf[dataStart] === 0x0d) dataStart += 1;
  const ei = lat.lastIndexOf("endstream");
  if (ei === -1 || ei < dataStart) return null;
  let slice = objBuf.subarray(dataStart, ei);
  while (slice.length > 0 && (slice[slice.length - 1] === 0x0a || slice[slice.length - 1] === 0x0d)) slice = slice.subarray(0, slice.length - 1);
  if (/\/FlateDecode\b/.test(lat.slice(0, si))) {
    try { return zlib.inflateSync(slice); } catch { return slice; }
  }
  return slice;
}

function parseCMap(text) {
  const map = new Map();
  const hexToStr = (h) => {
    let out = "";
    for (let i = 0; i + 3 < h.length; i += 4) out += String.fromCharCode(parseInt(h.slice(i, i + 4), 16));
    return out;
  };
  for (const blk of text.matchAll(/beginbfchar([\s\S]*?)endbfchar/g)) {
    for (const pair of blk[1].matchAll(/<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>/g)) map.set(pair[1].toUpperCase(), hexToStr(pair[2]));
  }
  for (const blk of text.matchAll(/beginbfrange([\s\S]*?)endbfrange/g)) {
    for (const line of blk[1].matchAll(/<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>/g)) {
      const a = parseInt(line[1], 16), b = parseInt(line[2], 16), w = line[1].length;
      for (let code = a, dst = parseInt(line[3], 16); code <= b; code++, dst++) {
        map.set(code.toString(16).toUpperCase().padStart(w, "0"), String.fromCharCode(dst));
      }
    }
  }
  return map;
}

function buildFontMaps(objs, resDict) {
  const maps = new Map();
  const fm = resDict.match(/\/Font\s+(\d+)\s+\d+\s+R/);
  const inline = resDict.match(/\/Font\s*<<([\s\S]*?)>>/);
  const fontDict = fm && objs.has(Number(fm[1])) ? objs.get(Number(fm[1])).toString("latin1") : (inline ? inline[1] : resDict);
  for (const ref of fontDict.matchAll(/\/(\S+)\s+(\d+)\s+\d+\s+R/g)) {
    const fObj = objs.get(Number(ref[2]));
    const tu = fObj && fObj.toString("latin1").match(/\/ToUnicode\s+(\d+)\s+\d+\s+R/);
    const st = tu && objs.has(Number(tu[1])) ? getStream(objs.get(Number(tu[1]))) : null;
    if (st) maps.set(ref[1], parseCMap(st.toString("latin1")));
  }
  return maps;
}

function decodeHex(hex, cmap) {
  const h = hex.replace(/\s+/g, "").toUpperCase();
  if (cmap && cmap.size > 0) {
    const keyLen = [...cmap.keys()][0].length;
    let out = "";
    for (let i = 0; i + keyLen <= h.length; i += keyLen) out += cmap.get(h.slice(i, i + keyLen)) ?? "";
    return out;
  }
  let out = "";
  for (let i = 0; i + 1 < h.length; i += 2) out += String.fromCharCode(parseInt(h.slice(i, i + 2), 16));
  return out;
}

const unescapeLit = (s) => s.replace(/\\([nrtbf()\\]|[0-7]{1,3})/g, (_, e) =>
  /[0-7]/.test(e[0]) ? String.fromCharCode(parseInt(e, 8)) : (({ n: "\n", r: "\r", t: "\t", b: "\b", f: "\f" })[e] ?? e));

function extractStreamText(streamText, fontMaps) {
  let font = null, out = "";
  const tokRe = /\/(\S+)\s+[\d.]+\s+Tf|\[((?:\\.|[^\]])*)\]\s*TJ|\(((?:\\.|[^\\)])*)\)\s*Tj|<([0-9A-Fa-f\s]+)>\s*Tj|\bET\b|\bT\*/g;
  for (const m of streamText.matchAll(tokRe)) {
    if (m[1]) font = m[1];
    else if (m[2]) {
      for (const p of m[2].matchAll(/\(((?:\\.|[^\\)])*)\)|<([0-9A-Fa-f\s]+)>/g)) {
        out += p[1] !== undefined ? unescapeLit(p[1]) : decodeHex(p[2], fontMaps.get(font));
      }
      out += " ";
    } else if (m[3] !== undefined) out += unescapeLit(m[3]) + " ";
    else if (m[4] !== undefined) out += decodeHex(m[4], fontMaps.get(font)) + " ";
    else out += "\n";
  }
  return out.replace(/[ \t]+/g, " ");
}

function getMediaBox(objs, dict) {
  for (let i = 0, cur = dict; i < 6 && cur; i++) {
    const mb = cur.match(/\/MediaBox\s*\[\s*([\d.-]+)\s+([\d.-]+)\s+([\d.-]+)\s+([\d.-]+)\s*\]/);
    if (mb) return { width: Number(mb[3]) - Number(mb[1]), height: Number(mb[4]) - Number(mb[2]) };
    const p = cur.match(/\/Parent\s+(\d+)\s+\d+\s+R/);
    cur = p && objs.has(Number(p[1])) ? objs.get(Number(p[1])).toString("latin1") : null;
  }
  return { width: 0, height: 0 };
}

export function inspectPdf(buf) {
  const objs = parseObjects(buf), pages = [];
  for (const [, objBuf] of objs) {
    const lat = objBuf.toString("latin1");
    if (!/\/Type\s*\/Page(?!s)\b/.test(lat)) continue;
    const { width, height } = getMediaBox(objs, lat);
    const rr = lat.match(/\/Resources\s+(\d+)\s+\d+\s+R/);
    const resDict = rr && objs.has(Number(rr[1])) ? objs.get(Number(rr[1])).toString("latin1") : lat;
    const fontMaps = buildFontMaps(objs, resDict), refs = [];
    const arr = lat.match(/\/Contents\s*\[([\s\S]*?)\]/);
    if (arr) for (const r of arr[1].matchAll(/(\d+)\s+\d+\s+R/g)) refs.push(Number(r[1]));
    else { const one = lat.match(/\/Contents\s+(\d+)\s+\d+\s+R/); if (one) refs.push(Number(one[1])); }
    const text = refs.map((id) => {
      const st = objs.has(id) ? getStream(objs.get(id)) : null;
      return st ? extractStreamText(st.toString("latin1"), fontMaps) : "";
    }).join("\n");
    pages.push({ width, height, text });
  }
  return pages;
}
