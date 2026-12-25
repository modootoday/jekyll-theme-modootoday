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

function buildNode(doc, key, value, depth, maxDepth) {
  if (value === null || typeof value !== "object") {
    const row = doc.createElement("div");
    row.className = "mt-json-leaf";
    if (key !== null) {
      row.appendChild(makeSpan(doc, "mt-json-key", `${key}: `));
    }
    const kind = value === null ? "null" : typeof value;
    const text = kind === "string" ? JSON.stringify(value) : String(value);
    row.appendChild(makeSpan(doc, `mt-json-${kind}`, text));
    return row;
  }
  const isArr = Array.isArray(value);
  const keys = isArr ? value.map((_, i) => String(i)) : Object.keys(value);
  if (depth >= maxDepth || keys.length === 0) {
    const row = doc.createElement("div");
    row.className = "mt-json-leaf";
    if (key !== null) { row.appendChild(makeSpan(doc, "mt-json-key", `${key}: `)); }
    const label = keys.length === 0 ? (isArr ? "[]" : "{}") : (isArr ? `[… ${keys.length} items]` : `{… ${keys.length} keys}`);
    row.appendChild(makeSpan(doc, "mt-json-collapsed", label));
    return row;
  }
  const details = doc.createElement("details");
  details.className = "mt-json-node";
  if (depth < 2) { details.open = true; }
  const summary = doc.createElement("summary");
  if (key !== null) { summary.appendChild(makeSpan(doc, "mt-json-key", `${key}: `)); }
  summary.appendChild(makeSpan(doc, "mt-json-type", isArr ? `Array(${keys.length})` : `Object(${keys.length})`));
  details.appendChild(summary);
  const kids = doc.createElement("div");
  kids.className = "mt-json-children";
  const shown = Math.min(keys.length, MAX_ITEMS);
  for (let i = 0; i < shown; i++) {
    const k = keys[i];
    kids.appendChild(buildNode(doc, isArr ? k : k, isArr ? value[i] : value[k], depth + 1, maxDepth));
  }
  if (keys.length > shown) {
    kids.appendChild(makeSpan(doc, "mt-json-more", `… ${keys.length - shown} more`));
  }
  details.appendChild(kids);
  return details;
}

export function renderJsonTree(doc, value, maxDepth = 6) {
  const wrap = doc.createElement("div");
  wrap.className = "mt-json-tree";
  const depth = Number.isInteger(maxDepth) && maxDepth > 0 ? Math.min(12, maxDepth) : 6;
  wrap.appendChild(buildNode(doc, null, value, 0, depth));
  return wrap;
}
