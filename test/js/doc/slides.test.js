// jsdom tests for assets/js/modootoday/doc/slides.js (adr:modootoday/20261225014506).
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { load, run } = require("../support/module.js");

test("slides helpers clamp indices and map keyboard navigation keys", async () => {
  const { clampIndex, nextIndexForKey } = await load("doc/slides.js");
  assert.strictEqual(clampIndex(-2, 4), 0);
  assert.strictEqual(clampIndex(9, 4), 3);
  assert.strictEqual(clampIndex(2, 4), 2);
  assert.strictEqual(nextIndexForKey("ArrowRight", 0, 3), 1);
  assert.strictEqual(nextIndexForKey(" ", 1, 3), 2);
  assert.strictEqual(nextIndexForKey("ArrowLeft", 2, 3), 1);
  assert.strictEqual(nextIndexForKey("Home", 2, 3), 0);
  assert.strictEqual(nextIndexForKey("End", 0, 3), 2);
  assert.strictEqual(nextIndexForKey("a", 0, 3), null);
});

test("slides navigates with buttons, keys, Escape overview, and print handout hooks", async () => {
  const html = '<!doctype html><html><body><div data-mt-slides>' +
    '<nav><button data-mt-slides-prev>Prev</button>' +
    '<span data-mt-slides-status role="status" aria-live="polite">1 / 3</span>' +
    '<button data-mt-slides-next>Next</button>' +
    '<button data-mt-slides-overview aria-pressed="false">Overview</button></nav>' +
    '<section data-mt-slide>Slide 1</section>' +
    '<section data-mt-slide>Slide 2</section>' +
    '<section data-mt-slide>Slide 3</section>' +
    '<input type="text" id="box"></div></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/talk/" }).window;
  await run("doc/slides.js", w);

  const slides = [...w.document.querySelectorAll("[data-mt-slide]")];
  const status = w.document.querySelector("[data-mt-slides-status]");
  const ov = w.document.querySelector("[data-mt-slides-overview]");

  assert.deepStrictEqual(slides.map((s) => s.hidden), [false, true, true]);
  assert.strictEqual(status.textContent, "1 / 3");

  w.document.dispatchEvent(new w.KeyboardEvent("keydown", { key: "ArrowRight" }));
  assert.deepStrictEqual(slides.map((s) => s.hidden), [true, false, true]);
  assert.strictEqual(status.textContent, "2 / 3");

  // Ignore arrow keys typed inside inputs.
  w.document.querySelector("#box").dispatchEvent(new w.KeyboardEvent("keydown", { key: "ArrowRight", bubbles: true }));
  assert.strictEqual(status.textContent, "2 / 3");

  w.document.dispatchEvent(new w.KeyboardEvent("keydown", { key: "End" }));
  assert.strictEqual(status.textContent, "3 / 3");
  assert.strictEqual(w.document.querySelector("[data-mt-slides-next]").disabled, true);

  w.document.dispatchEvent(new w.KeyboardEvent("keydown", { key: "Escape" }));
  assert.deepStrictEqual(slides.map((s) => s.hidden), [false, false, false]);
  assert.strictEqual(ov.getAttribute("aria-pressed"), "true");
  assert.strictEqual(status.textContent, "Overview (3)");

  w.document.dispatchEvent(new w.KeyboardEvent("keydown", { key: "Escape" }));
  assert.strictEqual(status.textContent, "3 / 3");
  w.document.querySelector("[data-mt-slides-prev]").click();
  assert.strictEqual(status.textContent, "2 / 3");

  // Print shows all slides; afterprint restores active slide.
  w.dispatchEvent(new w.Event("beforeprint"));
  assert.deepStrictEqual(slides.map((s) => s.hidden), [false, false, false]);
  w.dispatchEvent(new w.Event("afterprint"));
  assert.deepStrictEqual(slides.map((s) => s.hidden), [true, false, true]);
});
