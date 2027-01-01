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

test("mountPaletteAsk lazily loads and caches chunks from data-ask-chunks-url without importing ask.js", async () => {
  const fs = await import("node:fs");
  const src = fs.readFileSync(new URL("../../../assets/js/modootoday/chrome/palette-ask.js", import.meta.url), "utf8");
  assert.ok(!src.includes("ask.js"), "palette-ask.js must not import ask.js");
  assert.ok(src.includes("../ai/client.js"), "palette-ask.js must import ../ai/client.js");

  const html = `<!doctype html><html><body><div class="mt-search" data-mt-ask-palette data-ask-endpoint="https://ask.example/v1" data-ask-chunks-url="/docs/search-chunks.json"><input value="install guide" /><div class="panel"></div></div></body></html>`;
  const dom = new JSDOM(html, { url: "https://site.example/" });
  const win = dom.window, doc = win.document;
  const calls = [];
  win.fetch = async (url, opts) => {
    calls.push({ url, opts });
    if (url === "/docs/search-chunks.json") {
      return { ok: true, status: 200, headers: { get: () => "application/json" }, text: async () => JSON.stringify([{ title: "Install", url: "/docs/install/", heading: "Setup", snippet: "Install guide steps", lang: "en" }]) };
    }
    return { ok: true, status: 200, headers: { get: () => "application/json" }, text: async () => JSON.stringify({ answer: "Done", citations: [] }) };
  };
  const ui = mountPaletteAsk(doc, doc.querySelector(".panel"), doc.querySelector(".mt-search"), doc.querySelector("input"));
  assert.equal(calls.length, 0);
  await ui.runAsk();
  assert.equal(calls.length, 2);
  assert.equal(calls[0].url, "/docs/search-chunks.json");
  assert.equal(calls[0].opts.credentials, "omit");
  assert.equal(JSON.parse(calls[1].opts.body).chunks.length, 1);
  await ui.runAsk();
  assert.equal(calls.length, 3, "chunks must be cached across subsequent queries");
  assert.equal(calls[2].url, "https://ask.example/v1");
});
