---
id: adr:modootoday/20261222223502
title: Opt-in BYO Web Push notifications via conditional service worker import
status: active
created: 2026-12-22T22:35:02Z
updated: 2026-12-22T23:35:00Z
rel:
  governs: [assets/js/modootoday/pwa/push.js, assets/js/modootoday/pwa/push-worker.js, _includes/modootoday/pwa/sw.js, _includes/modootoday/pwa/head.html, _includes/modootoday/pwa/push.html, _sass/modootoday/components/section/showcase/_push.scss, assets/css/modootoday/showcase/push.scss, lib/modootoday/check/config/keys/serving/pwa_push.rb, lib/modootoday/check/config/keys/serving/pwa.rb, lib/modootoday/check/build/pwa/worker.rb, lib/modootoday/check/page/component_rules.rb]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261220181502, adr:modootoday/20261222021004]
---

# Opt-in BYO Web Push notifications via conditional service worker import

## Context

Static sites cannot store push subscriptions or sign Web Push payloads on their own, so the theme ships server-free update channels (Atom feeds, GitHub release notifications, `c: subscribe`, release banners, and app update toasts). Some site operators run their own lightweight push endpoint (for example on a serverless worker) and want an opt-in, privacy-preserving Web Push UI matching the BYO model already used by `c: subscribe` and `modootoday.comments`.

## Decision

1. Add opt-in `modootoday.pwa.push` configuration under `modootoday.pwa`:
   - `vapid_public_key`: required base64url-encoded uncompressed P-256 public key (65 bytes starting with `0x04`).
   - `subscribe_url`: required `https://` endpoint (no userinfo) or same-origin `/...` path.
   - `unsubscribe_url`: optional `https://` endpoint (no userinfo) or same-origin `/...` path.
2. Add opt-in `c: push` section component (`_includes/modootoday/pwa/push.html`, dispatched from `markdown/sections.html` to stay within the directory cap on `_includes/modootoday/markdown/c/`).
3. Keep `assets/js/modootoday/pwa/worker.js` untouched and zero-cost when push is disabled:
   - Ship `push` and `notificationclick` listeners in a separate classic worker script `assets/js/modootoday/pwa/push-worker.js`.
   - Emit `self.MT_PWA.push` and a second `importScripts(...)` in `_includes/modootoday/pwa/sw.js` only when `pwa.enabled == true` and both `vapid_public_key` and `subscribe_url` are set.
   - Emit `data-mt-push-*` attributes on `<link rel="manifest">` in `_includes/modootoday/pwa/head.html` under the same condition so existing PWA output stays byte-identical when push is off.
4. Enforce strict privacy and permission behavior in `assets/js/modootoday/pwa/push.js`:
   - Zero network requests and zero permission prompts on page load (reads local `pushManager.getSubscription()` state only).
   - `Notification.requestPermission()` runs strictly inside the click handler of `button.mt-push`.
   - If the POST to `subscribe_url` fails or returns non-2xx, immediately roll back with `sub.unsubscribe()` and report status via `role="status"` live region.
   - Strict CSP and Trusted Types clean (`textContent` only, zero inline scripts, zero raw HTML sinks).
5. Enforce security invariants in checker and worker:
   - `lib/modootoday/check/config/keys/serving/pwa_push.rb` decodes `vapid_public_key` via stdlib `Base64.urlsafe_decode64`, explicitly rejecting 32-byte values that resemble a VAPID private key, and requiring 65 bytes beginning with `0x04`.
   - `push-worker.js` validates `icon` and `notificationclick` URLs against `self.location.origin`, and constrains notification target URLs to `C.scope` (falling back to `C.scope`).

## Consequences

- Sites that do not enable `modootoday.pwa.push` emit byte-identical `sw.js`, manifest links, and zero extra JS or CSS.
- Operators with a BYO push service gain a standards-based W3C Push API flow with fail-safe validation against accidental private key commits and cross-origin notification redirects.
