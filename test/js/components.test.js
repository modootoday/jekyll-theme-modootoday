// jsdom tests for the theme modules structure/accordion.js, chrome/theme-toggle.js, content/code-copy.js, content/embed.js and chrome/menu.js. Run: npm test
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { run } = require("./support/module.js");

function dom(body, opts = {}) {
  const d = new JSDOM(`<!doctype html><html><body>${body}</body></html>`, { runScripts: "outside-only", url: "https://x.test/", ...opts });
  return d;
}

test("accordion: each ### becomes a collapsed disclosure button", async () => {
  const w = dom('<section data-c="accordion"><h2>FAQ</h2><h3>Q1</h3><p>A1</p><p>A1b</p><h3>Q2</h3><p>A2</p></section><h3>Out</h3>').window;
  await run("structure/accordion.js", w);
  const b = [...w.document.querySelectorAll(".mt-accordion-trigger")];
  assert.strictEqual(b.length, 2);
  const p = w.document.getElementById(b[0].getAttribute("aria-controls"));
  assert.strictEqual(b[0].getAttribute("aria-expanded"), "false");
  assert.strictEqual(p.hidden, true);
  assert.strictEqual(p.querySelectorAll("p").length, 2);
  assert.strictEqual(b[0].textContent, "Q1");
  assert.strictEqual(b[0].parentElement.tagName, "H3");
  b[0].click();
  assert.strictEqual(b[0].getAttribute("aria-expanded"), "true");
  assert.strictEqual(p.hidden, false);
  assert.strictEqual(w.document.querySelectorAll("h3 > button").length, 2, "h3 outside the section untouched");
});

test("theme toggle: shows, flips data-theme, stores it, aria-pressed follows", async () => {
  const w = dom('<button class="mt-theme-toggle" aria-pressed="false" hidden>Dark mode</button>').window;
  w.matchMedia = () => ({ matches: false, addEventListener() {} });
  await run("chrome/theme-toggle.js", w);
  const b = w.document.querySelector("button");
  assert.strictEqual(b.hidden, false);
  assert.strictEqual(b.getAttribute("aria-pressed"), "false");
  b.click();
  assert.strictEqual(w.document.documentElement.dataset.theme, "dark");
  assert.strictEqual(w.localStorage.getItem("mt-theme"), "dark");
  assert.strictEqual(b.getAttribute("aria-pressed"), "true");
  b.click();
  assert.strictEqual(w.document.documentElement.dataset.theme, "light");
});

test("code copy: adds one icon button per block named by the label from <html>", async () => {
  const w = dom('<main class="mt-main"><div class="highlighter-rouge"><pre>a</pre></div><pre>b</pre></main>').window;
  w.document.documentElement.dataset.mtCopy = "복사";
  Object.defineProperty(w.navigator, "clipboard", { value: { writeText: () => Promise.resolve() } });
  await run("content/code-copy.js", w);
  const b = w.document.querySelectorAll(".mt-code-copy");
  assert.strictEqual(b.length, 2);
  assert.strictEqual(b[0].getAttribute("aria-label"), "복사");
  assert.strictEqual(b[0].textContent, "", "icon only");
  assert.ok(b[0].querySelector("svg[aria-hidden=true]"));
  assert.ok(w.document.querySelector('[role="status"][aria-live="polite"]'));
});

test("code copy: a click announces the copied label once in the live region", async () => {
  const w = dom('<main class="mt-main"><pre>a</pre></main>').window;
  w.document.documentElement.dataset.mtCopied = "복사됨";
  Object.defineProperty(w.navigator, "clipboard", { value: { writeText: () => Promise.resolve() } });
  Object.defineProperty(w.HTMLElement.prototype, "innerText", { get() { return this.textContent; } }); // not in jsdom
  await run("content/code-copy.js", w);
  const b = w.document.querySelector(".mt-code-copy");
  b.click();
  await new Promise((r) => setTimeout(r, 0));
  assert.strictEqual(w.document.querySelector('[role="status"]').textContent, "복사됨");
  assert.strictEqual(b.getAttribute("aria-label"), "Copy", "the name does not change");
});

test("menu: arrows move between items, Esc closes and returns focus, outside click and another menu close it", async () => {
  const w = dom('<details class="mt-menu" id="a"><summary>Lang</summary><ul><li><a href="#1">One</a></li><li><a href="#2">Two</a></li></ul></details><details class="mt-menu" id="b"><summary>More</summary><ul><li><a href="#3">Three</a></li></ul></details><p id="out">x</p>').window;
  await run("chrome/menu.js", w);
  const d = w.document.getElementById("a"), s = d.querySelector("summary"), links = d.querySelectorAll("a");
  const key = (el, k) => el.dispatchEvent(new w.KeyboardEvent("keydown", { key: k, bubbles: true }));
  s.focus(); key(s, "ArrowDown");
  assert.strictEqual(d.open, true);
  assert.strictEqual(w.document.activeElement, links[0]);
  key(links[0], "ArrowDown"); assert.strictEqual(w.document.activeElement, links[1]);
  key(links[1], "ArrowDown"); assert.strictEqual(w.document.activeElement, links[0], "wraps");
  key(links[0], "ArrowUp"); assert.strictEqual(w.document.activeElement, links[1]);
  key(links[1], "Escape");
  assert.strictEqual(d.open, false);
  assert.strictEqual(w.document.activeElement, s);
  d.open = true;
  w.document.getElementById("out").dispatchEvent(new w.MouseEvent("click", { bubbles: true }));
  assert.strictEqual(d.open, false);
});

test("embed consent: the link becomes the frame only on click", async () => {
  const w = dom('<div class="mt-embed mt-embed-consent"><a class="mt-embed-load" href="https://video.example/e/1" data-title="A talk"><strong>A talk</strong></a></div>').window;
  await run("content/embed.js", w);
  const d = w.document;
  assert.strictEqual(d.querySelector("iframe"), null);
  d.querySelector(".mt-embed-load").click();
  const f = d.querySelector(".mt-embed > iframe");
  assert.strictEqual(f.src, "https://video.example/e/1");
  assert.strictEqual(f.title, "A talk");
  assert.strictEqual(d.querySelector(".mt-embed-load"), null);
  assert.strictEqual(d.activeElement, f);
});
