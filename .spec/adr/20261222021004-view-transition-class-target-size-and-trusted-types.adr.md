---
id: adr:modootoday/20261222021004
title: View transition classes, WCAG 2.5.8 target size audit, and Trusted Types cleanup
status: active
created: 2026-12-22T02:10:04Z
updated: 2026-12-22T07:15:24Z
rel:
  governs: [_sass/modootoday/base/_transitions.scss, test/system/audit, test/system/audit/pages.mjs, assets/js/modootoday-mermaid.js, assets/js/modootoday/chrome/search.js, assets/js/modootoday/content/code-copy.js, assets/js/modootoday/pwa/offline.js, assets/js/modootoday/blog/comments.js]
  depends_on: [sot:modootoday/technical-standards, adr:modootoday/20261111044513, adr:modootoday/20261221163514]
---

# View transition classes, WCAG 2.5.8 target size audit, and Trusted Types cleanup

## Context

Three web-platform and accessibility hardening items fit cleanly into `1.x` without breaking defaults:

- `<link rel="expect" href="#mt-main" blocking="render">` is already emitted unconditionally in `_layouts/default.html` (`adr:modootoday/20261111044513`) and verified by `test/theme/navigation_test.rb`. Cross-document view transitions live in `_sass/modootoday/base/_transitions.scss` using named elements (`mt-header`, `mt-doc-nav`) without shared `view-transition-class` grouping.
- Automated `wcag22aa` axe runs exist in `test/system/audit/pages.mjs`, while `mobile.mjs` checks a fixed subset of 44 px selectors on four pages. Both `test/system/audit/` and `test/system/audit/layout/` are already at the 12-file directory cap.
- Static inspection found five `innerHTML` assignments and two additional Trusted Types sinks (`DOMParser.parseFromString(..., "text/html")` and dynamic `script.src`) across theme JavaScript, with zero `outerHTML`, `insertAdjacentHTML`, `document.write`, `eval`, or `new Function` calls.

## Decision

1. **Preserve `rel="expect"` default-on and add progressive `view-transition-class`**:
   - Keep `<link rel="expect" href="#mt-main" blocking="render">` unchanged in `_layouts/default.html` for `1.x` parity.
   - Add progressive `view-transition-class: mt-chrome` inside `_sass/modootoday/base/_transitions.scss`, gated on `$mt-view-transitions` and `@media (prefers-reduced-motion: no-preference)`, preserving existing `mt-header` and `mt-doc-nav` rules.
   - Confirm Ruby Sass 3.7.4 parses `::view-transition-group(.mt-chrome)` cleanly and the core sheet stays within its gzip cap.
2. **Add WCAG 2.2 SC 2.5.8 Target Size (Minimum) audit**:
   - Create `test/system/audit/a11y/target-size.mjs` (new `a11y/` subdirectory to stay within 12-file directory caps), invoked from `test/system/audit/pages.mjs`.
   - Enforce the 24x24 CSS px minimum or spacing exception, exempting inline prose links, hidden elements, and user-agent-default controls.
   - Fix any violations surfaced on the docs site without regressing layout or sheet caps.
3. **Eliminate unsafe DOM sinks for Trusted Types compatibility**:
   - `assets/js/modootoday/chrome/search.js`: replace `ta.innerHTML = t` entity decoding with a pure-JS entity decoder (zero HTML sink).
   - `assets/js/modootoday/content/code-copy.js`: replace hardcoded SVG `innerHTML` strings (`COPY`, `CHECK`) with `createElementNS` and `replaceChildren`.
   - `assets/js/modootoday-mermaid.js`: replace `f.innerHTML = svg` with `DOMParser(..., "image/svg+xml")` or a guarded `trustedTypes` policy (`modootoday-mermaid`) when available, defensively stripping `<script>` elements and `on*` attributes.
   - `assets/js/modootoday/pwa/offline.js`: replace `DOMParser.parseFromString(..., "text/html")` with a pure-JS `<title>` and `meta[property="og:site_name"]` extractor plus entity decoding (zero HTML parser sink).
   - `assets/js/modootoday/blog/comments.js`: retain the strict `GISCUS_ORIGIN` allowlist for `script.src` and document the optional `TrustedScriptURL` policy requirement in `docs/recipes/csp.md`.
   - Add a Node test asserting zero raw `innerHTML`, `outerHTML`, `insertAdjacentHTML`, `document.write`, `eval`, or `new Function` occurrences under both `assets/js/modootoday/**` and `assets/js/modootoday-*.js` (allowing only the guarded `trustedTypes` policy sink in `assets/js/modootoday-mermaid.js` if `DOMParser` replacement is not used).
4. **Standards registry closeout**: register `trusted-types` (`status: experimental`) in `lib/modootoday/schema/standards.yml` and `sot:modootoday/technical-standards` when Stage 2 lands.

## Consequences

Hardens theme JavaScript against DOM-XSS sinks and Trusted Types enforcement, verifies WCAG 2.2 target sizing automatically across audited pages, and prepares shared chrome view transitions without altering `1.x` default rendering.
