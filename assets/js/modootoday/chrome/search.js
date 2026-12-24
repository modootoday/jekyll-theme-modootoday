// Header search over /search.json (or /<lang>/search.json). chrome/search-keys.js imports it on first use.
import { normalize } from "../text/normalize.js";
import { createLoader } from "./search/loader.js";
import { marked, runQuery } from "./search/query.js";

export function init(root) {
  const doc = root.ownerDocument || root, win = doc.defaultView;
  const box = root.querySelector(".mt-search");
  if (!box || box.mtRender) { return; }
  const input = box.querySelector("input"), out = box.querySelector("ul"), cfg = box.dataset;
  const byTerms = cfg.match == "terms", compact = cfg.compact != null, max = +cfg.results || 8;
  const useFuzzy = cfg.fuzzy != null || !!cfg.synonyms, useFacets = cfg.facets != null;
  const usePagefind = cfg.engine === "pagefind";
  let syns = null, activeFacet = "", pfPromise = null;
  if (cfg.synonyms) { try { syns = JSON.parse(cfg.synonyms); } catch { syns = null; } }
  const el = (t, c) => Object.assign(doc.createElement(t), { className: c || "" });
  const loader = createLoader({ win, index: cfg.index, compact, useFuzzy, useFacets });
  const loadPf = () => pfPromise || (pfPromise = import("./search/pagefind.js").then((m) => m.createPagefind({ index: cfg.index, path: cfg.pagefindPath, max })).catch(() => null));
  const query = (d, q) => runQuery(d, q, {
    byTerms, compact, max, useFuzzy, useFacets, syns, mods: loader.getMods(),
    activeFacet, docLang: doc.documentElement.lang, cfgLang: cfg.lang,
  });
  const show = (d, q, field, list, preHits = null) => {
    if (normalize(field.value.trim()) != q) { return; }
    const { words, allHits, hits } = preHits ? { words: q.split(/\s+/), allHits: preHits, hits: preHits } : query(d, q);
    const mods = loader.getMods();
    if (useFacets && mods?.facets) {
      let bar = list.previousElementSibling?.classList?.contains("mt-search-facets") ? list.previousElementSibling : null;
      if (!bar) { bar = el("div", "mt-search-facets"); list.before(bar); }
      mods.facets.renderFacets(doc, bar, mods.facets.collectFacets(allHits), activeFacet, (v) => { activeFacet = v; show(d, q, field, list); });
    }
    list.textContent = "";
    hits.forEach((p) => {
      const u = String(p.url || "").replace(/^[\s\x00-\x1f]+/, "");
      if (/^(?:javascript|data|vbscript):/i.test(u)) { return; }
      const li = el("li"), a = el("a");
      a.href = u;
      a.append(marked(el, el("span", "mt-search-title"), p.parent ? p.parent + " · " + p.title : p.title, words));
      if (p.snippet) { a.append(marked(el, el("span", "mt-search-snippet"), p.snippet, words)); }
      li.append(a); list.append(li);
    });
  };
  // One Han, kana or Hangul character is already a word (표, 表).
  const cjk = /[\p{sc=Han}\p{sc=Hiragana}\p{sc=Katakana}\p{sc=Hangul}]/u;
  const bind = (field, list) => {
    const render = (q) => {
      q = normalize(q.trim());
      list.textContent = "";
      if (q.length > 1 || cjk.test(q)) {
        if (usePagefind) { loadPf().then((pf) => (pf ? pf.search(q, max) : [])).then((h) => show([], q, field, list, h)); }
        else { loader.load().then((d) => show(d, q, field, list)); }
      }
    };
    field.addEventListener("input", () => { activeFacet = ""; render(field.value); });
    return render;
  };
  box.hidden = false;
  const render = bind(input, out);
  box.mtRender = render;
  box.mtQuery = (q) => {
    const nq = normalize((q || "").trim());
    if (!(nq.length > 1 || cjk.test(nq))) { return Promise.resolve([]); }
    return usePagefind ? loadPf().then((pf) => (pf ? pf.search(nq, max) : [])) : loader.load().then((d) => query(d, nq).hits);
  };
  if (!usePagefind) { loader.load(); }
  const form = root.querySelector(".mt-search-form"), formInput = form && form.querySelector('input[type="search"]');
  const emptyAgent = { content: [{ type: "text", text: "[]" }] };
  const runQ = (q) => {
    const nq = normalize((q || "").trim());
    if (!nq) { return Promise.resolve(emptyAgent); }
    const hitsP = usePagefind ? loadPf().then((pf) => (pf ? pf.search(nq, max) : [])) : loader.load().then((d) => query(d, nq).hits);
    return hitsP.then((h) => ({ content: [{ type: "text", text: JSON.stringify(h) }] }));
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
