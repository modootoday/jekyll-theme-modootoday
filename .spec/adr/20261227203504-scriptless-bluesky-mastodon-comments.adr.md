---
id: adr:modootoday/20261227203504
title: Scriptless click-to-load Bluesky and Mastodon comment facade
status: active
created: 2026-12-27T20:35:00Z
updated: 2026-12-27T20:45:00Z
rel:
  governs: [lib/modootoday/check/config/keys/pages/comments.rb, _includes/modootoday/blog/comments.html, assets/js/modootoday/blog/social-comments.js, _includes/modootoday/assets/registry.html, _sass/modootoday/content/_comment-facade.scss]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions]
---

# Scriptless click-to-load Bluesky and Mastodon comment facade

## Context

`modootoday.comments` currently supports only `giscus`, which appends an external `<script src="https://giscus.app/client.js">` on click. Under strict CSP and `require-trusted-types-for 'script'`, sites need a comment option that loads zero third-party scripts and fetches public JSON replies only after explicit user interaction.

## Decision

1. Extend `lib/modootoday/check/config/keys/pages/comments.rb` (`<= 150L`) while keeping `giscus` as the default when `repo:` is set:
   - Support `provider: "bluesky"` (optional `bluesky_handle:` and per-page `comments_url:` / `bluesky_uri:`).
   - Support `provider: "mastodon"` (optional `mastodon_host:` and per-page `comments_url:` / `mastodon_url:`).
   - Enforce HTTPS-only host/URL validation without userinfo or control characters.
2. Update `_includes/modootoday/blog/comments.html` to emit a click-to-load `<section class="mt-comments">` carrying `data-mt-social-comments`, `data-provider`, `data-source-url`, localized notice/button/empty/error/reply labels, and a direct reply link with zero external `<script>` tags.
3. Add `assets/js/modootoday/blog/social-comments.js` (`<= 150L`, registered in `_includes/modootoday/assets/registry.html`):
   - Zero network requests on page load.
   - On click, converts Bluesky `at://` or `https://bsky.app/profile/.../post/...` URLs to `public.api.bsky.app` `getPostThread`, and Mastodon `https://<host>/@<user>/<id>` URLs to `/api/v1/statuses/<id>/context`.
   - Applies an `AbortController` timeout, response byte cap, and 50-reply limit.
   - Renders replies strictly via `createElement` and `textContent` (linear tag-stripping for Mastodon HTML content, zero `innerHTML`/`outerHTML`, zero inline styles, zero dynamic `<script>`).

## Consequences

- Strict CSP and Trusted Types sites gain decentralized Bluesky and Mastodon comments with zero third-party script execution and zero tracking on load.
