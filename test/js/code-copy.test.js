// Unit tests for clean diff copy, collapsed code copy, and shell prompt stripping in content/code-copy.js.
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { load, run } = require("./support/module.js");

test("extractCodeText omits .mt-cl-del lines without leaving blank lines", async () => {
  const { extractCodeText } = await load("content/code-copy.js");
  const html =
    '<pre class="highlight"><code>' +
    '<span class="mt-cl">const a = 1;</span>\n' +
    '<span class="mt-cl mt-cl-del">const old1 = 0;</span>\n' +
    '<span class="mt-cl mt-cl-del">const old2 = 0;</span>\n' +
    '<span class="mt-cl mt-cl-add">const b = 2;</span>\n' +
    '<span class="mt-cl mt-cl-del">const tail = 3;</span>' +
    "</code></pre>";
  const pre = new JSDOM(html).window.document.querySelector("pre");
  assert.strictEqual(extractCodeText(pre), "const a = 1;\nconst b = 2;\n");
});

test("extractCodeText omits summary label and preserves collapsed code lines", async () => {
  const { extractCodeText } = await load("content/code-copy.js");
  const html =
    '<pre class="highlight"><code>' +
    '<span class="mt-cl">before();</span>\n' +
    '<details class="mt-code-collapse">' +
    '<summary class="mt-code-collapse-btn">Expand code</summary>' +
    '<span class="mt-cl mt-cl-del">removed();</span>\n' +
    '<span class="mt-cl mt-cl-add">kept();</span>\n' +
    '<span class="mt-cl">inside();</span>' +
    "</details>\n" +
    '<span class="mt-cl">after();</span>' +
    "</code></pre>";
  const pre = new JSDOM(html).window.document.querySelector("pre");
  assert.strictEqual(extractCodeText(pre), "before();\nkept();\ninside();\nafter();");
});

test("code-copy wires extractCodeText with shell prompt stripping and zero innerHTML", async () => {
  const html =
    '<!doctype html><html><body><main class="mt-main">' +
    '<div class="language-bash highlighter-rouge"><pre class="highlight"><code>' +
    '<span class="mt-cl mt-cl-del">$ rm -rf /</span>\n' +
    '<details class="mt-code-collapse">' +
    '<summary class="mt-code-collapse-btn">Show command</summary>' +
    '<span class="mt-cl">$ echo ok</span>\n' +
    '<span class="mt-cl">ok</span>' +
    "</details>" +
    "</code></pre></div>" +
    '<div class="language-js highlighter-rouge"><pre class="highlight"><code>' +
    '<span class="mt-cl mt-cl-del">old();</span>\n' +
    '<span class="mt-cl mt-cl-add">const x = "$ keep";</span>' +
    "</code></pre></div>" +
    "</main></body></html>";
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  const copied = [];
  Object.defineProperty(w.navigator, "clipboard", {
    value: { writeText: (t) => { copied.push(t); return Promise.resolve(); } },
  });
  await run("content/code-copy.js", w);

  const btns = [...w.document.querySelectorAll(".mt-code-copy")];
  assert.strictEqual(btns.length, 2);
  btns[0].click();
  btns[1].click();
  await new Promise((r) => setTimeout(r, 10));
  assert.deepStrictEqual(copied, ["echo ok\nok", 'const x = "$ keep";']);
});
