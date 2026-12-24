// Opt-in lazy Pagefind UI adapter (adr:modootoday/20261224084504). Zero bytes/network when engine is builtin.
// Strict CSP and Trusted Types clean: strips HTML tags to plain text (rendered via textContent/marked()).
const TAGS = /<[^>]*>/g;
const ENT = { amp: "&", lt: "<", gt: ">", quot: '"', apos: "'", nbsp: " " };
const plain = (t) => String(t || "").replace(TAGS, "").replace(/&(#x[0-9a-f]+|#\d+|[a-z]+);/gi, (m, k) => {
  if (k[0] === "#") {
    const code = parseInt(k.slice(k[1] === "x" || k[1] === "X" ? 2 : 1), k[1] === "x" || k[1] === "X" ? 16 : 10);
    return code > 0 && code <= 0x10ffff ? String.fromCodePoint(code) : m;
  }
  return ENT[k.toLowerCase()] || m;
});

export function resolvePagefindPath(index = "/search.json", explicit = "") {
  const raw = String(explicit || "").trim();
  if (raw) {
    let dec = raw;
    try { for (let i = 0; i < 3 && dec.includes("%"); i++) { const n = decodeURIComponent(dec); if (n === dec) { break; } dec = n; } }
    catch { return null; }
    if (!raw.startsWith("/") || raw.startsWith("//") || !dec.startsWith("/") || dec.startsWith("//") || dec.includes("..") || /[\\\x00-\x1f\x7f]/.test(dec)) {
      return null;
    }
    return raw;
  }
  const base = String(index || "/search.json").replace(/(?:\/[A-Za-z]{2,3}(?:-[A-Za-z0-9]{2,4})?)?\/search\.json(?:\?.*)?$/, "");
  return `${base}/pagefind/pagefind.js`;
}

export function createPagefind({ index = "/search.json", path = "", max = 8, importer = (u) => import(u) } = {}) {
  const url = resolvePagefindPath(index, path);
  let instance = null;
  const ready = async () => {
    if (!url) { return null; }
    if (instance) { return instance; }
    try {
      const mod = await importer(url);
      if (!mod || typeof mod.search !== "function") { return null; }
      if (typeof mod.init === "function") { await mod.init(); }
      instance = mod;
      return instance;
    } catch {
      return null;
    }
  };
  return {
    url,
    async search(query, limit = max) {
      const q = String(query || "").trim();
      if (!q) { return []; }
      const pf = await ready();
      if (!pf) { return []; }
      try {
        const res = await pf.search(q);
        const list = Array.isArray(res?.results) ? res.results.slice(0, limit) : [];
        const rows = await Promise.all(list.map((r) => (typeof r?.data === "function" ? r.data() : r)));
        return rows.filter(Boolean).map((d) => ({
          title: plain(d.meta?.title || d.title || d.url || ""),
          parent: "",
          url: String(d.url || ""),
          lang: String(d.meta?.lang || ""),
          snippet: plain(d.excerpt || "").trim(),
        }));
      } catch {
        return [];
      }
    },
  };
}
