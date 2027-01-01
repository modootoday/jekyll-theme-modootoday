---
id: adr:modootoday/20270101150000
title: Declarative YAML asset registry projected to domain-split Liquid includes
status: active
created: 2027-01-01T15:00:00Z
updated: 2027-01-01T15:00:00Z
rel:
  governs: [src/assets, script/assets/registry_build.rb, script/assets/registry-build, _includes/modootoday/assets/registry.html, _includes/modootoday/assets/registry, _includes/modootoday/assets/sheets.html, _includes/modootoday/assets/scripts.html]
  depends_on: [adr:modootoday/20270101070001]
---

# Declarative YAML asset registry projected to domain-split Liquid includes

## Context

Classic GitHub Pages (`remote_theme`) does not read `_data/` files shipped inside a theme gem or run custom Ruby plugins, so Liquid still needs asset metadata inside `_includes/`. After splitting `_mta_fixed` in `v2.23.0`, `_includes/modootoday/assets/registry.html` still mixed CSS (`component`/`css`), `section`, and JS (`module`/`js`) rows in a single hand-maintained pipe-delimited table, forced every page to rebuild `mt_context_sheets` and `mt_section_sheets` in Liquid, made `sheets.html` and `scripts.html` scan unrelated rows, and required manual duplication of static ESM `deps`.

## Decision

1. Move the single source of truth to four declarative YAML files under `src/assets/` (excluded from the gem runtime by `jekyll-theme-modootoday.gemspec`):
   - `src/assets/sheets.yml` (`component`, `css`)
   - `src/assets/sections.yml` (`section`)
   - `src/assets/scripts.yml` (`module`, `js`)
   - `src/assets/fixed.yml` (`sheet`, `script`, `import`)
2. Add a deterministic stdlib-only projector (`script/assets/registry_build.rb` and `script/assets/registry-build`) that validates every field (safe paths under `/assets/`, no pipe/control/traversal/symlink escapes, caps multiple of 128, source file existence), automatically extracts static ESM `import`/`export` dependencies from `.js` source files, and writes four domain-split Liquid includes under `_includes/modootoday/assets/registry/{sheets,sections,scripts,fixed}.html`.
3. Pre-compute `mt_context_sheets` in `registry/sheets.html` and `mt_section_sheets` in `registry/sections.html` at build time, eliminating the per-page Liquid parsing loop. Keep `_includes/modootoday/assets/registry.html` as a thin coordinator that includes `sheets.html`, `sections.html`, and resolves `mt_asset_v`. Load `registry/scripts.html` only inside `_includes/modootoday/assets/scripts.html`, so CSS builds via `css-config.html` never parse JS rows.
4. Enforce drift checks in `Rakefile` (`rake fix`), `.github/workflows/ci.yml`, `script/ci/fast-gate`, `script/hooks/pre-push`, and `script/dev/serve.rb`.

## Verification Plan

- `bundle exec ruby script/assets/registry-build --check`
- `bundle exec ruby -Itest test/theme/assets/registry_build_test.rb test/theme/assets/registry_test.rb test/project/component_names_test.rb test/project/layout_test.rb`
- `node script/assets/css-manifest.mjs --check && node script/assets/esm-manifest.mjs --check`
- `npm test` and docs build + `modootoday-check` + `links.rb`.

## Status

Active. Verified with linear ESM import parsing, strict injection/symlink guards, and zero parity drift.
