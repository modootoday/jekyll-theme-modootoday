// jsdom tests for opt-in command palette (assets/js/modootoday/chrome/palette.js, modootoday.search.palette: true).
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { run } = require("../support/module.js");

const SHARD = [
  { title: "Install", url: "/install/", lang: "en", text: "Install the theme gem." },
  { title: "Options", parent: "Install", url: "/install/#options", lang: "en", text: "Configuration options." },
];

async function setup(attrs = " data-palette", index = "/ko/search.json") {
  const html = `<!doctype html><html lang="ko"><body><button id="prev">prev</button>` +
    `<search class="mt-search" data-index="${index}"${attrs} hidden>` +
    `<input type="search" aria-label="Search"><ul class="mt-search-results"></ul></search></body></html>`;
  const w = new JSDOM(html, { url: "https://x.test/ko/" }).window;
  const seen = [];
  w.fetch = async (url) => {
    seen.push(url);
    if (url === "/ko/search.json") return { ok: false, status: 404, json: async () => [] };
    return { ok: true, status: 200, json: async () => JSON.parse(JSON.stringify(SHARD)) };
  };
  await run("chrome/search-keys.js", w);
  const settle = () => new Promise((r) => setTimeout(r, 30));
  return { w, seen, settle };
}

test("default off: Cmd/Ctrl+K focuses header search input without creating dialog", async () => {
  const { w, settle } = await setup("", "/search.json");
  const input = w.document.querySelector(".mt-search input");
  w.document.body.dispatchEvent(new w.KeyboardEvent("keydown", { key: "k", ctrlKey: true, bubbles: true, cancelable: true }));
  await settle();
  assert.strictEqual(w.document.activeElement, input);
  assert.strictEqual(w.document.querySelector("dialog.mt-palette"), null);
});

test("opt-in palette opens dialog on Ctrl+K, supports ARIA combobox/listbox, shard fallback, arrows, and Esc", async () => {
  const { w, seen, settle } = await setup();
  const prev = w.document.getElementById("prev");
  prev.focus();
  w.document.body.dispatchEvent(new w.KeyboardEvent("keydown", { key: "k", metaKey: true, bubbles: true, cancelable: true }));
  await settle();
  const dlg = w.document.querySelector("dialog.mt-palette");
  assert.ok(dlg, "dialog created lazily");
  assert.ok(dlg.hasAttribute("open"));
  const input = dlg.querySelector('input[role="combobox"]');
  const list = dlg.querySelector('ul[role="listbox"]');
  assert.strictEqual(w.document.activeElement, input);
  assert.strictEqual(input.getAttribute("aria-controls"), list.id);

  input.value = "install";
  input.dispatchEvent(new w.Event("input"));
  await settle();
  assert.deepStrictEqual(seen, ["/ko/search.json", "/search.json"]);
  const opts = [...list.querySelectorAll('[role="option"]')];
  assert.strictEqual(opts.length, 2);
  assert.strictEqual(opts[0].querySelector(".mt-palette-title").textContent, "Install");
  assert.strictEqual(opts[1].querySelector(".mt-palette-title").textContent, "Install · Options");
  assert.strictEqual(opts[1].querySelector("a").getAttribute("href"), "/install/#options");
  assert.strictEqual(input.getAttribute("aria-expanded"), "true");
  assert.strictEqual(input.getAttribute("aria-activedescendant"), opts[0].id);

  input.dispatchEvent(new w.KeyboardEvent("keydown", { key: "ArrowDown", bubbles: true, cancelable: true }));
  assert.strictEqual(input.getAttribute("aria-activedescendant"), opts[1].id);
  assert.strictEqual(opts[1].getAttribute("aria-selected"), "true");

  input.dispatchEvent(new w.KeyboardEvent("keydown", { key: "ArrowUp", bubbles: true, cancelable: true }));
  assert.strictEqual(input.getAttribute("aria-activedescendant"), opts[0].id);

  let clickedHref;
  opts[0].querySelector("a").addEventListener("click", (e) => {
    e.preventDefault();
    clickedHref = e.currentTarget.getAttribute("href");
  });
  input.dispatchEvent(new w.KeyboardEvent("keydown", { key: "Enter", bubbles: true, cancelable: true }));
  assert.strictEqual(clickedHref, "/install/");

  // Pressing Cmd+K again while open must not overwrite previous focus target.
  input.dispatchEvent(new w.KeyboardEvent("keydown", { key: "k", metaKey: true, bubbles: true, cancelable: true }));
  await settle();
  input.dispatchEvent(new w.KeyboardEvent("keydown", { key: "Escape", bubbles: true, cancelable: true }));
  assert.strictEqual(dlg.hasAttribute("open"), false);
  assert.strictEqual(w.document.activeElement, prev);
});

test("palette highlights snippets with DOM-only <mark> and shows quick actions for empty or '>' queries", async () => {
  const html = '<!doctype html><html lang="en"><body>' +
    '<button type="button" class="mt-theme-toggle" aria-label="Toggle theme"></button>' +
    '<button type="button" data-mt-print-act>Print PDF</button>' +
    '<nav class="mt-lang-menu"><a href="/ko/" hreflang="ko">Korean</a></nav>' +
    '<search class="mt-search" data-index="/search.json" data-palette hidden>' +
    '<input type="search" aria-label="Search"><ul class="mt-search-results"></ul></search></body></html>';
  const w = new JSDOM(html, { url: "https://x.test/" }).window;
  let toggled = 0;
  w.document.querySelector(".mt-theme-toggle").addEventListener("click", () => { toggled++; });
  w.fetch = async () => ({
    ok: true,
    status: 200,
    json: async () => [{ title: "Guide", url: "/guide/", lang: "en", text: "Safe <script>alpha</script> alpha guide." }],
  });
  await run("chrome/search-keys.js", w);
  const settle = () => new Promise((r) => setTimeout(r, 30));

  w.document.body.dispatchEvent(new w.KeyboardEvent("keydown", { key: "k", ctrlKey: true, bubbles: true, cancelable: true }));
  await settle();
  const dlg = w.document.querySelector("dialog.mt-palette");
  const input = dlg.querySelector('input[role="combobox"]');
  const list = dlg.querySelector('ul[role="listbox"]');

  // Empty query lists quick actions from live DOM.
  let actionLabels = [...list.querySelectorAll(".mt-palette-title")].map((el) => el.textContent);
  assert.ok(actionLabels.includes("Toggle theme"));
  assert.ok(actionLabels.includes("Print PDF"));
  assert.ok(actionLabels.some((l) => l.includes("Korean")));

  // '>' filters actions and Enter triggers click.
  input.value = ">toggle";
  input.dispatchEvent(new w.Event("input"));
  await settle();
  assert.strictEqual(list.querySelectorAll('[role="option"]').length, 1);
  input.dispatchEvent(new w.KeyboardEvent("keydown", { key: "Enter", bubbles: true, cancelable: true }));
  assert.strictEqual(toggled, 1);
  assert.strictEqual(dlg.hasAttribute("open"), false);

  // Regular query highlights matches with <mark> without parsing HTML tags.
  w.document.body.dispatchEvent(new w.KeyboardEvent("keydown", { key: "k", ctrlKey: true, bubbles: true, cancelable: true }));
  await settle();
  input.value = "alpha";
  input.dispatchEvent(new w.Event("input"));
  await settle();
  const snip = list.querySelector(".mt-palette-snippet");
  assert.ok(snip);
  assert.strictEqual(snip.querySelector("script"), null);
  assert.ok(snip.querySelectorAll("mark").length >= 1);
  assert.strictEqual(snip.querySelector("mark").textContent.toLowerCase(), "alpha");
});
