---
id: adr:modootoday/20261220181502
title: Offline page save, build-time contributors, and click-to-load comments
status: active
created: 2026-12-20T18:15:02Z
updated: 2026-12-21T04:04:30Z
rel:
  depends_on: [adr:modootoday/20261219133600]
  governs: [_includes/modootoday, assets/js/modootoday, _sass/modootoday, lib/modootoday/check, i18n, docs]
---

# Offline page save, build-time contributors, and click-to-load comments

## Context

The public roadmap lists three remaining non-breaking `1.x` features: a "Make available offline" control in the page actions menu, a build-time contributors and repository figures section, and comments behind a click-to-load facade that respects strict CSP and reader privacy. All three must work on classic GitHub Pages without custom Ruby plugins, stay within existing gzip asset caps, and keep pages readable without JavaScript.

## Decision

1. **Make available offline (`page-actions`)**: Extend `assets/js/modootoday/pwa/offline.js` (when `modootoday.pwa` is enabled) with an opt-in page-action button backed by the Cache API. Users can save or remove the current page and its same-origin subresources; without JavaScript or service worker support the control stays hidden. All labels are localized in `i18n/*.yml`, strict CSP holds with zero inline scripts/styles, and asset registry gzip caps are updated and verified.
2. **Build-time contributors and repository figures**: Add a Liquid-only `c: contributors` section (and matching repository figures summary) reading `site.github` metadata or static `_data/contributors.{yml,json}`. It emits zero client JavaScript and zero runtime network calls, with `modootoday-check` validating required fields and URL schemes.
3. **Click-to-load comment facade**: Add an opt-in comment facade rendered as plain static HTML (`<button>` plus privacy notice naming the configured provider, e.g., giscus) with zero third-party `<script>` or `<iframe>` requests on initial page load. Activating the button dynamically mounts the provider only after explicit user interaction. Document required CSP directives (outside the default strict `script-src 'self'` preset) and add checker validation rejecting auto-loading embeds.

## Consequences

- Closes the remaining `## Next` items on the public roadmap without breaking `md-components v1` or classic GitHub Pages builds.
- Preserves zero-JS readability, strict CSP by default, and privacy-first third-party loading.
- Requires adding localized labels across `i18n/*.yml` and documenting CSP exceptions explicitly for sites that opt into comments.
