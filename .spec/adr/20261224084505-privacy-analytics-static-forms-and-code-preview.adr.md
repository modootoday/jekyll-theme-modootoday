---
id: adr:modootoday/20261224084505
title: Opt-in cookieless analytics, form endpoint validation, and sandboxed code preview
status: active
created: 2026-12-24T08:45:05Z
updated: 2026-12-24T08:45:05Z
rel:
  governs: [lib/modootoday/check/config/keys, _includes/modootoday/head-meta.html, assets/js/modootoday/content, _includes/modootoday/assets/registry.html]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/technical-standards, adr:modootoday/20261221163514, adr:modootoday/20261222021004]
---

# Opt-in cookieless analytics, form endpoint validation, and sandboxed code preview

## Context

Site operators frequently ask for three lightweight opt-in capabilities without compromising privacy, strict CSP, or static security guarantees: cookieless privacy-respecting analytics, checker validation of third-party static form endpoints (`c: subscribe` and `contact` forms), and live click-to-load HTML/CSS/JS code previews in documentation.

`lib/modootoday/check/config/keys/pages/` is at 11/12 files, so any new config key belongs in an existing key file or a new context subdirectory under `lib/modootoday/check/config/keys/`. `assets/js/modootoday/content/` is at 3/12 files (plenty of room for `code-preview.js`).

## Decision

1. **Opt-in cookieless analytics (`modootoday.analytics`)**:
   - Off by default: zero cookies, zero tracking scripts, and zero third-party requests when unset.
   - Supported providers: `plausible` (`domain`, optional self-hosted `src`, `integrity`), `umami` (`website_id`, `src`, `integrity`), and `cloudflare` (`token`, optional `src`, `integrity`).
   - Emit `<script defer>` tags with `crossorigin="anonymous"` and validated SRI `integrity` on external scripts (`lib/modootoday/check/build/third_party.rb`), using `data-*` attributes only (zero inline scripts or handlers).
   - Checker rejects invalid provider names, non-`https://` custom `src` URLs, missing required provider keys, and missing `integrity` when strict third-party rules apply; document exact CSP `script-src` and `connect-src` allowances per provider.
2. **Static form HTTPS endpoint validation (`c: subscribe` and `contact` layout)**:
   - Require `action:` / endpoint URLs to use `https://` with a valid host and no embedded userinfo (`user:pass@`), rejecting `http://`, `javascript:`, `data:`, and control characters in `modootoday-check`.
   - Document recommended CORS and rate-limiting / bot-protection hygiene for BYO form backends without bundling any proprietary form service.
3. **Click-to-load sandboxed `code-preview.js` facade (`assets/js/modootoday/content/code-preview.js`, `<= 150` lines)**:
   - Zero `<iframe>` elements and zero network requests on initial page load.
   - On explicit reader click, creates an `<iframe sandbox="allow-scripts">` (never combining `allow-same-origin` with `allow-scripts`) using `srcdoc` (or CSP-compatible Blob URL where `frame-src blob:` is configured; document CSP impact explicitly) containing only the previewed HTML/CSS/JS snippet.
   - Strict CSP and Trusted Types clean on the host page (zero `innerHTML` on the parent document, explicit close/unload button clearing the iframe, keyboard accessible, explicit gzip cap row in `_includes/modootoday/assets/registry.html`).
   - Keeps `md-components v1` body grammar unchanged: opt-in via explicit front matter or fenced-block container convention outside plain Markdown syntax.

## Consequences

Adds privacy-first analytics, safer BYO static form validation, and interactive sandboxed code previews with zero default bytes, zero default trackers, and intact strict-CSP security boundaries.
