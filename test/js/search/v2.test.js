// Tests for opt-in Search v2 modules (fuzzy, synonyms, weighted ranking, facets; adr:modootoday/20261223091505).
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { load, run } = require("../support/module.js");

const INDEX = [
  { title: "Install", url: "/guides/install/", lang: "en", section: "guides", text: "Install the theme gem and configure settings." },
  { title: "Install FAQ", url: "/guides/install-faq/", lang: "en", section: "guides", text: "Common setup questions and install notes." },
  { title: "Configuration", url: "/reference/config/", lang: "en", section: "reference", text: "Theme configuration reference." },
  { title: "API Install", url: "/api/install/", lang: "en", section: "api", text: "Programmatic setup guide." },
  { title: "표 쓰기", url: "/ko/tables/", lang: "ko", section: "guides", text: "표를 씁니다." },
];

async function page(attrs = "", index = INDEX, lang = "en") {
  const html = `<!doctype html><html lang="${lang}"><body><search class="mt-search" data-index="/search.json" data-lang="en"${attrs} hidden>` +
    `<input type="search"><ul class="mt-search-results"></ul></search></body></html>`;
  const w = new JSDOM(html, { runScripts: "outside-only", url: "https://x.test/" }).window;
  w.fetch = async () => ({ json: async () => JSON.parse(JSON.stringify(index)) });
  await run("chrome/search.js", w);
  const box = w.document.querySelector(".mt-search");
  const input = box.querySelector("input");
  const search = async (q) => {
    input.value = q;
    input.dispatchEvent(new w.Event("input"));
    await new Promise((r) => setTimeout(r, 10));
    return [...box.querySelectorAll(".mt-search-title")].map((e) => e.textContent);
  };
  return { w, box, search };
}

test("fuzzy.js: bounded Damerau-Levenshtein handles typos and skips short/CJK tokens", async () => {
  const { editDistance, fuzzyIncludes, expandTerms } = await load("chrome/search/fuzzy.js");
  assert.strictEqual(editDistance("install", "intsal", 2), 2);
  assert.strictEqual(editDistance("guide", "guied", 1), 1);
  assert.strictEqual(editDistance("cat", "elephant", 1), 2);
  assert.strictEqual(fuzzyIncludes("install the theme", "instlal"), true);
  assert.strictEqual(fuzzyIncludes("theme guide", "xz"), false);
  assert.strictEqual(fuzzyIncludes("표 쓰기", "글"), false);
  assert.deepStrictEqual(expandTerms(["cfg", "ok", "constructor"], { cfg: ["config", "settings"] }), [["cfg", "config", "settings"], ["ok"], ["constructor"]]);
});

test("rank.js: exact title beats prefix beats body match deterministically", async () => {
  const { rankHits } = await load("chrome/search/rank.js");
  const norm = (s) => s.toLowerCase();
  const hits = [
    { title: "Overview", text: "install install install" },
    { title: "Install FAQ", text: "guide" },
    { title: "Install", text: "gem" },
  ];
  assert.deepStrictEqual(rankHits(hits, ["install"], norm).map((h) => h.title), ["Install", "Install FAQ", "Overview"]);
});

test("facets.js: collects, filters, and renders accessible buttons with textContent only", async () => {
  const { collectFacets, filterByFacet, renderFacets } = await load("chrome/search/facets.js");
  const facets = collectFacets(INDEX.slice(0, 4));
  assert.deepStrictEqual(facets, [
    { value: "guides", count: 2 },
    { value: "api", count: 1 },
    { value: "reference", count: 1 },
  ]);
  assert.deepStrictEqual(filterByFacet(INDEX.slice(0, 4), "api").map((h) => h.title), ["API Install"]);
  const dom = new JSDOM("<div></div>");
  const bar = dom.window.document.querySelector("div");
  let picked = null;
  renderFacets(dom.window.document, bar, facets, "guides", (v) => { picked = v; });
  const btns = [...bar.querySelectorAll("button.mt-search-facet")];
  assert.strictEqual(btns.length, 3);
  assert.strictEqual(btns[0].getAttribute("aria-pressed"), "true");
  assert.strictEqual(btns[0].textContent, "guides (2)");
  assert.strictEqual(btns[1].getAttribute("aria-pressed"), "false");
  btns[1].click();
  assert.strictEqual(picked, "api");
  btns[0].click();
  assert.strictEqual(picked, "");
});

test("search.js integration: fuzzy, synonyms, ranking, and facets work together", async () => {
  const syn = JSON.stringify({ cfg: ["configuration"] }).replace(/"/g, "&quot;");
  const { box, search } = await page(` data-match="terms" data-fuzzy data-synonyms="${syn}" data-facets`);
  assert.deepStrictEqual(await search("instlal"), ["Install", "Install FAQ", "API Install"]);
  const facetBtns = [...box.querySelectorAll(".mt-search-facet")];
  assert.deepStrictEqual(facetBtns.map((b) => b.textContent), ["guides (2)", "api (1)"]);
  facetBtns[1].click();
  assert.deepStrictEqual([...box.querySelectorAll(".mt-search-title")].map((e) => e.textContent), ["API Install"]);
  assert.deepStrictEqual(await search("cfg"), ["Configuration"]);
});
