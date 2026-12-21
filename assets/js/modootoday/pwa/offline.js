// Offline reading (modootoday.pwa): lists kept pages on layout pages/offline and toggles saving the current page
// from the page-actions menu (data-mt-offline-act). Titles and labels are inserted as text, never as markup.
const SKIP = /(\.md|\.jsonl|\/llms[^/]*\.txt|\/[^/]*\.xml|\/\.well-known\/.*|\/robots\.txt|\.webmanifest|\/sw\.js)$/;
const MEDIA = /\.(png|jpe?g|gif|webp|avif|svg|ico|woff2?|ttf|otf)$/;
const STATIC = new Set(["link", "script", "css", "img", "font"]);
const ok = (r) => r && r.ok && !r.redirected;
const pageCaches = async (cs, p) => (await cs.keys()).filter((n) => n.startsWith(p));
const waitSw = (win, ms) => new Promise((res) => {
  const t = win.setTimeout(res, ms);
  win.navigator.serviceWorker.ready.then(() => { win.clearTimeout(t); res(); }, () => { win.clearTimeout(t); res(); });
});

async function listOffline(doc, box, pages) {
  const win = doc.defaultView;
  const list = box.querySelector("ul");
  const seen = new Set();
  for (const name of await pageCaches(win.caches, pages)) {
    const cache = await win.caches.open(name);
    for (const req of await cache.keys()) {
      const url = new win.URL(req.url);
      if (!/\/$|\.html$/.test(url.pathname) || url.pathname.endsWith("/offline/") || seen.has(url.href)) continue;
      seen.add(url.href);
      const hit = await cache.match(req);
      if (!hit) continue;
      const page = new win.DOMParser().parseFromString(await hit.text(), "text/html");
      // Every item is on this site, so its " · <site name>" title suffix only repeats.
      const site = page.querySelector('meta[property="og:site_name"]')?.content;
      const title = (site && page.title.endsWith(` · ${site}`) ? page.title.slice(0, -site.length - 3) : page.title) || url.pathname;
      const a = Object.assign(doc.createElement("a"), { href: url.href, textContent: title });
      list.appendChild(doc.createElement("li")).appendChild(a);
    }
  }
  box.hidden = !list.children.length;
}

function setBtn(btn, saved) {
  const span = btn.querySelector("span") || btn;
  btn.setAttribute("aria-pressed", saved ? "true" : "false");
  span.textContent = (saved ? btn.dataset.mtOfflineRemove : btn.dataset.mtOfflineSave) || span.textContent;
}

async function cacheAssets(win, scope, scopeUrl, fallback) {
  const keys = await win.caches.keys();
  const assets = keys.find((n) => n.startsWith(`mt:${scope}:assets:`)) || fallback;
  const media = keys.includes(`mt:${scope}:media`) ? `mt:${scope}:media` : fallback;
  const seen = new Set();
  for (const e of win.performance?.getEntriesByType?.("resource") || []) {
    const raw = e?.name;
    if (!raw || seen.has(raw) || !raw.startsWith(scopeUrl) || (e.initiatorType && !STATIC.has(e.initiatorType))) continue;
    let url;
    try { url = new win.URL(raw); } catch { continue; }
    if (url.origin !== win.location.origin || SKIP.test(url.pathname)) continue;
    seen.add(raw);
    const isAsset = url.pathname.startsWith(`${scope}assets/css/modootoday`) || url.pathname.startsWith(`${scope}assets/js/modootoday`);
    const target = isAsset ? assets : MEDIA.test(url.pathname) ? media : fallback;
    await win.fetch(raw).then(async (r) => ok(r) && (await win.caches.open(target)).put(raw, r)).catch(() => {});
  }
}

async function initSave(doc, btn, link, pages) {
  const win = doc.defaultView;
  const scope = link.dataset.mtScope;
  const scopeUrl = new win.URL(scope, win.location.href).href;
  const pageUrl = win.location.href.split("#")[0];
  if (!win.navigator?.serviceWorker || typeof win.fetch !== "function" || !pageUrl.startsWith(scopeUrl)) return;
  const live = Object.assign(doc.createElement("span"), { className: "mt-sr-only" });
  live.setAttribute("role", "status");
  live.setAttribute("aria-live", "polite");
  doc.body?.append(live);
  let saved = false;
  for (const name of await pageCaches(win.caches, pages)) {
    if (await (await win.caches.open(name)).match(pageUrl)) {
      saved = true;
      break;
    }
  }
  setBtn(btn, saved);
  btn.parentElement.hidden = false;
  btn.addEventListener("click", async () => {
    btn.disabled = true;
    try {
      let names = await pageCaches(win.caches, pages);
      if (saved) {
        for (const n of names) await (await win.caches.open(n)).delete(pageUrl);
        saved = false;
        setBtn(btn, false);
        live.textContent = btn.dataset.mtOfflineRemoved || "";
      } else {
        if (!names.length) {
          await waitSw(win, 2000);
          names = await pageCaches(win.caches, pages);
        }
        if (!names.length) return;
        const target = names[0];
        const res = await win.fetch(pageUrl).catch(() => null);
        if (ok(res)) {
          await (await win.caches.open(target)).put(pageUrl, res);
          await cacheAssets(win, scope, scopeUrl, target);
          saved = true;
          setBtn(btn, true);
          live.textContent = btn.dataset.mtOfflineSaved || "";
        }
      }
    } finally {
      btn.disabled = false;
    }
  });
}

export async function init(root) {
  const doc = root.ownerDocument || root;
  const link = doc.querySelector("link[rel=manifest][data-mt-scope]");
  if (!link || !doc.defaultView.caches) return;
  const pages = "mt:" + link.dataset.mtScope + ":pages:";
  const box = root.querySelector("[data-mt-offline]");
  if (box) await listOffline(doc, box, pages);
  const btn = root.querySelector("[data-mt-offline-act]");
  if (btn) await initSave(doc, btn, link, pages);
}

init(document);
