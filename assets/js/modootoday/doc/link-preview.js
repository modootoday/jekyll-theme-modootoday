// Opt-in internal link preview popover (modootoday.link_preview, adr:modootoday/20261225233503).
// Reuses search.json lazily; native popover="manual"; zero innerHTML or inline style mutations.
const MAX_EXCERPT = 180;

export function normalizePath(raw) {
  if (typeof raw !== "string" || !raw) { return ""; }
  const clean = raw.split("#")[0].split("?")[0];
  if (!clean) { return "/"; }
  const withSlash = clean.startsWith("/") ? clean : `/${clean}`;
  return withSlash.length > 1 && withSlash.endsWith("/") ? withSlash.slice(0, -1) : withSlash;
}

export function internalTarget(link, origin) {
  if (!link) { return null; }
  const href = link.getAttribute("href") || "";
  if (!href || href.startsWith("#")) { return null; }
  let url;
  try { url = new URL(href, origin); } catch { return null; }
  if (url.origin !== origin || (url.protocol !== "https:" && url.protocol !== "http:")) { return null; }
  return normalizePath(url.pathname);
}

export function excerptOf(item) {
  const raw = String(item?.description || item?.d || item?.text || item?.c || "").replace(/\s+/g, " ").trim();
  if (raw.length <= MAX_EXCERPT) { return raw; }
  return `${raw.slice(0, MAX_EXCERPT - 1).trimEnd()}…`;
}

export function indexFromPayload(payload) {
  const list = Array.isArray(payload) ? payload : (Array.isArray(payload?.pages) ? payload.pages : []);
  const map = new Map();
  list.forEach((item) => {
    const key = normalizePath(item?.url || item?.u || "");
    if (key && !map.has(key)) { map.set(key, item); }
  });
  return map;
}

export function init(root) {
  const doc = root.ownerDocument || root, win = doc.defaultView;
  if (!win?.fetch) { return; }
  const touchOnly = typeof win.matchMedia === "function" && win.matchMedia("(hover: none)").matches;
  if (touchOnly) { return; }

  const origin = win.location?.origin || "";
  const caches = new Map();
  const loadIndex = (rawUrl) => {
    let url;
    try { url = new URL(rawUrl || "/search.json", origin); } catch { return Promise.resolve(new Map()); }
    if (url.origin !== origin) { return Promise.resolve(new Map()); }
    const key = url.href;
    if (!caches.has(key)) {
      const p = win.fetch(key, { credentials: "same-origin" })
        .then((r) => (r.ok ? r.json() : []))
        .then(indexFromPayload)
        .catch(() => new Map());
      caches.set(key, p);
    }
    return caches.get(key);
  };

  root.querySelectorAll("article[data-mt-link-preview]").forEach((article) => {
    if (article.dataset.mtLinkPreviewReady) { return; }
    article.dataset.mtLinkPreviewReady = "1";
    const card = doc.createElement("aside");
    card.className = "mt-link-preview";
    card.setAttribute("popover", "manual");
    card.setAttribute("role", "status");
    card.setAttribute("aria-live", "polite");
    card.hidden = true;
    const sectionEl = doc.createElement("p");
    sectionEl.className = "mt-link-preview-section";
    const titleEl = doc.createElement("p");
    titleEl.className = "mt-link-preview-title";
    const excerptEl = doc.createElement("p");
    excerptEl.className = "mt-link-preview-excerpt";
    card.append(sectionEl, titleEl, excerptEl);
    article.append(card);

    let activeLink = null, token = 0;
    const hide = () => {
      token += 1;
      activeLink = null;
      card.hidden = true;
      if (typeof card.hidePopover === "function") { try { card.hidePopover(); } catch { /* noop */ } }
    };
    const show = (entry) => {
      const section = String(entry.section || entry.s || entry.category || "").trim();
      sectionEl.textContent = section;
      sectionEl.hidden = !section;
      titleEl.textContent = String(entry.title || entry.t || entry.url || entry.u || "");
      const ex = excerptOf(entry);
      excerptEl.textContent = ex;
      excerptEl.hidden = !ex;
      card.hidden = false;
      if (typeof card.showPopover === "function") { try { card.showPopover(); } catch { /* noop */ } }
    };
    const previewLink = (el) => {
      const link = el?.closest?.("a[href]");
      if (!link || !article.contains(link)) { return; }
      const target = internalTarget(link, origin);
      if (!target || target === normalizePath(win.location?.pathname || "")) { return; }
      activeLink = link;
      const myToken = ++token;
      const idxUrl = article.dataset.mtSearchUrl || "/search.json";
      loadIndex(idxUrl).then((map) => {
        if (myToken !== token || activeLink !== link) { return; }
        const entry = map.get(target);
        if (entry) { show(entry); } else { hide(); }
      });
    };

    article.addEventListener("mouseover", (e) => previewLink(e.target));
    article.addEventListener("focusin", (e) => previewLink(e.target));
    article.addEventListener("mouseout", (e) => {
      if (activeLink && !activeLink.contains(e.relatedTarget)) { hide(); }
    });
    article.addEventListener("focusout", (e) => {
      if (activeLink && !activeLink.contains(e.relatedTarget)) { hide(); }
    });
    doc.addEventListener("keydown", (e) => {
      if (e.key === "Escape" && activeLink) { hide(); }
    });
  });
}

init(document);
