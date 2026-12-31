---
id: sot:modootoday/modularity-and-extensibility
title: Modularity and extensibility contracts
status: active
created: 2026-12-21T16:35:13Z
updated: 2026-12-30T10:50:00Z
verify: [bundle exec rake test]
rel:
  governs: [_layouts, _includes, _sass, assets, lib/modootoday]
  depends_on: [adr:modootoday/20261104053143, adr:modootoday/20261105075436, adr:modootoday/20261114090712]
---

# Modularity and extensibility contracts

## Rule

Canonical inventory of the theme's extension contracts and modularization boundaries (`2.x`):

### Extension contracts (10)
1. **Token bridge** (`_sass/modootoday/_site.scss`): site-shadowed partial loaded via Sass load path before defaults; accepts `$mt-overrides-base`, `$mt-overrides`, and `$mt-overrides-dark` maps validated by `modootoday-check`.
2. **CSS layers and layout hooks**: optional `@layer mt.tokens, mt.base, mt.layout, mt.components` (`modootoday.css_layers: true`), semantic `--mt-*` custom properties, and layout hooks in `_sass/modootoday/registry/_hooks.scss`.
3. **Site stylesheets and preload hints**: `modootoday.site_css` and `modootoday.preload` (site-local paths only, verified present in build).
4. **Head and footer hooks**: `_includes/head-custom.html` and `_includes/footer-custom.html` (plus `_data/nav/footer.yml` / `footer-<lang>.yml` columns).
5. **Section visuals and decor**: `visual: <name>` and `decor: <name>` pointing to `_includes/sections/<name>.html`, receiving `include.section` / `include.hero`.
6. **Module scripts and custom elements**: `modootoday.scripts` registers ES modules (`src`, `css`, `preload`, optional `element:`) loaded once per page that references them under `script-src 'self'`.
7. **Component registry and tree-shaking**: `modootoday.components` selects component CSS; `_data/components.yml` defines params, slot contracts, i18n keys, and public CSS `parts`; `docs/_data/component_groups.yml` defines ordering (`adr:modootoday/20261114090712`).
8. **Data-driven record generation**: `modootoday.records.<set>` (`modootoday-stubs --records`) supports flat arrays and map-wrapped `list:` sources (including `_data/agent_marketplace.json`).
9. **Static Agent Marketplace**: `modootoday.marketplace` (`modootoday-marketplace`) emits deterministic SAM `0.1.0-draft` (default) and opt-in `0.2.0-draft` outputs and discovery links.
10. **Layout composition**: 55+ layouts under `_layouts/` share `default.html` shell, grouped by purpose families, using Liquid only (zero custom Ruby plugins).

### Modularization boundaries
- **Zero-bundler ES modules**: scripts under `assets/js/modootoday/<context>/` use native browser ESM and `<link rel="modulepreload">` declared in `_includes/modootoday/assets/registry.html`.
- **Per-file gzip budgets**: every shipped CSS and JS file carries a row and cap (`measured * 1.1`, rounded up to 128 B) in `_includes/modootoday/assets/registry.html`, enforced by `test/system/audit/budgets/modules.mjs` and `test/theme/assets/sheet_caps_test.rb`.
- **Split stylesheets and partial namespaces**: core holds tokens, reset, shell, and header (`adr:modootoday/20261104053143`); new partials go directly to `_sass/modootoday/components/<ns>/_<id>.scss` (`adr:modootoday/20261105075436`); legacy paths stay compatible in `2.x` with deprecation warnings (`lib/modootoday/check/source/stylesheets.rb`).
- **Dual-stack Sass portability**: `@import` only (no `@use`/`@forward`, no `@supports selector()`, no Dart-only module calls), interpolated custom properties (`--x: #{$v}`).
- **Stdlib-only Ruby CLI modules**: `lib/modootoday/**/*.rb` requires only Ruby stdlib (`test/checker/stdlib_requires_test.rb`) so executables (`modootoday-check`, `modootoday-stubs`, `modootoday-marketplace`, `modootoday-init`, `jekyll-modootoday-native`) run cleanly outside consumer bundles.
- **Directory-cap mitigation**: 17 directories currently sit at the 12-file limit. New modules belong in context subdirectories (for example `lib/modootoday/check/build/marketplace/`, `test/layouts/sections/`, `script/ci/`) rather than expanding flat allowlists.

### Import and include wiring invariants
- **Zero static Liquid cycles** and **zero `{% include_cached %}` tags in default theme templates** (Liquid fails at parse time when `jekyll-include-cache` is absent).
- **Lightweight Sass Liquid config**: `.scss` entry points that only read `mt_css_layers` (56 of 58) use `_includes/modootoday/css-config.html` instead of full `config.html` (`adr:modootoday/20261221163516`).
- **Zero JS barrel files** and **100% `registry.html` transitive `deps` parity** for static ES module imports (zero static waterfalls). Track `?v=` cache-busting skew on imported chunks (`adr:modootoday/20261221163514`, `adr:modootoday/20261221165344`).
- **Zero runtime CSS `@import`**: browsers receive parallel `<link rel="stylesheet">` tags.

### Colocated component contract (`2.x`)
- 59 colocated components live under `src/components/<ns>/<id>/{template.html, style.scss, script.js, manifest.yml, test.rb}` and are projected deterministically into standard Jekyll runtime paths via `script/components/components-build --check` (`adr:modootoday/20261221165344`), preserving Track A Classic Pages and Track B Actions compatibility.

## Why

Documents how sites safely extend the theme without copying internals, and records the architectural invariants keeping builds portable across classic GitHub Pages and Jekyll 4.

## Verification

`test/theme/assets/sheet_caps_test.rb`, `test/theme/css_test.rb`, `test/checker/stdlib_requires_test.rb`, `test/project/layout_test.rb`, `test/project/component_names_test.rb`, and `npm run qa`.
