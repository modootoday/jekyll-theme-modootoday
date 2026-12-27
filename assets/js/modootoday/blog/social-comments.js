// Scriptless click-to-load Bluesky/Mastodon comment facade (zero network on load, textContent-only DOM).
const TIMEOUT_MS = 8000, MAX_BYTES = 262144, MAX_REPLIES = 50;
const BSKY_API = "https://public.api.bsky.app/xrpc/app.bsky.feed.getPostThread";
const CTRL_RE = /[\x00-\x1f\x7f\s]/, LABEL_RE = /^[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?$/;
const AT_RE = /^at:\/\/([A-Za-z0-9._:%-]+)\/app\.bsky\.feed\.post\/([A-Za-z0-9_-]+)$/;
const BSKY_PATH_RE = /^\/profile\/([A-Za-z0-9._:%-]+)\/post\/([A-Za-z0-9_-]+)\/?$/;
const MASTO_PATH_RE = /^\/@[A-Za-z0-9._-]+\/([0-9]+)\/?$/;
const ENTITIES = { amp: "&", lt: "<", gt: ">", quot: '"', apos: "'", nbsp: " " };

function isValidHost(host) {
  if (typeof host !== "string" || !host || host.length > 253 || CTRL_RE.test(host) || /[:[\]]/.test(host)) return false;
  const parts = host.split(".");
  return parts.length >= 2 && !/^[0-9]+$/.test(parts[parts.length - 1]) && parts.every((p) => LABEL_RE.test(p));
}
function parseHttps(raw) {
  if (typeof raw !== "string" || !raw || CTRL_RE.test(raw)) return null;
  try {
    const u = new URL(raw);
    return u.protocol === "https:" && !u.username && !u.password && !u.port && isValidHost(u.hostname) ? u : null;
  } catch { return null; }
}
export function toApiUrl(provider, raw) {
  if (typeof raw !== "string" || !raw || CTRL_RE.test(raw)) return null;
  if (provider === "bluesky") {
    const at = AT_RE.exec(raw);
    if (at && (at[1].startsWith("did:") || isValidHost(at[1]))) return `${BSKY_API}?uri=${encodeURIComponent(raw)}&depth=3`;
    const u = parseHttps(raw), m = u && u.hostname === "bsky.app" ? BSKY_PATH_RE.exec(u.pathname) : null;
    if (!m || (!m[1].startsWith("did:") && !isValidHost(m[1]))) return null;
    return `${BSKY_API}?uri=${encodeURIComponent(`at://${m[1]}/app.bsky.feed.post/${m[2]}`)}&depth=3`;
  }
  if (provider === "mastodon") {
    const u = parseHttps(raw), m = u ? MASTO_PATH_RE.exec(u.pathname) : null;
    return m ? `https://${u.hostname}/api/v1/statuses/${m[1]}/context` : null;
  }
  return null;
}
function decodeEntities(str) {
  return str.replace(/&(#x[0-9a-fA-F]{1,6}|#[0-9]{1,7}|[a-z]{2,5});/gi, (full, body) => {
    const low = body.toLowerCase();
    if (Object.hasOwn(ENTITIES, low)) return ENTITIES[low];
    if (low[0] !== "#") return full;
    const cp = low[1] === "x" ? parseInt(low.slice(2), 16) : parseInt(low.slice(1), 10);
    return Number.isInteger(cp) && cp >= 0 && cp <= 0x10ffff && (cp < 0xd800 || cp > 0xdfff) ? String.fromCodePoint(cp) : full;
  });
}
export function stripHtml(html) {
  let out = "", tag = "", inTag = false, quote = "";
  for (let i = 0; i < html.length; i++) {
    const ch = html[i];
    if (inTag) {
      if (quote) { if (ch === quote) quote = ""; }
      else if (ch === '"' || ch === "'") quote = ch;
      else if (ch === ">") {
        if (/^(?:br|p|div|li)$/.test(tag.trim().replace(/^\/+/, "").split(/\s/)[0].toLowerCase())) out += "\n";
        inTag = false; tag = "";
      } else tag += ch;
    } else if (ch === "<") { inTag = true; tag = ""; } else out += ch;
  }
  return decodeEntities(out).replace(/\n{3,}/g, "\n\n").trim();
}
async function readCapped(res) {
  const len = res.headers && typeof res.headers.get === "function" ? Number(res.headers.get("content-length")) : 0;
  if (Number.isFinite(len) && len > MAX_BYTES) throw new Error("size");
  if (res.body && typeof res.body.getReader === "function") {
    const reader = res.body.getReader(), chunks = [];
    let total = 0, off = 0;
    for (;;) {
      const { done, value } = await reader.read();
      if (done) break;
      if ((total += value.byteLength) > MAX_BYTES) { await reader.cancel(); throw new Error("size"); }
      chunks.push(value);
    }
    const buf = new Uint8Array(total);
    for (const c of chunks) { buf.set(c, off); off += c.byteLength; }
    return new TextDecoder().decode(buf);
  }
  const text = await res.text();
  if (new TextEncoder().encode(text).byteLength > MAX_BYTES) throw new Error("size");
  return text;
}
async function fetchJson(fetchFn, url, win) {
  const ctrl = new ((win && win.AbortController) || AbortController)(), timer = setTimeout(() => ctrl.abort(), TIMEOUT_MS);
  try {
    const res = await fetchFn(url, { signal: ctrl.signal, headers: { Accept: "application/json" }, credentials: "omit", redirect: "error", referrerPolicy: "no-referrer" });
    if (!res || !res.ok) throw new Error("http");
    return JSON.parse(await readCapped(res));
  } finally { clearTimeout(timer); }
}
function bskyReplies(node, depth, out) {
  if (!node || !Array.isArray(node.replies) || out.length >= MAX_REPLIES || depth > 3) return;
  for (const child of node.replies) {
    if (out.length >= MAX_REPLIES) break;
    const p = child && child.post, rec = p && p.record;
    if (p && rec && typeof rec.text === "string") {
      const handle = p.author && typeof p.author.handle === "string" ? p.author.handle : "";
      const at = typeof p.uri === "string" ? AT_RE.exec(p.uri) : null;
      const url = at && handle && isValidHost(handle) ? `https://bsky.app/profile/${handle}/post/${at[2]}` : "";
      out.push({ author: (p.author && p.author.displayName) || handle || "Unknown", handle: handle ? `@${handle}` : "", date: rec.createdAt || p.indexedAt || "", text: rec.text, url, depth });
    }
    bskyReplies(child, depth + 1, out);
  }
}
function parseReplies(provider, data) {
  if (provider === "bluesky") { const out = []; bskyReplies(data && data.thread, 0, out); return out; }
  const items = data && Array.isArray(data.descendants) ? data.descendants.slice(0, MAX_REPLIES) : [];
  return items.map((it) => {
    const acc = (it && it.account) || {}, acct = typeof acc.acct === "string" ? acc.acct : "", u = parseHttps(it && it.url);
    return { author: acc.display_name || acct || "Unknown", handle: acct ? `@${acct}` : "", date: (it && it.created_at) || "", text: stripHtml(String((it && it.content) || "")), url: u ? u.href : "", depth: 0 };
  });
}
function el(doc, tag, cls, text) {
  const n = doc.createElement(tag); if (cls) n.className = cls; if (text !== undefined) n.textContent = text; return n;
}
function showStatus(doc, mount, text, isError) {
  mount.querySelectorAll(".mt-comments-status").forEach((n) => n.remove());
  const p = el(doc, "p", "mt-comments-status", text); if (isError) p.setAttribute("role", "alert"); mount.appendChild(p);
}
function renderReplies(doc, mount, replies, sec) {
  mount.querySelectorAll(".mt-comments-status, .mt-social-replies").forEach((n) => n.remove());
  if (!replies.length) return showStatus(doc, mount, sec.dataset.labelEmpty || "No replies yet.", false);
  const ol = el(doc, "ol", "mt-social-replies");
  for (const r of replies) {
    const li = el(doc, "li", "mt-social-reply"), head = el(doc, "header", "mt-social-reply-meta");
    if (r.depth > 0) li.dataset.depth = String(Math.min(r.depth, 2));
    head.appendChild(el(doc, "strong", "", r.author));
    if (r.handle) head.appendChild(el(doc, "span", "", r.handle));
    if (typeof r.date === "string" && r.date) { const t = el(doc, "time", "", r.date.slice(0, 10)); t.dateTime = r.date; head.appendChild(t); }
    if (r.url) { const a = el(doc, "a", "", "Source"); a.href = r.url; a.rel = "noopener noreferrer"; head.appendChild(a); }
    li.append(head, el(doc, "p", "mt-social-reply-body", r.text)); ol.appendChild(li);
  }
  mount.appendChild(ol);
}
export function init(root) {
  const doc = root.ownerDocument || root, win = doc.defaultView;
  root.querySelectorAll("[data-mt-social-comments]").forEach((sec) => {
    const btn = sec.querySelector("[data-mt-social-load]"), mount = sec.querySelector(".mt-comments-mount");
    if (!btn || !mount) return;
    btn.hidden = false;
    btn.addEventListener("click", async () => {
      if (btn.disabled) return;
      const errText = sec.dataset.labelError || "Could not load replies.", apiUrl = toApiUrl(sec.dataset.provider || "", sec.dataset.sourceUrl || "");
      if (!apiUrl || !win || typeof win.fetch !== "function") return showStatus(doc, mount, errText, true);
      btn.disabled = true;
      try { renderReplies(doc, mount, parseReplies(sec.dataset.provider, await fetchJson(win.fetch.bind(win), apiUrl, win)), sec); mount.tabIndex = -1; mount.focus(); btn.remove(); }
      catch { showStatus(doc, mount, errText, true); btn.disabled = false; }
    });
  });
}
init(document);
