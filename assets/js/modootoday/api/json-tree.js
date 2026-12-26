// DOM-only collapsible JSON tree viewer (adr:modootoday/20261225014504). Zero HTML sinks, Trusted Types clean.
const MAX_ITEMS = 200;

export function safeJsonParse(raw) {
  if (typeof raw !== "string") { return { ok: false, value: null, error: "Expected JSON string" }; }
  try { return { ok: true, value: JSON.parse(raw), error: "" }; }
  catch (err) { return { ok: false, value: null, error: err?.message || "Invalid JSON" }; }
}

function makeSpan(doc, cls, text) {
  const el = doc.createElement("span");
  el.className = cls;
  el.textContent = text;
  return el;
}

function buildNode(doc, key, value, depth, maxDepth, labels) {
  if (value === null || typeof value !== "object") {
    const row = doc.createElement("div");
    row.className = "mt-json-leaf";
    if (key !== null) { row.appendChild(makeSpan(doc, "mt-json-key", `${key}: `)); }
    const kind = value === null ? "null" : typeof value;
    row.appendChild(makeSpan(doc, `mt-json-${kind}`, kind === "string" ? JSON.stringify(value) : String(value)));
    return row;
  }
  const isArr = Array.isArray(value);
  const total = isArr ? value.length : Object.keys(value).length;
  if (depth >= maxDepth || total === 0) {
    const row = doc.createElement("div");
    row.className = "mt-json-leaf";
    if (key !== null) { row.appendChild(makeSpan(doc, "mt-json-key", `${key}: `)); }
    const tpl = isArr ? (labels.items || "[n] items") : (labels.keys || "[n] keys");
    const label = total === 0 ? (isArr ? "[]" : "{}") : (isArr ? `[… ${tpl.replace("[n]", total)}]` : `{… ${tpl.replace("[n]", total)}}`);
    row.appendChild(makeSpan(doc, "mt-json-collapsed", label));
    return row;
  }
  const details = doc.createElement("details");
  details.className = "mt-json-node";
  if (depth < 2) { details.open = true; }
  const summary = doc.createElement("summary");
  if (key !== null) { summary.appendChild(makeSpan(doc, "mt-json-key", `${key}: `)); }
  summary.appendChild(makeSpan(doc, "mt-json-type", isArr ? `Array(${total})` : `Object(${total})`));
  details.appendChild(summary);
  const kids = doc.createElement("div");
  kids.className = "mt-json-children";
  const shown = Math.min(total, MAX_ITEMS);
  if (isArr) {
    for (let i = 0; i < shown; i++) { kids.appendChild(buildNode(doc, String(i), value[i], depth + 1, maxDepth, labels)); }
  } else {
    const keys = Object.keys(value).slice(0, shown);
    for (let i = 0; i < keys.length; i++) { kids.appendChild(buildNode(doc, keys[i], value[keys[i]], depth + 1, maxDepth, labels)); }
  }
  if (total > shown) {
    const moreTpl = labels.more || "[n] more";
    kids.appendChild(makeSpan(doc, "mt-json-more", `… ${moreTpl.replace("[n]", total - shown)}`));
  }
  details.appendChild(kids);
  return details;
}

export function renderJsonTree(doc, value, maxDepth = 6, labels = {}) {
  const wrap = doc.createElement("div");
  wrap.className = "mt-json-tree";
  const depth = Number.isInteger(maxDepth) && maxDepth > 0 ? Math.min(12, maxDepth) : 6;
  wrap.appendChild(buildNode(doc, null, value, 0, depth, labels));
  return wrap;
}
