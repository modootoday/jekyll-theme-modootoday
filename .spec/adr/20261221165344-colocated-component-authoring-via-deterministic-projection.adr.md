---
id: adr:modootoday/20261221165344
title: Colocated component authoring via deterministic projection and content-hashed ESM
status: draft
created: 2026-12-21T16:53:44Z
updated: 2026-12-21T16:53:44Z
rel:
  governs: [_includes/modootoday, _sass/modootoday, assets, docs/_data, script]
  depends_on: [sot:modootoday/modularity-and-extensibility, research:modootoday/20261221163513, adr:modootoday/20261105075436]
---

# Colocated component authoring via deterministic projection and content-hashed ESM

## Context

Component files currently span four separate trees (`_includes/`, `_sass/`, `assets/js/`, `docs/_data/components.yml`) with 17 directories at the 12-file limit. Classic GitHub Pages (`Track A`) prohibits custom Jekyll generator plugins and inline `<script type="importmap">` under strict CSP. Additionally, entry `<script type="module">` tags carry `?v=mt_asset_v` while static/dynamic imports and `modulepreload` links omit `?v=`, creating potential cache-busting skew on non-PWA visits under long CDN TTLs.

## Decision

For the next major version (keeping `1.x` runtime shadowing paths untouched):

1. Introduce a colocated authoring tree `src/components/<ns>/<id>/{template.html, style.scss, script.js, manifest.yml, test.rb}` governed by a YAML meta-schema validating props, slots, i18n keys, public CSS `parts`, and gzip budgets.
2. Build a deterministic generator `script/components-build` (with `--check` in CI and `rake fix`, mirroring `script/i18n-build`) that projects `src/components/` into standard Jekyll runtime paths (`_includes/modootoday/`, `_sass/modootoday/components/<ns>/_<id>.scss`, `assets/`, `docs/_data/components.yml`, and `_includes/modootoday/assets/registry.html`).
3. Pair projection with content-hashed ES module filenames (updating static/dynamic import specifiers, `modulepreload`, and `pwa/precache.html` deterministically) so long-TTL caching is atomic without inline `importmap`.

## Consequences

Developers author each component in one self-contained directory with a single manifest contract, while the shipped gem remains 100% compatible with both Classic GitHub Pages (`remote_theme`) and GitHub Pages Actions.
