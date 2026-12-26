// Opt-in internal link preview popover (modootoday.link_preview, adr:modootoday/20261225233503).
// Reuses search.json lazily; hoverable popover="manual"; zero innerHTML or inline style mutations.
const MAX_EXCERPT = 180, HOVER_DELAY_MS = 120, HIDE_DELAY_MS = 120;
const INDEX_CACHE = new Map(), DOC_ESC = new WeakMap();
let cardSeq = 0;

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
  return raw.length <= MAX_EXCERPT ? raw : `${raw.slice(0, MAX_EXCERPT - 1).trimEnd()}…`;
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

function loadIndex(win, origin, rawUrl) {
  let url;
  try { url = new URL(rawUrl || "/search.json", origin); } catch { return Promise.resolve(new Map()); }
  if (url.origin !== origin) { return Promise.resolve(new Map()); }
  const key = url.href;
  if (!INDEX_CACHE.has(key)) {
    INDEX_CACHE.set(key, win.fetch(key, { credentials: "same-origin" })
      .then((r) => (r.ok ? r.json() : [])).then(indexFromPayload).catch(() => new Map()));
  }
  return INDEX_CACHE.get(key);
}

export function init(root) {
  const doc = root.ownerDocument || root, win = doc.defaultView;
  if (!win?.fetch || (typeof win.matchMedia === "function" && win.matchMedia("(hover: none)").matches)) { return; }
  const origin = win.location?.origin || "";
  if (!DOC_ESC.has(doc)) {
    const state = { hide: null };
    DOC_ESC.set(doc, state);
    doc.addEventListener("keydown", (e) => { if (e.key === "Escape") { state.hide?.(); } });
  }
  const escState = DOC_ESC.get(doc);

  root.querySelectorAll("article[data-mt-link-preview]").forEach((article) => {
    if (article.dataset.mtLinkPreviewReady) { return; }
    article.dataset.mtLinkPreviewReady = "1";
    const card = doc.createElement("aside");
    card.id = `mt-link-preview-${++cardSeq}`;
    card.className = "mt-link-preview";
    card.setAttribute("popover", "manual");
    card.setAttribute("role", "status");
    card.setAttribute("aria-live", "polite");
    card.hidden = true;
    const sectionEl = doc.createElement("p"); sectionEl.className = "mt-link-preview-section";
    const titleEl = doc.createElement("p"); titleEl.className = "mt-link-preview-title";
    const excerptEl = doc.createElement("p"); excerptEl.className = "mt-link-preview-excerpt";
    card.append(sectionEl, titleEl, excerptEl);
    article.append(card);

    let activeLink = null, token = 0, showTimer = null, hideTimer = null;
    const clearTimers = () => {
      if (showTimer != null) { win.clearTimeout?.(showTimer); showTimer = null; }
      if (hideTimer != null) { win.clearTimeout?.(hideTimer); hideTimer = null; }
    };
    const hide = () => {
      clearTimers(); token += 1;
      if (activeLink) { activeLink.removeAttribute("aria-describedby"); activeLink = null; }
      card.hidden = true;
      if (typeof card.hidePopover === "function") { try { card.hidePopover(); } catch { /* noop */ } }
    };
    const scheduleHide = () => {
      if (hideTimer != null) { win.clearTimeout?.(hideTimer); }
      hideTimer = win.setTimeout ? win.setTimeout(hide, HIDE_DELAY_MS) : (hide(), null);
    };
    const show = (link, entry) => {
      const section = String(entry.section || entry.s || entry.category || "").trim();
      sectionEl.textContent = section; sectionEl.hidden = !section;
      titleEl.textContent = String(entry.title || entry.t || entry.url || entry.u || "");
      const ex = excerptOf(entry);
      excerptEl.textContent = ex; excerptEl.hidden = !ex;
      link.setAttribute("aria-describedby", card.id);
      card.hidden = false;
      escState.hide = hide;
      if (typeof card.showPopover === "function") { try { card.showPopover(); } catch { /* noop */ } }
    };
    const previewLink = (el, immediate) => {
      const link = el?.closest?.("a[href]");
      if (!link || !article.contains(link)) { return; }
      const target = internalTarget(link, origin);
      if (!target || target === normalizePath(win.location?.pathname || "")) { return; }
      clearTimers();
      if (activeLink && activeLink !== link) { activeLink.removeAttribute("aria-describedby"); }
      activeLink = link;
      const myToken = ++token;
      const run = () => loadIndex(win, origin, article.dataset.mtSearchUrl || "/search.json").then((map) => {
        if (myToken !== token || activeLink !== link) { return; }
        const entry = map.get(target);
        if (entry) { show(link, entry); } else { hide(); }
      });
      if (immediate || !win.setTimeout) { run(); } else { showTimer = win.setTimeout(run, HOVER_DELAY_MS); }
    };

    card.addEventListener("pointerenter", () => { if (hideTimer != null) { win.clearTimeout?.(hideTimer); hideTimer = null; } });
    card.addEventListener("pointerleave", scheduleHide);
    article.addEventListener("mouseover", (e) => previewLink(e.target, false));
    article.addEventListener("focusin", (e) => previewLink(e.target, true));
    article.addEventListener("mouseout", (e) => { if (activeLink && !activeLink.contains(e.relatedTarget) && !card.contains(e.relatedTarget)) { scheduleHide(); } });
    article.addEventListener("focusout", (e) => { if (activeLink && !activeLink.contains(e.relatedTarget) && !card.contains(e.relatedTarget)) { scheduleHide(); } });
  });
}

init(document);
