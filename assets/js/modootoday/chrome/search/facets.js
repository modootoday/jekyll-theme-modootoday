// Opt-in section/tag facets for header search (adr:modootoday/20261223091505). Uses textContent only (CSP/TT clean).
export function facetOf(item) {
  if (item.section) { return String(item.section); }
  if (Array.isArray(item.tags) && item.tags.length) { return String(item.tags[0]); }
  const seg = String(item.url || "").replace(/^\/+/, "").split("/")[0];
  return seg && !seg.includes(".") ? seg : "";
}

export function collectFacets(hits) {
  const counts = new Map();
  for (const h of hits) {
    const f = facetOf(h);
    if (f) { counts.set(f, (counts.get(f) || 0) + 1); }
  }
  return [...counts.entries()]
    .map(([value, count]) => ({ value, count }))
    .sort((a, b) => b.count - a.count || a.value.localeCompare(b.value));
}

export function filterByFacet(hits, active) {
  if (!active) { return hits; }
  return hits.filter((h) => facetOf(h) === active);
}

export function renderFacets(doc, container, facets, active, onPick) {
  container.textContent = "";
  if (facets.length < 2 && !active) { container.hidden = true; return; }
  container.hidden = false;
  for (const f of facets) {
    const btn = doc.createElement("button");
    btn.type = "button";
    btn.className = "mt-search-facet";
    btn.setAttribute("aria-pressed", active === f.value ? "true" : "false");
    btn.textContent = `${f.value} (${f.count})`;
    btn.addEventListener("click", () => onPick(active === f.value ? "" : f.value));
    container.append(btn);
  }
}
