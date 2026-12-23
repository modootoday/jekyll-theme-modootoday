// Zero-dependency PDF inspector for real Chromium page.pdf() output: walks the /Catalog -> /Pages -> /Kids tree
// and extracts per-page effective box dimensions (/CropBox or /MediaBox, respecting /Rotate) and visible text.
import zlib from "node:zlib";

export function parseObjects(buf) {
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
  let start = si + 6;
  if (objBuf[start] === 0x0d && objBuf[start + 1] === 0x0a) start += 2;
  else if (objBuf[start] === 0x0a || objBuf[start] === 0x0d) start += 1;
  const ei = lat.lastIndexOf("endstream");
  if (ei === -1 || ei < start) return null;
  let slice = objBuf.subarray(start, ei);
  while (slice.length > 0 && (slice[slice.length - 1] === 0x0a || slice[slice.length - 1] === 0x0d)) slice = slice.subarray(0, slice.length - 1);
  if (/\/FlateDecode\b/.test(lat.slice(0, si))) return zlib.inflateSync(slice);
  return slice;
}

function parseCMap(text) {
  const map = new Map();
  const hexToStr = (h) => {
    const codes = [];
    for (let i = 0; i + 3 < h.length; i += 4) codes.push(parseInt(h.slice(i, i + 4), 16));
    return String.fromCharCode(...codes);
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
  const inlineIdx = resDict.indexOf("/Font");
  const inline = inlineIdx !== -1 && !fm ? resDict.slice(inlineIdx) : "";
  const fontDict = fm && objs.has(Number(fm[1])) ? objs.get(Number(fm[1])).toString("latin1") : (inline || resDict);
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
    const lens = [...new Set([...cmap.keys()].map((k) => k.length))].sort((a, b) => b - a);
    let out = "";
    for (let i = 0; i < h.length; ) {
      const hit = lens.find((l) => i + l <= h.length && cmap.has(h.slice(i, i + l)));
      if (hit) { out += cmap.get(h.slice(i, i + hit)); i += hit; } else i += 2;
    }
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
  const tokRe = /\/(\S+)\s+[\d.]+\s+Tf|\[((?:\\.|[^\\\]])*)\]\s*TJ|\(((?:\\.|[^\\)])*)\)\s*Tj|<([0-9A-Fa-f\s]+)>\s*Tj|\bET\b|\bT\*/g;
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

function getPageBox(objs, dict) {
  let width = 0, height = 0, rot = 0, foundBox = false, foundRot = false;
  for (let i = 0, cur = dict; i < 8 && cur && (!foundBox || !foundRot); i++) {
    if (!foundBox) {
      const box = cur.match(/\/(?:CropBox|MediaBox)\s*\[\s*([\d.-]+)\s+([\d.-]+)\s+([\d.-]+)\s+([\d.-]+)\s*\]/);
      if (box) { width = Math.abs(Number(box[3]) - Number(box[1])); height = Math.abs(Number(box[4]) - Number(box[2])); foundBox = true; }
    }
    if (!foundRot) {
      const r = cur.match(/\/Rotate\s+(-?\d+)/);
      if (r) { rot = ((Number(r[1]) % 360) + 360) % 360; foundRot = true; }
    }
    const p = cur.match(/\/Parent\s+(\d+)\s+\d+\s+R/);
    cur = p && objs.has(Number(p[1])) ? objs.get(Number(p[1])).toString("latin1") : null;
  }
  return rot === 90 || rot === 270 ? { width: height, height: width } : { width, height };
}

export function collectPageIds(objs) {
  const catalog = [...objs.values()].map((b) => b.toString("latin1")).find((s) => /\/Type\s*\/Catalog\b/.test(s));
  const rootRef = catalog && catalog.match(/\/Pages\s+(\d+)\s+\d+\s+R/);
  if (!rootRef) return [...objs.entries()].filter(([, b]) => /\/Type\s*\/Page(?!s)\b/.test(b.toString("latin1"))).map(([id]) => id);
  const out = [], walk = (id) => {
    const lat = objs.has(id) ? objs.get(id).toString("latin1") : "";
    if (/\/Type\s*\/Page(?!s)\b/.test(lat)) { out.push(id); return; }
    const kids = lat.match(/\/Kids\s*\[([\s\S]*?)\]/);
    if (kids) for (const r of kids[1].matchAll(/(\d+)\s+\d+\s+R/g)) walk(Number(r[1]));
  };
  walk(Number(rootRef[1]));
  return out;
}

export function inspectPdf(buf) {
  const objs = parseObjects(buf), pages = [];
  for (const id of collectPageIds(objs)) {
    const lat = objs.get(id).toString("latin1"), { width, height } = getPageBox(objs, lat);
    const rr = lat.match(/\/Resources\s+(\d+)\s+\d+\s+R/);
    const resDict = rr && objs.has(Number(rr[1])) ? objs.get(Number(rr[1])).toString("latin1") : lat;
    const fontMaps = buildFontMaps(objs, resDict), refs = [];
    const arr = lat.match(/\/Contents\s*\[([\s\S]*?)\]/);
    if (arr) for (const r of arr[1].matchAll(/(\d+)\s+\d+\s+R/g)) refs.push(Number(r[1]));
    else { const one = lat.match(/\/Contents\s+(\d+)\s+\d+\s+R/); if (one) refs.push(Number(one[1])); }
    const text = refs.map((cid) => {
      const st = objs.has(cid) ? getStream(objs.get(cid)) : null;
      return st ? extractStreamText(st.toString("latin1"), fontMaps) : "";
    }).join("\n");
    pages.push({ width, height, text });
  }
  return pages;
}
