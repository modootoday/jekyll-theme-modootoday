// Header search over /search.json (or /<lang>/search.json). chrome/search-keys.js imports it on first use; matching is text/normalize.js.
import { normalize, squash, includesAll } from "../text/normalize.js";

const lang = (l) => l.toLowerCase().split("-")[0];

const ENT = { amp: "&", lt: "<", gt: ">", quot: '"', apos: "'", nbsp: "\u00a0", ndash: "\u2013", mdash: "\u2014", hellip: "\u2026", middot: "\u00b7" };
const plain = (t) => String(t).replace(/&(?:#x([0-9a-f]+)|#(\d+)|([a-z]+));/gi, (m, x, d, n) => x || d ? ((c) => c <= 0x10ffff ? String.fromCodePoint(c) : m)(parseInt(x || d, x ? 16 : 10)) : ENT[n.toLowerCase()] || m);

export function init(root) {
  const doc = root.ownerDocument || root, win = doc.defaultView;
  const box = root.querySelector(".mt-search");
  if (!box || box.mtRender) { return; }
  const input = box.querySelector("input"), out = box.querySelector("ul"), cfg = box.dataset;
  const byTerms = cfg.match == "terms", compact = cfg.compact != null, max = +cfg.results || 8;
  const useFuzzy = cfg.fuzzy != null || !!cfg.synonyms, useFacets = cfg.facets != null;
  let syns = null, mods = null, activeFacet = "";
  if (cfg.synonyms) { try { syns = JSON.parse(cfg.synonyms); } catch { syns = null; } }
  const el = (t, c) => Object.assign(doc.createElement(t), { className: c || "" });
  const prep = (d) => {
    d.forEach((p) => { p.k = normalize((p.parent ? p.parent + " " : "") + p.title + " " + p.text); p.f = compact && squash(p.k); });
    return d;
  };
  let data;
  const fetchJson = (u) => win.fetch(u).then((r) => (r.ok === false ? Promise.reject(r.status) : r.json()));
  const rootIdx = cfg.index.replace(/\/[^/]+\/search\.json$/, "/search.json");
  const loadMods = () => (mods || !useFuzzy && !useFacets ? Promise.resolve(mods) : Promise.all([
    useFuzzy ? import("./search/fuzzy.js") : null,
    useFuzzy ? import("./search/rank.js") : null,
    useFacets ? import("./search/facets.js") : null,
  ]).then(([fuzzy, rank, facets]) => (mods = { fuzzy, rank, facets })).catch(() => (mods = {})));
  const load = () => data || (data = Promise.all([
    fetchJson(cfg.index).catch(() => (rootIdx !== cfg.index ? fetchJson(rootIdx) : Promise.reject())).then(prep),
    loadMods(),
  ]).then(([d]) => d).catch(() => { data = null; return []; }));
  // Fills span with text, each query word wrapped in <mark>: text nodes only, never markup.
  const marked = (span, text, words) => {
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
  };
  const query = (d, q) => {
    const words = byTerms ? q.split(/\s+/) : [q], fw = words.map(squash);
    const fz = useFuzzy && mods?.fuzzy, groups = fz ? fz.expandTerms(words, syns) : null;
    const match = (k, f) => groups ? groups.every((g) => g.some((w) => fz.fuzzyIncludes(k, w)))
      : includesAll(k, words) || (compact && includesAll(f, fw));
    let hits = d.filter((p) => match(p.k, p.f));
    for (const l of [doc.documentElement.lang, cfg.lang]) {
      const same = hits.filter((p) => !l || !p.lang || lang(p.lang) == lang(l));
      if (same.length) { hits = same; break; }
    }
    const allHits = hits;
    if (useFacets && mods?.facets) { hits = mods.facets.filterByFacet(hits, activeFacet); }
    hits = (useFuzzy && mods?.rank) ? mods.rank.rankHits(hits, words, normalize, fz ? { groups, fuzzy: fz.fuzzyIncludes } : null)
      : (hits.forEach((p) => { const t = normalize(p.title); p.t = match(t, squash(t)); }), hits.sort((a, b) => b.t - a.t));
    return {
      words: groups ? groups.flat() : words, allHits,
      hits: hits.slice(0, max).map((p) => {
        const txt = plain(p.text).normalize("NFC"), i = txt.toLowerCase().indexOf(words[0]);
        const snippet = i > -1 ? (i > 30 ? "…" : "") + txt.slice(Math.max(0, i - 30), i + 70).trim() + "…" : "";
        return { title: p.title, parent: p.parent || "", url: p.url, lang: p.lang, snippet };
      }),
    };
  };
  const show = (d, q, field, list) => {
    if (normalize(field.value.trim()) != q) { return; }
    const { words, allHits, hits } = query(d, q);
    if (useFacets && mods?.facets) {
      let bar = list.previousElementSibling?.classList?.contains("mt-search-facets") ? list.previousElementSibling : null;
      if (!bar) { bar = el("div", "mt-search-facets"); list.before(bar); }
      mods.facets.renderFacets(doc, bar, mods.facets.collectFacets(allHits), activeFacet, (v) => { activeFacet = v; show(d, q, field, list); });
    }
    list.textContent = "";
    hits.forEach((p) => {
      const li = el("li"), a = el("a");
      a.href = p.url;
      a.append(marked(el("span", "mt-search-title"), p.parent ? p.parent + " · " + p.title : p.title, words));
      if (p.snippet) { a.append(marked(el("span", "mt-search-snippet"), p.snippet, words)); }
      li.append(a); list.append(li);
    });
  };
  // One Han, kana or Hangul character is already a word (표, 表).
  const cjk = /[\p{sc=Han}\p{sc=Hiragana}\p{sc=Katakana}\p{sc=Hangul}]/u;
  const bind = (field, list) => {
    const render = (q) => {
      q = normalize(q.trim());
      list.textContent = "";
      if (q.length > 1 || cjk.test(q)) { load().then((d) => show(d, q, field, list)); }
    };
    field.addEventListener("input", () => { activeFacet = ""; render(field.value); });
    return render;
  };
  box.hidden = false;
  const render = bind(input, out);
  box.mtRender = render;
  box.mtQuery = (q) => {
    const nq = normalize((q || "").trim());
    return nq.length > 1 || cjk.test(nq) ? load().then((d) => query(d, nq).hits) : Promise.resolve([]);
  };
  load();
  const form = root.querySelector(".mt-search-form"), formInput = form && form.querySelector('input[type="search"]');
  const emptyAgent = { content: [{ type: "text", text: "[]" }] };
  const runQ = (q) => {
    const nq = normalize((q || "").trim());
    return nq ? load().then((d) => ({ content: [{ type: "text", text: JSON.stringify(query(d, nq).hits) }] })) : Promise.resolve(emptyAgent);
  };
  const hasWebmcp = box.hasAttribute("data-webmcp");
  if (hasWebmcp) { box.mtSearchAgent = runQ; }
  let pageRender;
  if (form && formInput) {
    const pageList = el("ul", "mt-search-page-results");
    form.after(pageList);
    pageRender = bind(formInput, pageList);
    form.addEventListener("submit", (e) => {
      if (e.agentInvoked) {
        if (hasWebmcp && !doc.mtWebmcpRegistered && typeof e.respondWith === "function") {
          e.preventDefault();
          e.respondWith(runQ(formInput.value || ""));
        }
        return;
      }
      e.preventDefault();
      pageRender(formInput.value);
    });
  }
  if (hasWebmcp && doc.modelContext?.registerTool) {
    import("./webmcp.js").then((m) => m.register({ doc, form, formInput, runQ })).catch(() => {});
  }
  const qParam = win?.location?.search ? new URLSearchParams(win.location.search).get("q") || "" : "";
  if (qParam.trim()) {
    const target = formInput || input;
    target.value ||= qParam;
    (pageRender || render)(target.value);
  }
  if (input.value && !qParam.trim()) { render(input.value); }
  if (formInput?.value && !qParam.trim()) { pageRender(formInput.value); }
}

init(document);
