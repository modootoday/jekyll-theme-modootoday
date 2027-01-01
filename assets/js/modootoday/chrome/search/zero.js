// Opt-in cookieless zero-result search query reporter (adr:modootoday/20270101070004).
// Lazily imported by chrome/search.js only when data-zero-endpoint is configured.

const CTRL_OR_WS = /[\x00-\x1f\x7f\s\\]/;

export function safeZeroEndpoint(raw) {
  if (typeof raw !== "string" || !raw || CTRL_OR_WS.test(raw)) { return ""; }
  if (raw.startsWith("/")) {
    if (raw.startsWith("//")) { return ""; }
    const path = raw.split(/[?#]/, 2)[0];
    let decoded;
    try { decoded = decodeURIComponent(path); } catch { return ""; }
    return decoded.includes("\\") || decoded.split("/").includes("..") ? "" : raw;
  }
  try {
    const u = new URL(raw);
    const hasAt = /^https:\/\/[^/?#]*@/.test(raw);
    return u.protocol === "https:" && u.hostname && !hasAt && !u.username && !u.password ? raw : "";
  } catch {
    return "";
  }
}

export function createZeroReporter(win, rawEndpoint, delayMs = 600) {
  const url = safeZeroEndpoint(rawEndpoint);
  const seen = new Set();
  let timer = 0;

  const cancel = () => {
    if (timer) {
      win?.clearTimeout?.(timer);
      timer = 0;
    }
  };

  const report = (query) => {
    const q = typeof query === "string" ? query : "";
    if (!url || !win?.fetch || q.length < 2 || seen.has(q) || seen.size >= 32) { return; }
    cancel();
    timer = win.setTimeout(() => {
      timer = 0;
      if (seen.size >= 32 || seen.has(q)) { return; }
      seen.add(q);
      win.fetch(url, {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ query: q.slice(0, 80) }),
        credentials: "omit",
        keepalive: true,
      }).catch(() => {});
    }, delayMs);
  };

  return { url, report, cancel };
}
