// jsdom tests for assets/js/modootoday/blog/comments.js: zero third-party requests until click, validated repo, theme sync.
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { load } = require("../support/module.js");

function makeDom({ repo = "octo/site", theme = "preferred_color_scheme", htmlTheme = "light" } = {}) {
  const html = `<!doctype html><html data-theme="${htmlTheme}"><body>
    <section class="mt-comments" data-nosnippet>
      <div class="mt-comments-mount">
        <button type="button" class="mt-comments-load" data-mt-comments-load hidden
          data-repo="${repo}" data-repo-id="R_123" data-category="General" data-category-id="C_456"
          data-mapping="pathname" data-strict="0" data-reactions-enabled="1" data-emit-metadata="0"
          data-input-position="bottom" data-lang="en" data-theme="${theme}">Load comments</button>
      </div>
    </section></body></html>`;
  return new JSDOM(html, { url: "https://x.test/posts/hello/" }).window;
}

test("mounts zero scripts or iframes before user clicks and reveals button", async () => {
  const w = makeDom();
  const btn = w.document.querySelector("[data-mt-comments-load]");
  assert.strictEqual(btn.hidden, true);
  (await load("blog/comments.js")).init(w.document);
  assert.strictEqual(btn.hidden, false);
  assert.strictEqual(w.document.querySelectorAll("script").length, 0);
  assert.strictEqual(w.document.querySelectorAll("iframe").length, 0);
});

test("mounts giscus script on click and syncs theme via postMessage", async () => {
  const w = makeDom({ htmlTheme: "dark" });
  (await load("blog/comments.js")).init(w.document);
  w.document.querySelector("[data-mt-comments-load]").click();

  assert.strictEqual(w.document.querySelector("[data-mt-comments-load]"), null);
  assert.strictEqual(w.document.activeElement, w.document.querySelector(".mt-comments-mount"));
  const s = w.document.querySelector(".mt-comments-mount script");
  assert.ok(s);
  assert.strictEqual(s.src, "https://giscus.app/client.js");
  assert.strictEqual(s.async, true);
  assert.strictEqual(s.crossOrigin, "anonymous");
  assert.strictEqual(s.getAttribute("data-repo"), "octo/site");
  assert.strictEqual(s.getAttribute("data-repo-id"), "R_123");
  assert.strictEqual(s.getAttribute("data-category"), "General");
  assert.strictEqual(s.getAttribute("data-category-id"), "C_456");
  assert.strictEqual(s.getAttribute("data-theme"), "dark");
  assert.strictEqual(s.getAttribute("data-loading"), "lazy");

  const posted = [];
  const frame = w.document.createElement("iframe");
  frame.className = "giscus-frame";
  Object.defineProperty(frame, "contentWindow", { value: { postMessage: (msg, origin) => posted.push([msg, origin]) } });
  w.document.querySelector(".mt-comments-mount").appendChild(frame);

  w.document.dispatchEvent(new w.CustomEvent("mt:themechange", { detail: { theme: "light", source: "toggle" } }));
  assert.deepStrictEqual(posted, [[{ giscus: { setConfig: { theme: "light" } } }, "https://giscus.app"]]);
});

test("keeps explicit theme and ignores mt:themechange", async () => {
  const w = makeDom({ theme: "noborder_dark", htmlTheme: "light" });
  (await load("blog/comments.js")).init(w.document);
  w.document.querySelector("[data-mt-comments-load]").click();

  const s = w.document.querySelector(".mt-comments-mount script");
  assert.strictEqual(s.getAttribute("data-theme"), "noborder_dark");

  const posted = [];
  const frame = w.document.createElement("iframe");
  frame.className = "giscus-frame";
  Object.defineProperty(frame, "contentWindow", { value: { postMessage: (msg, origin) => posted.push([msg, origin]) } });
  w.document.querySelector(".mt-comments-mount").appendChild(frame);
  w.document.dispatchEvent(new w.CustomEvent("mt:themechange", { detail: { theme: "dark", source: "toggle" } }));
  assert.strictEqual(posted.length, 0);
});

test("rejects invalid data-repo without mounting script", async () => {
  for (const repo of ["badrepo", "../evil", "a/b/c", "a/b..c"]) {
    const w = makeDom({ repo });
    (await load("blog/comments.js")).init(w.document);
    w.document.querySelector("[data-mt-comments-load]").click();
    assert.strictEqual(w.document.querySelector("script"), null);
    assert.ok(w.document.querySelector("[data-mt-comments-load]"));
  }
});
