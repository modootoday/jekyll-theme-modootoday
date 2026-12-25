// jsdom tests for assets/js/modootoday/doc/feedback.js (adr:modootoday/20261225185501).
const test = require("node:test");
const assert = require("node:assert");
const { JSDOM } = require("jsdom");
const { load, run } = require("./support/module.js");

test("feedback validEndpoint accepts only https:// without userinfo", async () => {
  const { validEndpoint } = await load("doc/feedback.js");
  assert.strictEqual(validEndpoint("https://fb.example/api"), "https://fb.example/api");
  assert.strictEqual(validEndpoint("http://fb.example/api"), null);
  assert.strictEqual(validEndpoint("https://u:p@fb.example/api"), null);
  assert.strictEqual(validEndpoint("not a url"), null);
});

test("feedback sends POST JSON on vote, keeps comment open then locks after comment submit", async () => {
  const html = '<!doctype html><html><body><p class="mt-page-feedback" data-mt-feedback ' +
    'data-mt-feedback-endpoint="https://fb.example/vote" data-mt-feedback-url="https://docs.example/g/" ' +
    'data-mt-feedback-title="Guide" data-mt-feedback-thanks="Thanks!" data-mt-feedback-error="Oops." ' +
    'data-mt-feedback-comment data-mt-feedback-placeholder="Note" data-mt-feedback-send="Send">' +
    '<button type="button" data-mt-fb-vote="yes">Yes</button> ' +
    '<button type="button" data-mt-fb-vote="no">No</button></p></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/g/" }).window;
  const calls = [];
  w.fetch = async (url, opts) => {
    calls.push({ url, opts });
    return { ok: true, status: 200 };
  };
  await run("doc/feedback.js", w);
  assert.strictEqual(calls.length, 0);

  w.document.querySelector('[data-mt-fb-vote="yes"]').click();
  await new Promise((r) => setTimeout(r, 20));
  assert.strictEqual(calls.length, 1);
  assert.strictEqual(calls[0].url, "https://fb.example/vote");
  assert.strictEqual(calls[0].opts.method, "POST");
  assert.strictEqual(calls[0].opts.credentials, "omit");
  assert.deepStrictEqual(JSON.parse(calls[0].opts.body), { url: "https://docs.example/g/", title: "Guide", helpful: true });
  assert.strictEqual(w.document.querySelector('[role="status"]').textContent, "Thanks!");
  assert.strictEqual(w.document.querySelector('[data-mt-fb-vote="yes"]').disabled, true);
  assert.strictEqual(w.document.querySelector('[data-mt-fb-vote="no"]').disabled, true);

  const input = w.document.querySelector('.mt-feedback-comment input');
  const sendBtn = w.document.querySelector('.mt-feedback-comment button');
  assert.strictEqual(input.disabled, false);
  input.value = "Clear example";
  sendBtn.click();
  await new Promise((r) => setTimeout(r, 20));
  assert.strictEqual(calls.length, 2);
  assert.deepStrictEqual(JSON.parse(calls[1].opts.body), {
    url: "https://docs.example/g/", title: "Guide", helpful: true, comment: "Clear example"
  });
  assert.strictEqual(input.disabled, true);
  assert.strictEqual(sendBtn.disabled, true);
});

test("feedback announces error and keeps controls enabled on HTTP failure", async () => {
  const html = '<!doctype html><html><body><p class="mt-page-feedback" data-mt-feedback ' +
    'data-mt-feedback-endpoint="https://fb.example/vote" data-mt-feedback-error="Failed.">' +
    '<button type="button" data-mt-fb-vote="no">No</button></p></body></html>';
  const w = new JSDOM(html, { url: "https://docs.example/g/" }).window;
  w.fetch = async () => ({ ok: false, status: 500 });
  await run("doc/feedback.js", w);
  w.document.querySelector('[data-mt-fb-vote="no"]').click();
  await new Promise((r) => setTimeout(r, 20));
  assert.strictEqual(w.document.querySelector('[role="status"]').textContent, "Failed.");
  assert.strictEqual(w.document.querySelector('[data-mt-fb-vote="no"]').disabled, false);
});
