// Index fetch, root fallback, and lazy Search v2 module loader for chrome/search.js.
import { normalize, squash } from "../../text/normalize.js";

export function createLoader({ win, index, compact, useFuzzy, useFacets }) {
  const prep = (d) => {
    d.forEach((p) => {
      p.k = normalize((p.parent ? p.parent + " " : "") + p.title + " " + p.text);
      p.f = compact && squash(p.k);
    });
    return d;
  };
  let data = null;
  let mods = null;
  const fetchJson = (u) => win.fetch(u).then((r) => (r.ok === false ? Promise.reject(r.status) : r.json()));
  const rootIdx = index.replace(/\/[^/]+\/(search\.json(?:[?#].*)?)$/, "/$1");
  const loadMods = () => (mods || (!useFuzzy && !useFacets) ? Promise.resolve(mods) : Promise.all([
    useFuzzy ? import("./fuzzy.js") : null,
    useFuzzy ? import("./rank.js") : null,
    useFacets ? import("./facets.js") : null,
  ]).then(([fuzzy, rank, facets]) => (mods = { fuzzy, rank, facets })).catch(() => (mods = {})));
  const load = () => data || (data = Promise.all([
    fetchJson(index).catch(() => (rootIdx !== index ? fetchJson(rootIdx) : Promise.reject())).then(prep),
    loadMods(),
  ]).then(([d]) => d).catch(() => { data = null; return []; }));
  return { load, getMods: () => mods };
}
