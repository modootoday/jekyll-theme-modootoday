// Tests for assets/js/modootoday/pwa/push-worker.js and push.js (adr:modootoday/20261222223502).
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { ORIGIN, ROOT, env } = require("../support/sw-env");
const { load } = require("../support/module.js");

const WORKER_SRC = fs.readFileSync(path.join(ROOT, "assets/js/modootoday/pwa/push-worker.js"), "utf8");
const VALID_KEY = Buffer.concat([Buffer.from([0x04]), Buffer.alloc(64, 0x41)]).toString("base64url");

function pushWorkerEnv(constants = {}) {
  const shown = [];
  const opened = [];
  const focused = [];
  const e = env({
    script: WORKER_SRC,
    constants: { scope: "/docs/", push: { title: "Docs", icon: "/docs/icon.png" }, ...constants },
  });
  e.self.registration.showNotification = async (title, opts) => { shown.push({ title, opts }); };
  e.self.clients.openWindow = async (url) => { opened.push(url); };
  e.self.clients.matchAll = async () => [{ url: ORIGIN + "/docs/news/", focus: async () => focused.push("/docs/news/") }];
  return { ...e, shown, opened, focused };
}

test("push-worker renders JSON push and guards cross-origin url/icon", async () => {
  const w = pushWorkerEnv();
  await w.dispatch("push", {
    data: {
      json: () => ({ title: "Release", body: "v1.20 is out", url: "https://evil.example/phish", icon: "https://evil.example/i.png" }),
      text: () => "",
    },
  });
  assert.equal(w.shown.length, 1);
  assert.equal(w.shown[0].title, "Release");
  assert.equal(w.shown[0].opts.body, "v1.20 is out");
  assert.equal(w.shown[0].opts.data.url, ORIGIN + "/docs/");
  assert.equal(w.shown[0].opts.icon, ORIGIN + "/docs/icon.png");
});

test("push-worker falls back to text payload and blocks out-of-scope paths", async () => {
  const w = pushWorkerEnv();
  await w.dispatch("push", {
    data: { json: () => { throw new Error("bad json"); }, text: () => "Plain update" },
  });
  assert.equal(w.shown[0].title, "Docs");
  assert.equal(w.shown[0].opts.body, "Plain update");

  await w.dispatch("notificationclick", {
    notification: { close: () => {}, data: { url: "/other/page/" } },
  });
  assert.deepEqual(w.opened, [ORIGIN + "/docs/"]);

  await w.dispatch("notificationclick", {
    notification: { close: () => {}, data: { url: "/docs/news/" } },
  });
  assert.deepEqual(w.focused, ["/docs/news/"]);
});

function fakeDom({ permission = "default", sub = null, fetchFn, withPush = true } = {}) {
  let currentSub = sub;
  let permCalls = 0;
  let unsubCalls = 0;
  const listeners = new Map();
  const status = { textContent: "", hidden: true };
  const hint = { hidden: false };
  const btn = {
    hidden: true,
    disabled: false,
    textContent: "Enable notifications",
    dataset: {
      enable: "Enable notifications",
      disable: "Disable notifications",
      enabled: "Notifications are enabled.",
      disabled: "Notifications are disabled.",
      denied: "Blocked.",
      unsupported: "Unsupported.",
      error: "Failed.",
    },
    attrs: {},
    parentElement: { querySelector: (sel) => (sel === ".mt-push-status" ? status : hint) },
    setAttribute(k, v) { this.attrs[k] = v; },
    addEventListener(type, fn) { listeners.set(type, fn); },
    async click() { await listeners.get("click")(); },
  };
  const link = {
    dataset: { mtPushKey: VALID_KEY, mtPushSub: "https://push.example/sub", mtPushUnsub: "", mtScope: "/docs/" },
  };
  const reg = {
    pushManager: {
      getSubscription: async () => currentSub,
      subscribe: async (opts) => {
        assert.equal(opts.userVisibleOnly, true);
        assert.equal(opts.applicationServerKey.length, 65);
        assert.equal(opts.applicationServerKey[0], 0x04);
        currentSub = {
          endpoint: "https://push.svc/1",
          toJSON: () => ({ endpoint: "https://push.svc/1", keys: { p256dh: "k", auth: "a" } }),
          unsubscribe: async () => { unsubCalls++; currentSub = null; return true; },
        };
        return currentSub;
      },
    },
  };
  const win = {
    Notification: { permission, requestPermission: async () => { permCalls++; return "granted"; } },
    PushManager: function PushManager() {},
    navigator: { serviceWorker: { ready: Promise.resolve(reg) } },
    fetch: fetchFn || (async () => ({ ok: true })),
  };
  const doc = {
    defaultView: win,
    documentElement: { lang: "en" },
    querySelector: (sel) => (withPush && sel.includes("data-mt-push-key") ? link : null),
  };
  const root = { ownerDocument: doc, querySelectorAll: (sel) => (sel === "button.mt-push" ? [btn] : []) };
  return { root, btn, status, hint, getPermCalls: () => permCalls, getUnsubCalls: () => unsubCalls };
}

test("push.js makes zero network calls on load and rolls back on POST failure", async () => {
  const { init } = await load("pwa/push.js");
  const calls = [];
  const d = fakeDom({
    fetchFn: async (url, init) => { calls.push({ url, init }); return { ok: false }; },
  });
  await init(d.root);
  assert.equal(d.btn.hidden, false);
  assert.equal(d.hint.hidden, true);
  assert.equal(calls.length, 0);
  assert.equal(d.getPermCalls(), 0);

  await d.btn.click();
  assert.equal(d.getPermCalls(), 1);
  assert.equal(calls.length, 1);
  assert.equal(d.getUnsubCalls(), 1);
  assert.equal(d.btn.attrs["aria-pressed"], "false");
  assert.equal(d.status.textContent, "Failed.");
});

test("push.js subscribes then unsubscribes on clicks", async () => {
  const { init } = await load("pwa/push.js");
  const calls = [];
  const d = fakeDom({
    fetchFn: async (url, init) => { calls.push({ url, method: init.method, body: JSON.parse(init.body) }); return { ok: true }; },
  });
  await init(d.root);
  await d.btn.click();
  assert.equal(calls[0].method, "POST");
  assert.equal(d.btn.attrs["aria-pressed"], "true");
  assert.equal(d.status.textContent, "Notifications are enabled.");

  await d.btn.click();
  assert.equal(calls[1].method, "DELETE");
  assert.equal(calls[1].body.endpoint, "https://push.svc/1");
  assert.equal(d.btn.attrs["aria-pressed"], "false");
  assert.equal(d.status.textContent, "Notifications are disabled.");
});
