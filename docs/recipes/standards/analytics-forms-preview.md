---
nav_order: 60
title: Analytics, forms, and previews
description: Configure opt-in cookieless analytics with exact CSP headers, harden BYO static form endpoints over HTTPS, and use sandboxed click-to-load code previews.
last_modified_at: 2026-12-24T09:48:19+00:00
---
# Analytics, forms, and previews

All three capabilities stay off by default with zero cookies, zero tracking scripts, and zero iframes on initial page load.

## 1. Opt-in cookieless analytics

Set `modootoday.analytics` in `_config.yml` using one of `plausible`, `umami`, or `cloudflare`:

```yaml
modootoday:
  analytics:
    provider: plausible          # plausible | umami | cloudflare
    domain: example.org          # plausible
    src: "https://analytics.example.org/js/script.js"
    integrity: "sha384-..."      # required under strict SRI rules
```

Provider configuration and exact CSP allowances:

| Provider | Required keys | `script-src` | `connect-src` |
| --- | --- | --- | --- |
| `plausible` | `domain` (optional `src`; `integrity` required for external `https://`) | `https://plausible.io` (or custom origin) | `https://plausible.io` (or custom origin) |
| `umami` | `website_id`, `src` (`integrity` required for external `https://`) | custom origin | custom origin |
| `cloudflare` | `token` (optional `src`; `integrity` required for external `https://`) | `https://static.cloudflareinsights.com` (or custom origin) | `https://cloudflareinsights.com` (or custom origin) |

Rendered tags always use `<script defer>` with `data-*` attributes only (zero inline JavaScript). External `https://` scripts add `crossorigin="anonymous"` and require SRI `integrity`; self-hosted `/...` paths render with `relative_url` and omit `crossorigin`. `modootoday-check` rejects unknown providers, non-`https://` custom `src` URLs, missing required keys, and missing `integrity` hashes for external scripts.

## 2. Static form endpoint hygiene

`modootoday.subscribe.action`, `contact` `form.action`, and `c: subscribe` `sections[].action` URLs must use `https://` with a valid host and zero embedded credentials (`user:pass@`). `modootoday-check` rejects `http://`, `javascript:`, `data:`, and control characters.

For your BYO form backend:

1. Restrict CORS `Access-Control-Allow-Origin` to your published site origin only.
2. Enforce server-side rate limiting, payload size caps, and spam filtering (never rely on client-side checks alone).
3. Avoid storing personal data in static repository files.

## 3. Sandboxed click-to-load code preview

`assets/js/modootoday/content/code-preview.js` activates on `[data-code-preview]` containers (accepting `data-title`, `data-label-run`, `data-label-close`, and `data-code-preview-src`, or child `<template data-code-preview-src>`, `[data-code-preview-source]`, or `<pre><code>` elements). It renders zero `<iframe>` elements and triggers zero network requests until the reader clicks Run. On click, it mounts an `<iframe sandbox="allow-scripts">` (never combined with `allow-same-origin`) with `referrerPolicy="no-referrer"` and `srcdoc`, keeping the host page strict CSP and Trusted Types clean (using the `modootoday-preview` Trusted Types policy when enforced).

An explicit Close button or pressing `Escape` removes the iframe and restores focus for keyboard users.

See [CSP](../csp.md) and [Configuration](../../guides/configuration.md).
