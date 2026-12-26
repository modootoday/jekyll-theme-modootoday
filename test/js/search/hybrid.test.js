// Tests for opt-in offline hybrid search (BM25F + optional Int8 vector shard; adr:modootoday/20261226032503).
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { load, run } = require("../support/module.js");

const DOCS = [
  { title: "Routing Guide", url: "/guides/routing/", lang: "en", section: "guides", headings: ["Static paths"], tags: ["nav"], text: "Define routes for pages." },
  { title: "Performance Notes", url: "/guides/perf/", lang: "en", section: "guides", headings: ["Caching"], tags: ["speed"], text: "Keep bundles small and routing fast." },
  { title: "Overview", url: "/overview/", lang: "en", section: "guides", text: "General introduction routing routing routing." },
  { title: "Search Setup", url: "/search-setup/", lang: "en", section: "guides", text: "Client side lookup index." },
];

test("hybrid.js: BM25F constants, tokenization, cosine, and shard URL mapping", async () => {
  const h = await load("chrome/search/hybrid.js");
  assert.strictEqual(h.BM25F_K1, 1.2);
  assert.strictEqual(h.BM25F_B, 0.75);
  assert.deepStrictEqual(h.tokenize("Guide: 표 쓰기 v2"), ["guide", "표", "쓰", "기", "쓰기", "v2"]);
  assert.strictEqual(h.cosine(new Int8Array([100, 0]), new Int8Array([50, 0])), 1);
  assert.strictEqual(h.cosine([1, 0], [0, 1]), 0);
  assert.strictEqual(h.cosine([0, 0], [1, 1]), 0);
  assert.strictEqual(h.cosine([], []), 0);
  assert.strictEqual(h.vectorShardUrl("/search.json"), "/search-vec.json");
  assert.strictEqual(h.vectorShardUrl("/ko/search.json"), "/ko/search-vec.json");
  assert.strictEqual(h.vectorShardUrl("/search-ko.json"), "/search-ko-vec.json");
  assert.strictEqual(h.vectorShardUrl("/ko/search.json?v=123"), "/ko/search-vec.json?v=123");
});

test("hybrid.js: BM25F ranks title field above body repetitions and bigram fallback works", async () => {
  const h = await load("chrome/search/hybrid.js");
  const scores = h.bm25fScores(DOCS, h.tokenize("routing"));
  assert.ok(scores[0] > scores[2], "title match should outrank repeated body match");
  assert.strictEqual(scores[3], 0);
  const ranked = h.hybridRank(DOCS, "routng", { vec: null });
  assert.strictEqual(ranked[0].url, "/guides/routing/", "bigram overlap should rescue typo when vector shard absent");
});

test("hybrid.js: parseVectorShard accepts valid shapes and cosine boosts conceptual matches", async () => {
  const h = await load("chrome/search/hybrid.js");
  assert.strictEqual(h.parseVectorShard(null), null);
  assert.strictEqual(h.parseVectorShard({ dim: 2, vectors: { "/bad/": [1, NaN] } }), null);
  const shard = h.parseVectorShard({
    dim: 2,
    vocab: { latency: [120, 0], lookup: [0, 120] },
    vectors: {
      "/guides/perf/": [127, 0],
      "/search-setup/": [0, 127],
    },
  });
  assert.strictEqual(shard.vectors.size, 2);
  const ranked = h.hybridRank(DOCS, "latency", { vec: shard });
  assert.strictEqual(ranked[0].url, "/guides/perf/");
  assert.strictEqual(h.parseVectorShard([{ url: "/a/", vec: [1, 2] }]).vectors.size, 1);
  assert.strictEqual(h.parseVectorShard({ dim: 2, docs: [{ url: "/a/", vec: [3, 4] }] }).vectors.size, 1);
  assert.strictEqual(h.parseVectorShard({ dim: 2, vectors: { "/q/": { scale: 0.5, data: [10, 20] } } }).vectors.get("/q/")[1], 10);
});

test("search.js integration: lazy-loads hybrid.js only with data-search-hybrid='1' and handles 404 vec shard", async () => {
  const makePage = async (attrs, vecOk) => {
    const requested = [];
    const html = `<!doctype html><html lang="en"><body><search class="mt-search" data-index="/search.json" data-lang="en"${attrs} hidden>` +
      `<input type="search"><ul class="mt-search-results"></ul></search></body></html>`;
    const w = new JSDOM(html, { url: "https://x.test/" }).window;
    w.fetch = async (u) => {
      requested.push(u);
      if (u === "/search-vec.json") {
        if (!vecOk) { return { ok: false, status: 404, json: async () => ({}) }; }
        return {
          ok: true,
          json: async () => ({
            dim: 2,
            vocab: { fast: [120, 0] },
            vectors: { "/guides/perf/": [127, 0], "/guides/routing/": [0, 127] },
          }),
        };
      }
      return { ok: true, json: async () => JSON.parse(JSON.stringify(DOCS)) };
    };
    await run("chrome/search.js", w);
    await new Promise((r) => setTimeout(r, 20));
    return { w, requested, box: w.document.querySelector(".mt-search") };
  };

  const off = await makePage("", true);
  assert.deepStrictEqual(off.requested, ["/search.json"], "vec shard must not load when hybrid disabled");

  const withVec = await makePage(' data-search-hybrid="1" data-hybrid-vec="1"', true);
  assert.deepStrictEqual(withVec.requested, ["/search.json", "/search-vec.json"]);
  const vecHits = await withVec.box.mtQuery("fast");
  assert.strictEqual(vecHits[0].url, "/guides/perf/");

  const fallback = await makePage(' data-search-hybrid="1" data-hybrid-vec="1"', false);
  assert.deepStrictEqual(fallback.requested, ["/search.json", "/search-vec.json"]);
  const fbHits = await fallback.box.mtQuery("routing");
  assert.strictEqual(fbHits[0].url, "/guides/routing/");

  const noVec = await makePage(' data-search-hybrid="1"', true);
  assert.deepStrictEqual(noVec.requested, ["/search.json"], "vec shard must not load without data-hybrid-vec");
});
