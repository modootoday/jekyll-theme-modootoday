// Opt-in BYO Web Push UI (c: push, adr:modootoday/20261222223502).
// Zero network calls and zero permission prompts on load; Notification.requestPermission runs only on click.
function b64UrlToBytes(input) {
  const pad = "=".repeat((4 - (input.length % 4)) % 4);
  const raw = atob((input + pad).replace(/-/g, "+").replace(/_/g, "/"));
  const out = new Uint8Array(raw.length);
  for (let i = 0; i < raw.length; i++) {
    out[i] = raw.charCodeAt(i);
  }
  return out;
}

export async function init(root) {
  const doc = root.ownerDocument || root;
  const win = doc.defaultView;
  const buttons = [...root.querySelectorAll("button.mt-push")];
  if (!buttons.length) return;
  const link = doc.querySelector("link[rel=manifest][data-mt-push-key][data-mt-push-sub]");
  const sw = win.navigator && win.navigator.serviceWorker;
  if (!link || !sw || !("Notification" in win) || !("PushManager" in win)) return;

  const key = link.dataset.mtPushKey;
  const subUrl = link.dataset.mtPushSub;
  const unsubUrl = link.dataset.mtPushUnsub || "";
  const scope = link.dataset.mtScope || "/";
  if (!key || !subUrl) return;

  let reg;
  try {
    reg = await sw.ready;
  } catch {
    return;
  }
  if (!reg || !reg.pushManager) return;

  const setStatus = (btn, text) => {
    const el = btn.parentElement && btn.parentElement.querySelector(".mt-push-status");
    if (!el) return;
    el.textContent = text || "";
    el.hidden = !text;
  };

  const render = (btn, sub, denied) => {
    const hint = btn.parentElement && btn.parentElement.querySelector(".mt-push-hint");
    if (hint) hint.hidden = true;
    btn.hidden = false;
    if (denied) {
      btn.disabled = true;
      btn.setAttribute("aria-pressed", "false");
      btn.textContent = btn.dataset.enable;
      setStatus(btn, btn.dataset.denied);
      return;
    }
    btn.disabled = false;
    btn.setAttribute("aria-pressed", sub ? "true" : "false");
    btn.textContent = sub ? btn.dataset.disable : btn.dataset.enable;
  };

  let current = await reg.pushManager.getSubscription().catch(() => null);
  const denied = win.Notification.permission === "denied";
  buttons.forEach((btn) => render(btn, current, denied));

  for (const btn of buttons) {
    btn.addEventListener("click", async () => {
      if (btn.disabled) return;
      buttons.forEach((b) => { b.disabled = true; });
      try {
        if (current) {
          // Unsubscribe locally first so pushes stop immediately even if the backend request fails.
          const endpoint = current.endpoint;
          await current.unsubscribe();
          current = null;
          const res = await win.fetch(unsubUrl || subUrl, {
            method: unsubUrl ? "POST" : "DELETE",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({ endpoint }),
          });
          if (!res.ok) throw new Error("unsubscribe");
          buttons.forEach((b) => render(b, null, false));
          setStatus(btn, btn.dataset.disabled);
        } else {
          const perm = await win.Notification.requestPermission();
          if (perm !== "granted") {
            buttons.forEach((b) => render(b, null, perm === "denied"));
            return;
          }
          const sub = await reg.pushManager.subscribe({
            userVisibleOnly: true,
            applicationServerKey: b64UrlToBytes(key),
          });
          let res;
          try {
            res = await win.fetch(subUrl, {
              method: "POST",
              headers: { "Content-Type": "application/json" },
              body: JSON.stringify({ subscription: sub.toJSON(), lang: doc.documentElement.lang || "", scope }),
            });
          } catch (err) {
            await sub.unsubscribe().catch(() => {});
            throw err;
          }
          if (!res.ok) {
            await sub.unsubscribe().catch(() => {});
            throw new Error("subscribe");
          }
          current = sub;
          buttons.forEach((b) => render(b, sub, false));
          setStatus(btn, btn.dataset.enabled);
        }
      } catch {
        buttons.forEach((b) => render(b, current, win.Notification.permission === "denied"));
        setStatus(btn, btn.dataset.error);
      }
    });
  }
}

init(document);
