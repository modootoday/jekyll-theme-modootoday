import assert from "node:assert/strict";
import test from "node:test";
import { JSDOM } from "jsdom";
import { mountPaletteAsk } from "../../../assets/js/modootoday/chrome/palette-ask.js";

test("mountPaletteAsk streams via textContent and filters citations by allow_origins", async () => {
  const html = `<!doctype html><html><body><div class="mt-search" data-mt-ask-palette data-ask-endpoint="https://ask.example/v1" data-ask-stream="true" data-ask-allow-origins='["https://docs.example"]'><input value="How?" /><div class="panel"></div></div></body></html>`;
  const dom = new JSDOM(html, { url: "https://site.example/" });
  const win = dom.window, doc = win.document;
  const enc = new TextEncoder();
  let called = 0;
  win.fetch = async () => {
    called++;
    let done = false;
    return {
      status: 200,
      headers: { get: () => "text/event-stream" },
      body: {
        getReader: () => ({
          read: async () => {
            if (done) { return { done: true }; }
            done = true;
            return {
              done: false,
              value: enc.encode('data: {"delta":"<b>Safe</b>","citations":[{"url":"https://docs.example/ok","title":"OK"},{"url":"https://evil.example/bad","title":"Bad"}]}\ndata: [DONE]\n'),
            };
          },
          cancel: async () => {},
          releaseLock: () => {},
        }),
      },
    };
  };
  const box = doc.querySelector(".mt-search"), panel = doc.querySelector(".panel"), input = doc.querySelector("input");
  const ui = mountPaletteAsk(doc, panel, box, input);
  assert.equal(called, 0, "zero network on mount");
  ui.setVisible(true);
  assert.equal(ui.wrap.hidden, false);
  await ui.runAsk();
  assert.equal(called, 1);
  assert.equal(panel.querySelector(".mt-palette-ask-answer b"), null, "no innerHTML sinks");
  assert.equal(panel.querySelector(".mt-palette-ask-answer").textContent, "<b>Safe</b>");
  const links = [...panel.querySelectorAll(".mt-palette-ask-cites a")].map((a) => a.getAttribute("href"));
  assert.deepEqual(links, ["https://docs.example/ok"]);
});
