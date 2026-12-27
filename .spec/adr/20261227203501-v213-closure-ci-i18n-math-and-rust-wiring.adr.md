---
id: adr:modootoday/20261227203501
title: "v2.13.0 closure: CI glob, 32-locale i18n, math hardening, and Rust pipeline wiring"
status: active
created: 2026-12-27T20:35:00Z
updated: 2026-12-27T20:45:00Z
rel:
  governs: [test/js/doc, assets/js/modootoday/doc/backlinks-global.js, _includes/modootoday/doc/backlinks.html, i18n, _includes/modootoday/markdown/figures/math.html, lib/modootoday/figures.rb, crates/jekyll-modootoday-render]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261227073001, adr:modootoday/20261227073004, adr:modootoday/20261227073005]
---

# v2.13.0 closure: CI glob, 32-locale i18n, math hardening, and Rust pipeline wiring

## Context

Five follow-up gaps remained after `v2.13.0`:

1. `test/js/backlinks_global.test.mjs` uses `.mjs`, so `package.json`'s `npm test` glob (`test/js/*.test.js test/js/*/*.test.js`) skips it in CI.
2. `assets/js/modootoday/doc/backlinks-global.js` hardcodes English filter placeholder and aria strings instead of reading localized `data-label-*` attributes.
3. `_includes/modootoday/markdown/figures/math.html` checks raw `<code` substrings and can misclassify `\[` inside `<pre>`/`<code>`, while `lib/modootoday/figures.rb` rejects `\\$x$` (an escaped backslash before inline math).
4. `crates/jekyll-modootoday-render/src/emit.rs` passes empty `image_dims` and `baseurl` to `transform_html`, so standalone Rust builds ignore `_data/image_dims.yml`.
5. Native `c:` section renderers (`callout`, `cards`/`features`, `steps`, `faq`) are exported in `standalone/pages.rs` but not wired into `liquid_detect.rs` and `worker.rs` during full site builds.

## Decision

1. Move `test/js/backlinks_global.test.mjs` to `test/js/doc/backlinks-global.test.js` so `npm test` executes it automatically.
2. Read `data-label-filter-placeholder` and `data-label-filter-aria` in `backlinks-global.js`, emit them from `_includes/modootoday/doc/backlinks.html`, and add localized keys across all 32 `i18n/*.yml` files (along with `v2.14.0` keys for social comments and shortlinks), keeping `_includes/modootoday/i18n.html` and `t.html` synchronized.
3. Tighten tag matching and `<pre>`/`<code>` skipping for `\[...\]` in `math.html`, and count consecutive preceding backslashes in `figures.rb` so even-count `\\$x$` opens inline math while odd-count `\$x$` stays escaped (linear, ReDoS-free).
4. Add `crates/jekyll-modootoday-render/src/standalone/image_dims.rs` (zero new Cargo deps, `#![forbid(unsafe_code)]`) to parse optional `_data/image_dims.yml`, fold its digest into cache invalidation, and pass `&image_dims` plus `&cfg.baseurl` through `emit.rs::maybe_transform`.
5. Update `liquid_detect.rs` and `worker.rs` so pages whose only dynamic front matter is `sections:` composed exclusively of natively supported components (`callout`, `cards`/`features`, `steps`, `faq`, or plain sections without unsupported params) render natively via `render_page_sections`, while unsupported sections still fall back safely to Jekyll.

## Consequences

- Every `v2.13.0` JS test runs in CI, `backlinks-global.js` speaks all 32 locales, and math edge cases stay accurate.
- Standalone Rust builds automatically apply `_data/image_dims.yml` and render supported `c:` sections natively while preserving `ABI_VERSION = 1`.
