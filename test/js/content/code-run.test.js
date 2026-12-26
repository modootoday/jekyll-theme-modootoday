// jsdom tests for assets/js/modootoday/content/code-run.js (adr:modootoday/20261226032503).
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { run } = require("../support/module.js");

test("code-run creates no iframe on load, uses strict sandbox, Trusted Types, and escapes </script>", async () => {
  const html = '<!doctype html><html><body><div class="mt-code-run" data-code-run>' +
    '<pre><code>console.log("&lt;/script&gt;hi");</code></pre></div></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  let policyName = null;
  let ttCalls = 0;
  w.trustedTypes = {
    createPolicy: (name, rules) => {
      policyName = name;
      return { createHTML: (s) => { ttCalls += 1; return rules.createHTML(s); } };
    },
  };
  await run("content/code-run.js", w);
  const box = w.document.querySelector("[data-code-run]");
  assert.strictEqual(box.querySelector("iframe"), null, "no iframe on load");

  const runBtn = box.querySelector(".mt-code-run-btn");
  const stopBtn = box.querySelector(".mt-code-run-stop");
  const clearBtn = box.querySelector(".mt-code-run-clear");
  const out = box.querySelector(".mt-code-run-out");
  assert.strictEqual(out.getAttribute("role"), "status");
  assert.strictEqual(stopBtn.hidden, true);
  assert.ok(clearBtn);

  runBtn.click();
  const frame = box.querySelector("iframe");
  assert.ok(frame);
  assert.strictEqual(frame.getAttribute("sandbox"), "allow-scripts");
  assert.doesNotMatch(frame.getAttribute("sandbox"), /allow-same-origin/);
  assert.strictEqual(frame.referrerPolicy, "no-referrer");
  assert.strictEqual(policyName, "modootoday-code-run");
  assert.strictEqual(ttCalls, 1);
  assert.match(frame.srcdoc, /default-src 'none'; script-src 'unsafe-inline'/);
  assert.strictEqual((frame.srcdoc.match(/<script>/g) || []).length, 2, "two script tags isolate shim from user code");
  assert.match(frame.srcdoc, /"info","debug","warn","error","table"/);
  assert.match(frame.srcdoc, /<\\\/script>hi/);

  box.dispatchEvent(new w.KeyboardEvent("keydown", { key: "Escape", bubbles: true }));
  assert.strictEqual(box.querySelector("iframe"), null, "Escape unloads frame");
  assert.strictEqual(stopBtn.hidden, true);
});

test("code-run handles token-scoped postMessage output safely with textContent and done/clear", async () => {
  const html = '<!doctype html><html><body><div data-code-run><pre><code>console.log(1)</code></pre></div></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  await run("content/code-run.js", w);
  const box = w.document.querySelector("[data-code-run]");
  const out = box.querySelector(".mt-code-run-out");
  box.querySelector(".mt-code-run-btn").click();
  const frame = box.querySelector("iframe");
  const token = frame.srcdoc.match(/var tk=("[^"]+")/)[1];
  const tk = JSON.parse(token);

  // Wrong token and wrong source are ignored.
  w.dispatchEvent(new w.MessageEvent("message", { source: frame.contentWindow, data: { mtCodeRun: "wrong", level: "log", args: ["bad"] } }));
  w.dispatchEvent(new w.MessageEvent("message", { source: w, data: { mtCodeRun: tk, level: "log", args: ["spoof"] } }));
  assert.strictEqual(out.textContent, "");

  // Valid messages render strictly via textContent.
  w.dispatchEvent(new w.MessageEvent("message", { source: frame.contentWindow, data: { mtCodeRun: tk, level: "log", args: ["<b>ok</b>"] } }));
  w.dispatchEvent(new w.MessageEvent("message", { source: frame.contentWindow, data: { mtCodeRun: tk, level: "warn", args: ["careful"] } }));
  w.dispatchEvent(new w.MessageEvent("message", { source: frame.contentWindow, data: { mtCodeRun: tk, level: "error", args: ["boom"] } }));
  assert.strictEqual(out.querySelector("b"), null, "HTML tags must stay plain text");
  assert.strictEqual(out.textContent, "<b>ok</b>\n[warn] careful\n[error] boom");

  w.dispatchEvent(new w.MessageEvent("message", { source: frame.contentWindow, data: { mtCodeRun: tk, level: "done", args: [] } }));
  assert.strictEqual(box.querySelector("iframe"), null, "done unloads iframe");
  assert.strictEqual(box.querySelector(".mt-code-run-btn").disabled, false);

  box.querySelector(".mt-code-run-clear").click();
  assert.strictEqual(out.textContent, "");
});

test("code-run enforces timeout and Stop button tears down running iframe", async () => {
  const html = '<!doctype html><html><body><div data-code-run data-timeout="30"><pre><code>while(true){}</code></pre></div></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/" }).window;
  await run("content/code-run.js", w);
  const box = w.document.querySelector("[data-code-run]");
  box.querySelector(".mt-code-run-btn").click();
  assert.ok(box.querySelector("iframe"));
  await new Promise((r) => setTimeout(r, 60));
  assert.strictEqual(box.querySelector("iframe"), null);
  assert.match(box.querySelector(".mt-code-run-out").textContent, /Timed out after 30ms/);

  box.querySelector(".mt-code-run-btn").click();
  assert.ok(box.querySelector("iframe"));
  box.querySelector(".mt-code-run-stop").click();
  assert.strictEqual(box.querySelector("iframe"), null);
});
