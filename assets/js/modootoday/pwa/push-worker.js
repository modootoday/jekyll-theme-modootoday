// Opt-in Web Push service worker handlers (adr:modootoday/20261222223502).
// Imported by the site's sw.js only when modootoday.pwa.push is configured.
((sw) => {
  const C = sw.MT_PWA || {};
  const P = C.push || {};
  const scope = C.scope || "/";

  const safeScopeUrl = (raw) => {
    try {
      const u = new URL(raw || scope, sw.location.origin);
      if (u.origin === sw.location.origin && u.pathname.startsWith(scope)) {
        return u.href;
      }
    } catch {}
    return new URL(scope, sw.location.origin).href;
  };

  const safeIcon = (raw) => {
    const fallback = P.icon ? new URL(P.icon, sw.location.origin).href : undefined;
    if (!raw) return fallback;
    try {
      const u = new URL(raw, sw.location.origin);
      if (u.origin === sw.location.origin) return u.href;
    } catch {}
    return fallback;
  };

  sw.addEventListener("push", (e) => {
    let data = {};
    if (e.data) {
      try {
        const parsed = e.data.json();
        data = parsed && typeof parsed === "object" && !Array.isArray(parsed) ? parsed : {};
      } catch {
        data = { body: e.data.text() };
      }
    }
    const title = typeof data.title === "string" && data.title.trim() ? data.title : (P.title || sw.location.hostname || "Notification");
    const opts = {
      body: typeof data.body === "string" ? data.body : "",
      tag: typeof data.tag === "string" ? data.tag : undefined,
      icon: safeIcon(data.icon),
      data: { url: safeScopeUrl(data.url) },
    };
    e.waitUntil(sw.registration.showNotification(title, opts));
  });

  sw.addEventListener("notificationclick", (e) => {
    e.notification.close();
    const target = safeScopeUrl(e.notification.data && e.notification.data.url);
    e.waitUntil((async () => {
      const list = await sw.clients.matchAll({ type: "window", includeUncontrolled: true });
      for (const client of list) {
        if (client.url === target && "focus" in client) {
          return client.focus();
        }
      }
      if (sw.clients.openWindow) {
        return sw.clients.openWindow(target);
      }
    })());
  });
})(self);
