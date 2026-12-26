// Static + behavioral Trusted Types safety tests for theme JS. Run: npm test
const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const { JSDOM } = require("jsdom");
const { run, load } = require("../support/module.js");

const JS_ROOT = path.join(__dirname, "../../../assets/js");
const SINKS = [
  ["innerHTML", /\.\s*innerHTML\s*=/],
  ["outerHTML", /\.\s*outerHTML\s*=/],
  ["insertAdjacentHTML", /\.\s*insertAdjacentHTML\s*\(/],
  ["document.write", /document\s*\.\s*write(?:ln)?\s*\(/],
  ["eval", /\beval\s*\(/],
  ["new Function", /\bnew\s+Function\b/],
  ["DOMParser text/html", /DOMParser\b[\s\S]{0,80}text\/html/],
];

function walk(dir) {
  return fs.readdirSync(dir, { withFileTypes: true }).flatMap((ent) => {
    const full = path.join(dir, ent.name);
    return ent.isDirectory() ? walk(full) : ent.name.endsWith(".js") ? [full] : [];
  });
}

test("assets/js/modootoday/** and modootoday-*.js contain zero unsafe HTML/script sinks", () => {
  const top = fs.readdirSync(JS_ROOT).filter((f) => /^modootoday-.*\.js$/.test(f)).map((f) => path.join(JS_ROOT, f));
  const files = [...walk(path.join(JS_ROOT, "modootoday")), ...top];
  assert.ok(files.length > 10);
  assert.ok(top.some((f) => f.endsWith("modootoday-mermaid.js")));
  const hits = [];
  for (const file of files) {
    const src = fs.readFileSync(file, "utf8");
    for (const [name, re] of SINKS) {
      if (re.test(src)) hits.push(`${path.relative(JS_ROOT, file)}: ${name}`);
    }
  }
  assert.deepStrictEqual(hits, []);
});

test("modootoday-mermaid.js uses no raw innerHTML", () => {
  const src = fs.readFileSync(path.join(JS_ROOT, "modootoday-mermaid.js"), "utf8");
  assert.doesNotMatch(src, /\.\s*innerHTML\s*=/);
  assert.match(src, /trustedTypes/);
  assert.match(src, /replaceChildren/);
});

test("search.js decodes HTML entities cleanly without textarea innerHTML", async () => {
  const html = '<!doctype html><html lang="en"><body><search class="mt-search" data-index="/search.json" hidden>' +
    '<input type="search"><ul class="mt-search-results"></ul></search></body></html>';
  const w = new JSDOM(html, { url: "https://x.test/" }).window;
  w.fetch = async () => ({
    ok: true,
    json: async () => [{ title: "Entities", url: "/e/", lang: "en", text: "alpha &amp;lt;b&amp;gt; &#x26; &#39;ok&#39; &#999999999;" }],
  });
  await run("chrome/search.js", w);
  const hits = await w.document.querySelector(".mt-search").mtQuery("alpha");
  assert.strictEqual(hits.length, 1);
  assert.ok(hits[0].snippet.includes("&lt;b&gt;"), "single-pass decode prevents double-decoding");
  assert.ok(hits[0].snippet.includes("& 'ok'"));
});

test("code-copy.js builds SVG icons with createElementNS", async () => {
  const w = new JSDOM('<!doctype html><html><body><main class="mt-main"><pre>hello</pre></main></body></html>', { url: "https://x.test/" }).window;
  Object.defineProperty(w.navigator, "clipboard", { value: { writeText: () => Promise.resolve() } });
  Object.defineProperty(w.HTMLElement.prototype, "innerText", { get() { return this.textContent; } });
  await run("content/code-copy.js", w);
  const btn = w.document.querySelector(".mt-code-copy");
  const svg = btn.querySelector("svg");
  assert.strictEqual(svg.namespaceURI, "http://www.w3.org/2000/svg");
  assert.strictEqual(svg.querySelectorAll("rect,path").length, 2);
  btn.click();
  await new Promise((r) => setTimeout(r, 0));
  assert.strictEqual(btn.querySelector("svg").querySelectorAll("path").length, 1);
});

test("offline.js extracts title and og:site_name without DOMParser", async () => {
  const w = new JSDOM('<!doctype html><html><head><link rel="manifest" href="/m.webmanifest" data-mt-scope="/"></head>' +
    '<body><section data-mt-offline hidden><ul></ul></section></body></html>', { url: "https://x.test/offline/" }).window;
  w.DOMParser = function () { throw new Error("DOMParser must not be called"); };
  const store = {
    "mt:/:pages:1": {
      "https://x.test/a/": "<title-x>Wrong</title-x><title>Guide &amp; Tips · Site</title><meta data-property=\"og:site_name\" content=\"Fake\"><meta content=\"Site\" property=\"og:site_name\">",
    },
  };
  w.caches = {
    keys: async () => Object.keys(store),
    open: async (n) => ({
      keys: async () => Object.keys(store[n]).map((url) => ({ url })),
      match: async (req) => new Response(store[n][req.url || req]),
    }),
  };
  await (await load("pwa/offline.js")).init(w.document);
  assert.strictEqual(w.document.querySelector("li a").textContent, "Guide & Tips");
});

test("modootoday-mermaid.js sanitizes SVG and invokes trustedTypes policy", async () => {
  const src = fs.readFileSync(path.join(JS_ROOT, "modootoday-mermaid.js"), "utf8");
  const w = new JSDOM('<!doctype html><html><body><main class="mt-main"><pre><code class="language-mermaid">graph TD;A-->B;</code></pre></main>' +
    '<script data-mt-theme="light"></script></body></html>', { url: "https://x.test/" }).window;
  Object.defineProperty(w.document, "currentScript", { value: w.document.querySelector("script") });
  w.matchMedia = () => ({ matches: false, addEventListener() {} });
  let policyName;
  w.trustedTypes = {
    createPolicy: (name, rules) => {
      policyName = name;
      return { createHTML: (s) => rules.createHTML(s) };
    },
  };
  w.mermaid = {
    initialize() {},
    render: async () => ({
      svg: '<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script><foreignObject><div>bad</div></foreignObject><a id="a1" href="java&#x09;script:alert(2)" onclick="alert(3)"><text>ok</text></a><a id="a2" href="data:image/svg+xml,&lt;svg/&gt;">x</a></svg>',
    }),
  };
  vm.runInNewContext(src, {
    window: w,
    document: w.document,
    matchMedia: w.matchMedia,
    DOMParser: w.DOMParser,
    MutationObserver: w.MutationObserver,
  });
  await new Promise((r) => setTimeout(r, 20));
  assert.strictEqual(policyName, "modootoday-mermaid");
  const fig = w.document.querySelector(".mt-mermaid");
  assert.ok(fig);
  assert.strictEqual(fig.querySelector("script"), null);
  assert.strictEqual(fig.querySelector("foreignObject"), null);
  const link = fig.querySelector("#a1");
  assert.strictEqual(link.getAttribute("onclick"), null);
  assert.strictEqual(link.getAttribute("href"), null);
  assert.strictEqual(fig.querySelector("#a2").getAttribute("href"), null);
  assert.strictEqual(fig.textContent.trim(), "okx");
});
