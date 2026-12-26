// jsdom tests for assets/js/modootoday/content/code-preview.js (adr:modootoday/20261224084505).
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { run } = require("../support/module.js");

test("code-preview creates no iframe on load, uses strict sandbox without allow-same-origin, and unloads cleanly", async () => {
  const html = '<!doctype html><html><body><div class="mt-code-preview" data-code-preview data-title="Demo">' +
    '<pre><code>&lt;p&gt;Hello preview&lt;/p&gt;</code></pre></div></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  await run("content/code-preview.js", w);
  const box = w.document.querySelector("[data-code-preview]");
  assert.strictEqual(box.querySelector("iframe"), null, "no iframe on initial load");

  const runBtn = box.querySelector(".mt-code-preview-run");
  const closeBtn = box.querySelector(".mt-code-preview-close");
  assert.strictEqual(runBtn.hidden, false);
  assert.strictEqual(closeBtn.hidden, true);

  runBtn.click();
  const frame = box.querySelector("iframe");
  assert.ok(frame, "iframe created on click");
  assert.strictEqual(frame.getAttribute("sandbox"), "allow-scripts");
  assert.doesNotMatch(frame.getAttribute("sandbox"), /allow-same-origin/);
  assert.strictEqual(frame.referrerPolicy, "no-referrer");
  assert.strictEqual(frame.title, "Demo");
  assert.match(frame.srcdoc, /<p>Hello preview<\/p>/);
  assert.strictEqual(box.querySelectorAll("p").length, 0, "preview HTML must never leak into host DOM");
  assert.strictEqual(runBtn.hidden, true);
  assert.strictEqual(closeBtn.hidden, false);

  closeBtn.click();
  assert.strictEqual(box.querySelector("iframe"), null, "close removes iframe");
  assert.strictEqual(runBtn.hidden, false);
  assert.strictEqual(closeBtn.hidden, true);
});

test("code-preview closes on Escape and respects template source", async () => {
  const html = '<!doctype html><html><body><div data-code-preview>' +
    '<template data-code-preview-src>&lt;!doctype html&gt;&lt;html&gt;&lt;body&gt;Hi&lt;/body&gt;&lt;/html&gt;</template>' +
    '</div></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  await run("content/code-preview.js", w);
  const box = w.document.querySelector("[data-code-preview]");
  box.querySelector(".mt-code-preview-run").click();
  assert.match(box.querySelector("iframe").srcdoc, /^<!doctype html><html><head><meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'"><\/head><body>Hi<\/body><\/html>$/);
  box.dispatchEvent(new w.KeyboardEvent("keydown", { key: "Escape", bubbles: true }));
  assert.strictEqual(box.querySelector("iframe"), null);
});

test("code-preview routes srcdoc through modootoday-preview Trusted Types policy when enforced", async () => {
  const html = '<!doctype html><html><body><div data-code-preview><pre><code>&lt;b&gt;TT&lt;/b&gt;</code></pre></div></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  let policyName = null;
  let calls = 0;
  w.trustedTypes = {
    createPolicy: (name, rules) => {
      policyName = name;
      return { createHTML: (s) => { calls++; return rules.createHTML(s); } };
    },
  };
  await run("content/code-preview.js", w);
  const box = w.document.querySelector("[data-code-preview]");
  box.querySelector(".mt-code-preview-run").click();
  assert.strictEqual(policyName, "modootoday-preview");
  assert.strictEqual(calls, 1);
  assert.match(box.querySelector("iframe").srcdoc, /<b>TT<\/b>/);
});
