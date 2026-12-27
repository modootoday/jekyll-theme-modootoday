// jsdom tests for assets/js/modootoday/blog/social-comments.js (Bluesky/Mastodon, XSS, caps, errors).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");
const { JSDOM } = require("jsdom");
const { load } = require("../support/module.js");

function makeDom({ provider = "bluesky", sourceUrl = "at://did:plc:abc123/app.bsky.feed.post/xyz789", empty = "None yet.", error = "Load failed." } = {}) {
  const html = `<!doctype html><html><body>
    <section class="mt-comments" data-nosnippet data-mt-social-comments
      data-provider="${provider}" data-source-url="${sourceUrl}"
      data-label-empty="${empty}" data-label-error="${error}">
      <div class="mt-comments-mount">
        <button type="button" class="mt-comments-load" data-mt-social-load hidden>Load comments</button>
      </div>
    </section></body></html>`;
  return new JSDOM(html, { url: "https://x.test/posts/hello/" }).window;
}

const flush = () => new Promise((r) => setTimeout(r, 15));

function streamResponse(chunks, { ok = true, headers = {} } = {}) {
  let i = 0;
  return {
    ok,
    headers: { get: (k) => headers[k.toLowerCase()] ?? null },
    body: {
      getReader: () => ({
        read: async () => (i < chunks.length ? { done: false, value: chunks[i++] } : { done: true }),
        cancel: async () => {},
      }),
    },
  };
}

test("source code has zero unsafe DOM sinks or dynamic script/style injection", () => {
  const src = fs.readFileSync(path.join(__dirname, "../../../assets/js/modootoday/blog/social-comments.js"), "utf8");
  for (const bad of ["innerHTML", "outerHTML", "insertAdjacentHTML", "document.write", "eval(", "createElement(\"script\")", ".style."]) {
    assert.strictEqual(src.includes(bad), false, `unexpected sink: ${bad}`);
  }
});

test("toApiUrl converts valid Bluesky/Mastodon URLs and rejects unsafe inputs", async () => {
  const { toApiUrl } = await load("blog/social-comments.js");
  assert.strictEqual(
    toApiUrl("bluesky", "at://did:plc:abc123/app.bsky.feed.post/rkey1"),
    "https://public.api.bsky.app/xrpc/app.bsky.feed.getPostThread?uri=at%3A%2F%2Fdid%3Aplc%3Aabc123%2Fapp.bsky.feed.post%2Frkey1&depth=3"
  );
  assert.strictEqual(
    toApiUrl("bluesky", "https://bsky.app/profile/alice.bsky.social/post/rkey2"),
    "https://public.api.bsky.app/xrpc/app.bsky.feed.getPostThread?uri=at%3A%2F%2Falice.bsky.social%2Fapp.bsky.feed.post%2Frkey2&depth=3"
  );
  assert.strictEqual(
    toApiUrl("mastodon", "https://mastodon.example/@alice/123456"),
    "https://mastodon.example/api/v1/statuses/123456/context"
  );
  const badBsky = [
    "http://bsky.app/profile/alice.bsky.social/post/1",
    "https://evil.example/profile/alice.bsky.social/post/1",
    "https://user:pass@bsky.app/profile/alice.bsky.social/post/1",
    "javascript:alert(1)",
    "at://did:plc:abc/app.bsky.feed.post/1\nfoo",
  ];
  for (const u of badBsky) assert.strictEqual(toApiUrl("bluesky", u), null, u);
  const badMasto = [
    "http://mastodon.example/@alice/1",
    "https://user:pass@mastodon.example/@alice/1",
    "https://127.0.0.1/@alice/1",
    "https://[::1]/@alice/1",
    "https://mastodon.example:8443/@alice/1",
    "https://mastodon.example/@alice/notdigits",
    "https://mastodon.example/@alice/1\r\n",
  ];
  for (const u of badMasto) assert.strictEqual(toApiUrl("mastodon", u), null, u);
});

test("zero network requests or scripts on load; reveals load button", async () => {
  const w = makeDom();
  let calls = 0;
  w.fetch = async () => { calls++; return { ok: true, text: async () => "{}" }; };
  const btn = w.document.querySelector("[data-mt-social-load]");
  assert.strictEqual(btn.hidden, true);
  (await load("blog/social-comments.js")).init(w.document);
  assert.strictEqual(btn.hidden, false);
  assert.strictEqual(calls, 0);
  assert.strictEqual(w.document.querySelectorAll("script, iframe").length, 0);
});

test("loads Bluesky nested replies on click and enforces 50-reply limit", async () => {
  const w = makeDom({ provider: "bluesky", sourceUrl: "https://bsky.app/profile/alice.example/post/root1" });
  const seen = [];
  const replies = Array.from({ length: 60 }, (_, i) => ({
    post: {
      uri: `at://did:plc:u${i}/app.bsky.feed.post/p${i}`,
      author: { handle: `u${i}.example`, displayName: `User ${i}` },
      record: { text: `Reply #${i}`, createdAt: "2026-12-27T12:00:00Z" },
    },
    replies: i === 0 ? [{
      post: {
        uri: "at://did:plc:nested/app.bsky.feed.post/pn",
        author: { handle: "bob.example", displayName: "Bob" },
        record: { text: "Nested reply", createdAt: "2026-12-27T12:05:00Z" },
      },
    }] : [],
  }));
  w.fetch = async (url, opts) => {
    seen.push([url, opts]);
    return { ok: true, headers: { get: () => null }, text: async () => JSON.stringify({ thread: { replies } }) };
  };
  (await load("blog/social-comments.js")).init(w.document);
  w.document.querySelector("[data-mt-social-load]").click();
  await flush();

  assert.strictEqual(seen.length, 1);
  assert.strictEqual(seen[0][1].credentials, "omit");
  assert.strictEqual(seen[0][1].referrerPolicy, "no-referrer");
  assert.match(seen[0][0], /^https:\/\/public\.api\.bsky\.app\/xrpc\/app\.bsky\.feed\.getPostThread\?/);
  const items = w.document.querySelectorAll(".mt-social-reply");
  assert.strictEqual(items.length, 50);
  assert.strictEqual(items[1].dataset.depth, "1");
  assert.strictEqual(items[1].querySelector(".mt-social-reply-body").textContent, "Nested reply");
  assert.strictEqual(items[0].querySelector("a").href, "https://bsky.app/profile/u0.example/post/p0");
  assert.strictEqual(w.document.querySelector("[data-mt-social-load]"), null);
});

test("loads Mastodon replies, strips HTML linearly, and neutralizes XSS payloads", async () => {
  const w = makeDom({ provider: "mastodon", sourceUrl: "https://mastodon.example/@alice/999" });
  const payload = {
    descendants: [{
      account: { display_name: "<img src=x onerror=alert(1)>Eve", acct: "eve@mastodon.example" },
      created_at: "2026-12-27T10:00:00Z",
      url: "javascript:alert(1)",
      content: '<p>Hello &amp; welcome <script>alert("xss")</script></p><p>Tag &lt;b&gt;escaped&lt;/b&gt; &#39;ok&#39; &#x21;</p><br>End',
    }],
  };
  let fetched = "";
  w.fetch = async (url) => {
    fetched = url;
    return { ok: true, headers: { get: () => null }, text: async () => JSON.stringify(payload) };
  };
  (await load("blog/social-comments.js")).init(w.document);
  w.document.querySelector("[data-mt-social-load]").click();
  await flush();

  assert.strictEqual(fetched, "https://mastodon.example/api/v1/statuses/999/context");
  assert.strictEqual(w.document.querySelectorAll("script, img").length, 0);
  assert.strictEqual(w.document.querySelector(".mt-social-reply a"), null);
  const body = w.document.querySelector(".mt-social-reply-body").textContent;
  assert.strictEqual(body, "Hello & welcome alert(\"xss\")\n\nTag <b>escaped</b> 'ok' !\n\nEnd");
  assert.strictEqual(w.document.querySelector(".mt-social-reply strong").textContent, "<img src=x onerror=alert(1)>Eve");
});

test("shows empty message when there are no replies", async () => {
  const w = makeDom({ empty: "No social replies." });
  w.fetch = async () => ({ ok: true, headers: { get: () => null }, text: async () => JSON.stringify({ thread: { replies: [] } }) });
  (await load("blog/social-comments.js")).init(w.document);
  w.document.querySelector("[data-mt-social-load]").click();
  await flush();
  assert.strictEqual(w.document.querySelector(".mt-comments-status").textContent, "No social replies.");
});

test("rejects oversized responses (content-length, streamed, and text fallback)", async () => {
  // content-length header over 256 KiB
  let w = makeDom({ error: "Too big." });
  w.fetch = async () => ({ ok: true, headers: { get: (k) => (k === "content-length" ? "300000" : null) }, text: async () => "{}" });
  (await load("blog/social-comments.js")).init(w.document);
  w.document.querySelector("[data-mt-social-load]").click();
  await flush();
  assert.strictEqual(w.document.querySelector(".mt-comments-status").textContent, "Too big.");
  assert.strictEqual(w.document.querySelector("[data-mt-social-load]").disabled, false);

  // streamed body exceeding 256 KiB without content-length
  w = makeDom({ error: "Stream too big." });
  const big = new Uint8Array(262145);
  w.fetch = async () => streamResponse([big]);
  (await load("blog/social-comments.js")).init(w.document);
  w.document.querySelector("[data-mt-social-load]").click();
  await flush();
  assert.strictEqual(w.document.querySelector(".mt-comments-status").textContent, "Stream too big.");
  assert.strictEqual(w.document.querySelector("[data-mt-social-load]").disabled, false);

  // text fallback exceeding 256 KiB
  w = makeDom({ error: "Text too big." });
  w.fetch = async () => ({ ok: true, headers: { get: () => null }, text: async () => "x".repeat(262145) });
  (await load("blog/social-comments.js")).init(w.document);
  w.document.querySelector("[data-mt-social-load]").click();
  await flush();
  assert.strictEqual(w.document.querySelector(".mt-comments-status").textContent, "Text too big.");
});

test("handles timeout/abort, HTTP error, and invalid source URL with alert and retry", async () => {
  let w = makeDom({ sourceUrl: "http://insecure.example/@a/1", error: "Bad source." });
  let calls = 0;
  w.fetch = async () => { calls++; return { ok: true, text: async () => "{}" }; };
  (await load("blog/social-comments.js")).init(w.document);
  const btn1 = w.document.querySelector("[data-mt-social-load]");
  btn1.click();
  btn1.click();
  await flush();
  assert.strictEqual(calls, 0);
  assert.strictEqual(w.document.querySelectorAll("[role='alert']").length, 1);
  assert.strictEqual(w.document.querySelector("[role='alert']").textContent, "Bad source.");

  w = makeDom({ error: "Timed out." });
  w.fetch = async (_url, opts) => {
    assert.ok(opts.signal);
    const err = new Error("aborted");
    err.name = "AbortError";
    throw err;
  };
  (await load("blog/social-comments.js")).init(w.document);
  w.document.querySelector("[data-mt-social-load]").click();
  await flush();
  assert.strictEqual(w.document.querySelector("[role='alert']").textContent, "Timed out.");
  assert.strictEqual(w.document.querySelector("[data-mt-social-load]").disabled, false);

  w = makeDom({ error: "HTTP error." });
  w.fetch = async () => ({ ok: false, headers: { get: () => null }, text: async () => "" });
  (await load("blog/social-comments.js")).init(w.document);
  w.document.querySelector("[data-mt-social-load]").click();
  await flush();
  assert.strictEqual(w.document.querySelector("[role='alert']").textContent, "HTTP error.");
});
