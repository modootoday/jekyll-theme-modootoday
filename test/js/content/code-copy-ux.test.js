// jsdom tests for shell prompt stripping and word-wrap toggle in content/code-copy.js (adr:modootoday/20261225163503).
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { load, run } = require("../support/module.js");

test("stripShellPrompts strips leading '$ ' only on shell blocks with prompt lines", async () => {
  const { stripShellPrompts, isShellBlock } = await load("content/code-copy.js");
  assert.strictEqual(stripShellPrompts("$ echo hi\nhi\n$ ls\n", true), "echo hi\nhi\nls");
  assert.strictEqual(stripShellPrompts("echo hi\nls\n", true), "echo hi\nls");
  assert.strictEqual(stripShellPrompts("$x = 1\n$ echo hi\n", false), "$x = 1\n$ echo hi");

  const doc = new JSDOM('<div class="language-bash highlighter-rouge"><pre><code>$ ls</code></pre></div><div class="language-ruby"><pre><code>$x</code></pre></div>').window.document;
  const pres = [...doc.querySelectorAll("pre")];
  assert.strictEqual(isShellBlock(pres[0], pres[0].closest("div")), true);
  assert.strictEqual(isShellBlock(pres[1], pres[1].closest("div")), false);
});

test("code-copy strips shell prompts on copy and toggles .mt-code-wrapped via .mt-code-wrap", async () => {
  const html = '<!doctype html><html><body><main class="mt-main">' +
    '<div class="language-sh highlighter-rouge"><pre><code>$ echo hello\nhello\n</code></pre></div>' +
    '<div class="language-js highlighter-rouge"><pre><code>$ const a = 1;\n</code></pre></div>' +
    '</main></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  const copied = [];
  Object.defineProperty(w.navigator, "clipboard", { value: { writeText: (t) => { copied.push(t); return Promise.resolve(); } } });
  Object.defineProperty(w.HTMLElement.prototype, "innerText", { get() { return this.textContent; } });
  await run("content/code-copy.js", w);

  const boxes = [...w.document.querySelectorAll(".mt-code")];
  assert.strictEqual(boxes.length, 2);
  boxes[0].querySelector(".mt-code-copy").click();
  boxes[1].querySelector(".mt-code-copy").click();
  await new Promise((r) => setTimeout(r, 10));
  assert.deepStrictEqual(copied, ["echo hello\nhello", "$ const a = 1;"]);

  const wrapBtn = boxes[0].querySelector(".mt-code-wrap");
  assert.ok(wrapBtn);
  assert.strictEqual(wrapBtn.getAttribute("aria-pressed"), "false");
  assert.strictEqual(boxes[0].classList.contains("mt-code-wrapped"), false);
  wrapBtn.click();
  assert.strictEqual(wrapBtn.getAttribute("aria-pressed"), "true");
  assert.strictEqual(boxes[0].classList.contains("mt-code-wrapped"), true);
  wrapBtn.click();
  assert.strictEqual(wrapBtn.getAttribute("aria-pressed"), "false");
  assert.strictEqual(boxes[0].classList.contains("mt-code-wrapped"), false);
});
