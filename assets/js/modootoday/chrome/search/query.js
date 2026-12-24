// Query execution, entity decoding, snippet extraction, and <mark> highlighting for chrome/search.js.
import { normalize, squash, includesAll } from "../../text/normalize.js";

const lang = (l) => l.toLowerCase().split("-")[0];
const ENT = { amp: "&", lt: "<", gt: ">", quot: '"', apos: "'", nbsp: "\u00a0", ndash: "\u2013", mdash: "\u2014", hellip: "\u2026", middot: "\u00b7" };

export const plain = (t) => String(t).replace(/&(?:#x([0-9a-f]+)|#(\d+)|([a-z]+));/gi, (m, x, d, n) => (
  x || d ? ((c) => (c <= 0x10ffff ? String.fromCodePoint(c) : m))(parseInt(x || d, x ? 16 : 10)) : ENT[n.toLowerCase()] || m
));

// Fills span with text, each query word wrapped in <mark>: text nodes only, never markup.
export function marked(el, span, text, words) {
  const low = text.toLowerCase();
  let at = 0;
  for (;;) {
    let next = -1, len = 0;
    for (const w of words) {
      const i = w ? low.indexOf(w, at) : -1;
      if (i > -1 && (next < 0 || i < next)) { next = i; len = w.length; }
    }
    if (next < 0) { break; }
    span.append(text.slice(at, next), Object.assign(el("mark"), { textContent: text.slice(next, next + len) }));
    at = next + len;
  }
  span.append(text.slice(at));
  return span;
}

export function runQuery(d, q, opts) {
  const { byTerms, compact, max, useFuzzy, useFacets, syns, mods, activeFacet, docLang, cfgLang } = opts;
  const words = byTerms ? q.split(/\s+/) : [q], fw = words.map(squash);
  const fz = useFuzzy && mods?.fuzzy, groups = fz ? fz.expandTerms(words, syns) : null;
  const match = (k, f) => (groups ? groups.every((g) => g.some((w) => fz.fuzzyIncludes(k, w)))
    : includesAll(k, words) || (compact && includesAll(f, fw)));
  let hits = d.filter((p) => match(p.k, p.f));
  for (const l of [docLang, cfgLang]) {
    const same = hits.filter((p) => !l || !p.lang || lang(p.lang) == lang(l));
    if (same.length) { hits = same; break; }
  }
  const allHits = hits;
  if (useFacets && mods?.facets) { hits = mods.facets.filterByFacet(hits, activeFacet); }
  hits = (useFuzzy && mods?.rank)
    ? mods.rank.rankHits(hits, words, normalize, fz ? { groups, fuzzy: fz.fuzzyIncludes } : null)
    : (hits.forEach((p) => { const t = normalize(p.title); p.t = match(t, squash(t)); }), hits.sort((a, b) => b.t - a.t));
  return {
    words: groups ? groups.flat() : words,
    allHits,
    hits: hits.slice(0, max).map((p) => {
      const txt = plain(p.text).normalize("NFC"), i = txt.toLowerCase().indexOf(words[0]);
      const snippet = i > -1 ? (i > 30 ? "…" : "") + txt.slice(Math.max(0, i - 30), i + 70).trim() + "…" : "";
      return { title: p.title, parent: p.parent || "", url: p.url, lang: p.lang, snippet };
    }),
  };
}
