// Zero-dependency PDF object and page-tree parser for script/pdf/outline.mjs.
export function parseObjects(buf) {
  const raw = buf.toString("latin1");
  const objs = new Map();
  const re = /(\d+)\s+(\d+)\s+obj\b/g;
  let m;
  while ((m = re.exec(raw))) {
    const start = m.index + m[0].length;
    const end = raw.indexOf("endobj", start);
    if (end !== -1) { objs.set(Number(m[1]), buf.subarray(start, end)); }
  }
  return objs;
}

export function collectPageIds(objs) {
  const catalog = [...objs.values()].map((b) => b.toString("latin1")).find((s) => /\/Type\s*\/Catalog\b/.test(s));
  const rootRef = catalog && catalog.match(/\/Pages\s+(\d+)\s+\d+\s+R/);
  if (!rootRef) {
    return [...objs.entries()].filter(([, b]) => /\/Type\s*\/Page(?!s)\b/.test(b.toString("latin1"))).map(([id]) => id);
  }
  const out = [];
  const visited = new Set();
  const walk = (id) => {
    if (visited.has(id)) { return; }
    visited.add(id);
    const lat = objs.has(id) ? objs.get(id).toString("latin1") : "";
    if (/\/Type\s*\/Page(?!s)\b/.test(lat)) { out.push(id); return; }
    const kids = lat.match(/\/Kids\s*\[([\s\S]*?)\]/);
    if (kids) { for (const r of kids[1].matchAll(/(\d+)\s+\d+\s+R/g)) { walk(Number(r[1])); } }
  };
  walk(Number(rootRef[1]));
  return out;
}
