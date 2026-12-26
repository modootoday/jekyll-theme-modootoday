// Opt-in offline hybrid search: BM25F + optional Int8 vector shard cosine (adr:modootoday/20261226032503).
// Zero external deps, zero innerHTML/inline styles; falls back cleanly to BM25F + bigram overlap if search-vec.json is absent.
import { normalize } from "../../text/normalize.js";
import { plain } from "./query.js";

export const BM25F_K1 = 1.2, BM25F_B = 0.75;
export const FIELD_WEIGHTS = { title: 4, parent: 2, headings: 2.5, tags: 2, text: 1 };
const FIELDS = Object.keys(FIELD_WEIGHTS), CORPUS_CACHE = new WeakMap();
const CJK = /[\p{sc=Han}\p{sc=Hiragana}\p{sc=Katakana}\p{sc=Hangul}]/gu, TOK = /[\p{L}\p{N}]+/gu;
const langBase = (l) => String(l || "").toLowerCase().split("-")[0];
const asText = (v) => (Array.isArray(v) ? v.join(" ") : String(v || ""));
const isNumSeq = (v) => (Array.isArray(v) || ArrayBuffer.isView(v)) && v.length > 0;
function toVec(v) {
  if (v && typeof v === "object" && !isNumSeq(v) && isNumSeq(v.data)) {
    const s = typeof v.scale === "number" && Number.isFinite(v.scale) && v.scale !== 0 ? v.scale : 1;
    const out = Array.from(v.data, (x) => Number(x) * s);
    return out.every(Number.isFinite) ? out : null;
  }
  if (!isNumSeq(v)) { return null; }
  const out = Array.from(v, Number);
  return out.every(Number.isFinite) ? out : null;
}
export function tokenize(input) {
  const out = [];
  for (const m of normalize(asText(input)).match(TOK) || []) {
    const c = m.match(CJK);
    if (!c) { out.push(m); continue; }
    if (c.length !== m.length) { out.push(m); }
    out.push(...c); for (let i = 0; i + 1 < c.length; i++) { out.push(c[i] + c[i + 1]); }
  }
  return out;
}
const bigrams = (s) => {
  const t = normalize(asText(s)).replace(/\s+/g, " ").trim(), set = new Set();
  for (let i = 0; i + 1 < t.length; i++) { set.add(t.slice(i, i + 2)); }
  return set;
};
export function bigramOverlap(a, b) {
  const sa = bigrams(a), sb = bigrams(b);
  if (!sa.size || !sb.size) { return 0; }
  let hit = 0;
  for (const g of sa) { if (sb.has(g)) { hit++; } }
  return (2 * hit) / (sa.size + sb.size);
}
export function cosine(a, b) {
  if (!isNumSeq(a) || !isNumSeq(b)) { return 0; }
  const n = Math.min(a.length, b.length);
  let dot = 0, na = 0, nb = 0;
  for (let i = 0; i < n; i++) { const x = Number(a[i]) || 0, y = Number(b[i]) || 0; dot += x * y; na += x * x; nb += y * y; }
  return na > 0 && nb > 0 ? dot / Math.sqrt(na * nb) : 0;
}
export function vectorShardUrl(indexUrl) {
  const raw = String(indexUrl || "/search.json"), qi = raw.search(/[?#]/);
  const path = qi >= 0 ? raw.slice(0, qi) : raw, suffix = qi >= 0 ? raw.slice(qi) : "";
  return path.replace(/search(?:-([a-z0-9-]+))?\.json$/i, (_, l) => (l ? `search-${l}-vec.json` : "search-vec.json")) + suffix;
}
export function parseVectorShard(raw) {
  if (!raw || typeof raw !== "object") { return null; }
  const vectors = new Map();
  let dim = Number.isInteger(raw.dim) && raw.dim > 0 ? raw.dim : 0;
  const add = (url, rv) => { const v = typeof url === "string" ? toVec(rv) : null; if (v) { dim ||= v.length; if (v.length === dim) { vectors.set(url, v); } } };
  if (Array.isArray(raw)) { raw.forEach((d) => add(d?.url, d?.vec)); }
  else if (Array.isArray(raw.docs)) { raw.docs.forEach((d) => add(d?.url, d?.vec)); }
  else if (raw.vectors && typeof raw.vectors === "object") { Object.entries(raw.vectors).forEach(([u, v]) => add(u, v)); }
  if (!vectors.size) { return null; }
  return { dim, vectors, vocab: raw.vocab && typeof raw.vocab === "object" && !Array.isArray(raw.vocab) ? raw.vocab : null };
}
export function loadVectorShard(win, indexUrl) {
  if (!win?.fetch) { return Promise.resolve(null); }
  const origin = win.location?.origin || "";
  let url;
  try { url = new URL(vectorShardUrl(indexUrl), origin || "https://localhost"); } catch { return Promise.resolve(null); }
  if (origin && url.origin !== origin) { return Promise.resolve(null); }
  return Promise.resolve().then(() => win.fetch(url.pathname + url.search, { credentials: "same-origin" }))
    .then((r) => (!r || r.ok === false ? null : r.json())).then(parseVectorShard).catch(() => null);
}
function embedQuery(qTokens, shard) {
  if (!shard?.vocab || !shard.dim) { return null; }
  const v = new Float64Array(shard.dim); let used = 0;
  for (const t of qTokens) {
    if (!Object.hasOwn(shard.vocab, t)) { continue; }
    const e = shard.vocab[t];
    if (typeof e === "number" && e >= 0 && e < shard.dim) { v[e] += 1; used++; }
    else { const ev = toVec(e); if (ev && ev.length === shard.dim) { for (let i = 0; i < shard.dim; i++) { v[i] += ev[i]; } used++; } }
  }
  return used ? v : null;
}
function corpusStats(docs) {
  if (CORPUS_CACHE.has(docs)) { return CORPUS_CACHE.get(docs); }
  const N = docs.length, avg = {}, df = new Map();
  const stats = docs.map((d) => {
    const s = {}, seen = new Set();
    for (const f of FIELDS) {
      const toks = tokenize(d[f]), tf = new Map();
      for (const t of toks) { tf.set(t, (tf.get(t) || 0) + 1); seen.add(t); }
      s[f] = { len: toks.length, tf }; avg[f] = (avg[f] || 0) + toks.length;
    }
    for (const t of seen) { df.set(t, (df.get(t) || 0) + 1); }
    return s;
  });
  for (const f of FIELDS) { avg[f] = avg[f] / N || 1; }
  const built = { N, avg, df, stats }; CORPUS_CACHE.set(docs, built); return built;
}
export function bm25fScores(docs, qTokens, opts = {}) {
  const k1 = opts.k1 ?? BM25F_K1, b = opts.b ?? BM25F_B, w = opts.weights || FIELD_WEIGHTS;
  if (!docs.length || !qTokens.length) { return new Array(docs.length).fill(0); }
  const { N, avg, df, stats } = corpusStats(docs), terms = [...new Set(qTokens)], fuzzy = opts.useFuzzy && opts.fuzzy;
  const idf = new Map(terms.map((t) => { const d = df.get(t) || 0; return [t, Math.log(1 + (N - d + 0.5) / (d + 0.5))]; }));
  return stats.map((s) => terms.reduce((total, t) => {
    let tfHat = 0;
    for (const f of FIELDS) {
      let tf = s[f].tf.get(t) || 0;
      if (!tf && fuzzy) { for (const [k, v] of s[f].tf) { if (fuzzy(k, t)) { tf += v * 0.6; } } }
      if (tf) { tfHat += (w[f] || 0) * (tf / ((1 - b) + b * (s[f].len / avg[f]))); }
    }
    return tfHat > 0 ? total + idf.get(t) * ((tfHat * (k1 + 1)) / (tfHat + k1)) : total;
  }, 0));
}
export function hybridRank(docs, query, opts = {}) {
  const nq = normalize(asText(query)), base = tokenize(nq);
  const bm25 = bm25fScores(docs, opts.extraTokens ? [...base, ...opts.extraTokens] : base, opts);
  const qVec = opts.queryVec || embedQuery(base, opts.vec), vecMap = opts.vec?.vectors;
  const useVec = Boolean(qVec && vecMap?.size), vecW = opts.vecWeight ?? 1.5, bgW = opts.bigramWeight ?? 0.5;
  const scored = docs.map((item, i) => {
    const dv = useVec ? vecMap.get(item.url) : null;
    const extra = useVec ? (dv ? Math.max(0, cosine(qVec, dv)) * vecW : 0)
      : (nq ? bigramOverlap(nq, `${item.title || ""} ${item.parent || ""} ${asText(item.headings)} ${asText(item.tags)}`) * bgW : 0);
    return { item, score: bm25[i] + extra, len: String(item.title || "").length };
  });
  const out = opts.filterZero === false ? scored : scored.filter((x) => x.score > 0);
  out.sort((a, b) => b.score - a.score || a.len - b.len || String(a.item.title || "").localeCompare(String(b.item.title || "")));
  return out.map((x) => x.item);
}
export function runHybridQuery(docs, q, opts = {}) {
  const { max = 8, syns, mods, useFuzzy, useFacets, activeFacet, docLang, cfgLang, vec } = opts;
  const words = tokenize(q), fz = useFuzzy && mods?.fuzzy;
  const extraTokens = fz && syns ? fz.expandTerms(words, syns).flat().filter((w) => !words.includes(w)) : [];
  let ranked = hybridRank(docs, q, { extraTokens, vec, useFuzzy: Boolean(fz), fuzzy: fz?.fuzzyIncludes });
  for (const l of [docLang, cfgLang]) { const s = ranked.filter((p) => !l || !p.lang || langBase(p.lang) === langBase(l)); if (s.length) { ranked = s; break; } }
  const allHits = ranked;
  if (useFacets && mods?.facets) { ranked = mods.facets.filterByFacet(ranked, activeFacet); }
  return {
    words: extraTokens.length ? [...words, ...extraTokens] : words, allHits,
    hits: ranked.slice(0, max).map((p) => {
      const txt = plain(p.text || "").normalize("NFC"), i = words[0] ? txt.toLowerCase().indexOf(words[0]) : -1;
      const snippet = i > -1 ? (i > 30 ? "…" : "") + txt.slice(Math.max(0, i - 30), i + 70).trim() + "…" : (txt ? txt.slice(0, 100).trim() + (txt.length > 100 ? "…" : "") : "");
      return { title: p.title, parent: p.parent || "", url: p.url, lang: p.lang, snippet };
    }),
  };
}
