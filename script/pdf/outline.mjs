// Zero-dependency PDF outline (/Outlines) parser: maps bookmarks to 1-based page numbers via pdf-inspect.mjs helpers.
import { parseObjects, collectPageIds } from "../../test/system/audit/features/pdf-inspect.mjs";

const unescapeLit = (s) => s.replace(/\\([nrtbf()\\]|[0-7]{1,3})/g, (_, e) =>
  /[0-7]/.test(e[0]) ? String.fromCharCode(parseInt(e, 8)) : (({ n: "\n", r: "\r", t: "\t", b: "\b", f: "\f" })[e] ?? e));

function decodePdfString(token) {
  if (!token) return "";
  if (token.startsWith("<") && token.endsWith(">")) {
    const hex = token.slice(1, -1).replace(/\s+/g, "");
    const bytes = [];
    for (let i = 0; i + 1 < hex.length; i += 2) bytes.push(parseInt(hex.slice(i, i + 2), 16));
    if (bytes[0] === 0xfe && bytes[1] === 0xff) {
      let out = "";
      for (let i = 2; i + 1 < bytes.length; i += 2) out += String.fromCharCode((bytes[i] << 8) | bytes[i + 1]);
      return out;
    }
    if (bytes[0] === 0xff && bytes[1] === 0xfe) {
      let out = "";
      for (let i = 2; i + 1 < bytes.length; i += 2) out += String.fromCharCode(bytes[i] | (bytes[i + 1] << 8));
      return out;
    }
    return Buffer.from(bytes).toString("latin1");
  }
  if (token.startsWith("(") && token.endsWith(")")) {
    const raw = unescapeLit(token.slice(1, -1));
    if (raw.charCodeAt(0) === 0xfe && raw.charCodeAt(1) === 0xff) {
      let out = "";
      for (let i = 2; i + 1 < raw.length; i += 2) out += String.fromCharCode((raw.charCodeAt(i) << 8) | raw.charCodeAt(i + 1));
      return out;
    }
    return raw;
  }
  return token.startsWith("/") ? token.slice(1) : token;
}

function readTitle(dict) {
  const m = dict.match(/\/Title\s*(<[^>]*>|\((?:\\.|[^\\)])*\))/);
  return m ? decodePdfString(m[1]).trim() : "";
}

function resolveRef(objs, id) {
  return objs.has(id) ? objs.get(id).toString("latin1") : null;
}

function collectNamedDests(objs, catalog) {
  const map = new Map();
  const seen = new Set();
  const scanNameTree = (dict) => {
    const names = dict.match(/\/Names\s*\[([\s\S]*?)\]/);
    if (names) {
      const re = /(\((?:\\.|[^\\)])*\)|<[^>]*>|\/\S+)\s+(?:(\d+)\s+\d+\s+R|\[(\d+)\s+\d+\s+R)/g;
      for (const m of names[1].matchAll(re)) {
        const key = decodePdfString(m[1]);
        if (m[3]) {
          map.set(key, Number(m[3]));
        } else if (m[2]) {
          const target = resolveRef(objs, Number(m[2])) || "";
          const dm = target.match(/(?:\/D\s*)?\[\s*(\d+)\s+\d+\s+R/);
          if (dm) map.set(key, Number(dm[1]));
        }
      }
    }
    const kids = dict.match(/\/Kids\s*\[([\s\S]*?)\]/);
    if (kids) {
      for (const r of kids[1].matchAll(/(\d+)\s+\d+\s+R/g)) {
        const id = Number(r[1]);
        if (!seen.has(id)) {
          seen.add(id);
          const child = resolveRef(objs, id);
          if (child) scanNameTree(child);
        }
      }
    }
  };

  const namesRef = catalog.match(/\/Names\s+(\d+)\s+\d+\s+R/);
  const namesDict = namesRef ? resolveRef(objs, Number(namesRef[1])) : catalog;
  if (namesDict) {
    const destsRef = namesDict.match(/\/Dests\s+(\d+)\s+\d+\s+R/);
    const destsDict = destsRef ? resolveRef(objs, Number(destsRef[1])) : null;
    if (destsDict) scanNameTree(destsDict);
  }
  const topDests = catalog.match(/\/Dests\s+(\d+)\s+\d+\s+R/);
  if (topDests) {
    const dict = resolveRef(objs, Number(topDests[1])) || "";
    for (const m of dict.matchAll(/\/([^\s/\[\]<>()]+)\s+(?:\[\s*(\d+)\s+\d+\s+R|(\d+)\s+\d+\s+R)/g)) {
      if (m[2]) map.set(m[1], Number(m[2]));
      else if (m[3]) {
        const dm = (resolveRef(objs, Number(m[3])) || "").match(/\[\s*(\d+)\s+\d+\s+R/);
        if (dm) map.set(m[1], Number(dm[1]));
      }
    }
  }
  return map;
}

function destPageId(objs, dict, namedDests) {
  let dest = dict;
  const actionRef = dict.match(/\/A\s+(\d+)\s+\d+\s+R/);
  const inlineAction = dict.match(/\/A\s*<<([\s\S]*?)>>/);
  if (actionRef) dest = resolveRef(objs, Number(actionRef[1])) || "";
  else if (inlineAction) dest = inlineAction[1];

  const arr = dest.match(/\/(?:Dest|D)\s*\[\s*(\d+)\s+\d+\s+R/);
  if (arr) return Number(arr[1]);
  const named = dest.match(/\/(?:Dest|D)\s*(\((?:\\.|[^\\)])*\)|<[^>]*>|\/[^\s/\[\]<>()]+)/);
  if (named) return namedDests.get(decodePdfString(named[1])) ?? null;
  return null;
}

export function extractOutline(buf) {
  const objs = parseObjects(buf);
  const catalog = [...objs.values()].map((b) => b.toString("latin1")).find((s) => /\/Type\s*\/Catalog\b/.test(s));
  if (!catalog) return [];
  const outlinesRef = catalog.match(/\/Outlines\s+(\d+)\s+\d+\s+R/);
  if (!outlinesRef) return [];
  const pageIndex = new Map(collectPageIds(objs).map((id, i) => [id, i + 1]));
  const namedDests = collectNamedDests(objs, catalog);
  const entries = [];
  const visited = new Set();

  const walk = (id, level) => {
    let cur = id;
    while (cur && !visited.has(cur) && level <= 16) {
      visited.add(cur);
      const dict = resolveRef(objs, cur);
      if (!dict) break;
      const pid = destPageId(objs, dict, namedDests);
      const title = readTitle(dict);
      if (title) entries.push({ level, title, page: pid ? (pageIndex.get(pid) ?? null) : null });
      const first = dict.match(/\/First\s+(\d+)\s+\d+\s+R/);
      if (first) walk(Number(first[1]), level + 1);
      const next = dict.match(/\/Next\s+(\d+)\s+\d+\s+R/);
      cur = next ? Number(next[1]) : null;
    }
  };

  const rootDict = resolveRef(objs, Number(outlinesRef[1]));
  const first = rootDict && rootDict.match(/\/First\s+(\d+)\s+\d+\s+R/);
  if (first) walk(Number(first[1]), 1);
  return entries;
}
