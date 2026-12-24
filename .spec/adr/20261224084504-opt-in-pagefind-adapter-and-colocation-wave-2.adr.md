---
id: adr:modootoday/20261224084504
title: Opt-in Pagefind adapter, Wave 2 component colocation, and CSS asset hashing
status: active
created: 2026-12-24T08:45:04Z
updated: 2026-12-24T08:45:04Z
rel:
  governs: [script/starters/templates/pages.yml.erb, lib/modootoday/check/config/keys/pages/search.rb, assets/js/modootoday/chrome/search, src/components/content, script/components, script/assets, _includes/modootoday/assets]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261221165344, adr:modootoday/20261219133603, adr:modootoday/20261223091505]
---

# Opt-in Pagefind adapter, Wave 2 component colocation, and CSS asset hashing

## Context

Three Stage 2 (`v2.2.0`) scale improvements build directly on `v2.0.0` foundations:

1. Built-in Search v2 works on both Track A (classic GitHub Pages) and Track B (Actions) with zero plugins, but very large sites (thousands of pages) benefit from an optional build-time WASM/chunked index via Pagefind when running on Track B Actions.
2. `src/components/content/callout/` piloted deterministic component projection (`adr:modootoday/20261221165344`). Wave 2 migrates additional pure-content components into `src/components/content/`.
3. `script/assets/esm-manifest.mjs` (128/150 lines) generates content hashes for ES modules in `_data/esm_manifest.json` and `_includes/modootoday/assets/esm-hashes.html`, leaving shipped CSS stylesheets on `?v=theme` or `?v=build` instead of per-file content hashes.

## Decision

1. **Track B opt-in Pagefind adapter (`modootoday.search.engine: pagefind`)**:
   - Extend `lib/modootoday/check/config/keys/pages/search.rb` with optional `engine: builtin | pagefind` (default `builtin`). Warn when `engine: pagefind` is configured on classic GitHub Pages without an Actions build step.
   - In `script/starters/templates/pages.yml.erb`, gate the Pagefind indexing step strictly on `!remote? && Gem::Version.new(theme.version) >= Gem::Version.new("2.2.0") && mt.dig("search", "engine") == "pagefind"` so pre-`2.2.0` renders and non-Pagefind sites stay byte-identical. Keep `pages.yml.erb` at or under 150 lines (`governance_test.rb`).
   - Add a lazy client adapter under `assets/js/modootoday/chrome/search/` (zero cost when `engine` is `builtin`, strict CSP and Trusted Types clean, zero raw HTML sinks) reusing the existing header search box and optional command palette UI. Search v2 remains the default on both Track A and Track B.
2. **Wave 2 `src/components/content/` colocation expansion**:
   - Migrate additional low-risk `content` namespace components (such as `badge`, `kbd`, `footnotes`, `progress`, `reveal`) into `src/components/content/<id>/{manifest.yml,style.scss,template.html,test.rb}` projected deterministically by `script/components/components-build` (and verified via `--check` in CI).
   - Confirm byte-equivalent projected CSS/HTML output across Ruby Sass 3.7 (`github-pages`) and Dart Sass (`jekyll4`), keeping every directory at or under 12 tracked files.
3. **CSS asset hashing in `script/assets/`**:
   - Keep `script/assets/esm-manifest.mjs` at or under 150 lines by adding CSS hashing via a focused sibling helper (for example `script/assets/css-manifest.mjs`) or clean shared manifest mode.
   - Emit deterministic SHA-256 12-hex hashes for shipped `/assets/css/modootoday/**/*.css` (and source `.scss` entry points mapped cleanly) into `_data/css_manifest.json` and a pure-Liquid lookup include `_includes/modootoday/assets/css-hashes.html` consumed by `url.html` under `asset_version: hash`, with `--check` enforced in CI.

## Consequences

Very large Track B sites gain optional scalable Pagefind search while Track A keeps zero-plugin Search v2, component authoring consolidates further under `src/components/`, and `asset_version: hash` covers both JavaScript modules and CSS stylesheets atomically.
