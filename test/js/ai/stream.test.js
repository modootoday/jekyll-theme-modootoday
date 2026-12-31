import assert from "node:assert/strict";
import test from "node:test";
import { parseStreamLine, readAskStream } from "../../../assets/js/modootoday/ai/stream.js";

function makeStreamResponse(chunks, contentType = "text/event-stream") {
  const enc = new TextEncoder();
  let idx = 0;
  const body = {
    getReader: () => ({
      read: async () => (idx < chunks.length ? { done: false, value: enc.encode(chunks[idx++]) } : { done: true, value: undefined }),
      cancel: async () => { idx = chunks.length; },
      releaseLock: () => {},
    }),
  };
  return { headers: { get: (k) => (k.toLowerCase() === "content-type" ? contentType : null) }, body };
}

test("parseStreamLine parses SSE, NDJSON, comments, and [DONE]", () => {
  assert.equal(parseStreamLine(": heartbeat"), null);
  assert.deepEqual(parseStreamLine("data: [DONE]"), { done: true });
  assert.equal(parseStreamLine('data: {"delta":"Hel"}').delta, "Hel");
  assert.equal(parseStreamLine('{"text":"lo"}').delta, "lo");
  assert.equal(parseStreamLine("data: plain").delta, "plain");
});

test("readAskStream handles split SSE chunks and citations safely", async () => {
  const parts = [];
  let cites = null;
  const res = makeStreamResponse([
    'data: {"delta":"Hel',
    'lo "}\n\ndata: {"delta":"<script>x</script>","citations":[{"url":"https://docs.example/a","title":"A"}]}\n',
    "data: [DONE]\n",
  ]);
  const out = await readAskStream(res, { maxBytes: 1024, onDelta: (d) => parts.push(d), onCitations: (c) => { cites = c; } });
  assert.equal(out.overflow, false);
  assert.equal(out.text, "Hello <script>x</script>");
  assert.equal(parts.join(""), "Hello <script>x</script>");
  assert.equal(cites.length, 1);
});

test("readAskStream enforces maxBytes overflow cap", async () => {
  const res = makeStreamResponse([`data: {"delta":"${"x".repeat(200)}"}\n`], "application/x-ndjson");
  const out = await readAskStream(res, { maxBytes: 32 });
  assert.equal(out.overflow, true);
});

test("readAskStream falls back to JSON response", async () => {
  const res = {
    headers: { get: () => "application/json" },
    text: async () => JSON.stringify({ answer: "Static reply", citations: [{ url: "/guide/", title: "Guide" }] }),
  };
  const out = await readAskStream(res, { maxBytes: 1024 });
  assert.equal(out.overflow, false);
  assert.equal(out.text, "Static reply");
  assert.equal(out.citations.length, 1);
});
