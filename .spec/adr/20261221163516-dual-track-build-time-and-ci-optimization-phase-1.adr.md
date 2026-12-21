---
id: adr:modootoday/20261221163516
title: Dual-track build-time and CI optimization phase 1
status: draft
created: 2026-12-21T16:35:16Z
updated: 2026-12-21T16:35:16Z
rel:
  governs: [_layouts, _includes/modootoday, assets/css/modootoday, lib/modootoday/check/context.rb, .github/workflows/ci.yml]
  depends_on: [research:modootoday/20261221163513, adr:modootoday/20261104053143]
---

# Dual-track build-time and CI optimization phase 1

## Context

Measured baselines (`research:modootoday/20261221163513`) show full `docs/` builds taking `255.05s` on `github-pages 232` (Ruby Sass 3.7) due to repeated Liquid includes (`config.html` 615×, `registry.html` 615×, `doc/sidebar.html` 2× per page, `doc/pagination.html` O(nav²), `twin.html` O(N²), unguarded `replace` chains), redundant checker scans, and disabled YJIT in CI/Actions.

## Decision

Adopt only zero-risk, byte-identical Phase 1 optimizations serving both Track A (Classic GitHub Pages) and Track B (GitHub Pages Actions):

1. Guard `_includes/modootoday/config.html` against re-entry (`mt_config_done`), and replace full `config.html` includes in the 32 `.scss` entry points that only read `mt_css_layers` with a minimal inline `mt_css_layers` check.
2. Switch `_layouts/twin.html` to `lookup/paths.html` index lookup instead of `site.pages | where: "path"`.
3. Render `_includes/modootoday/doc/sidebar.html` list once per doc page (reusing for `aside` and `mobile`), replace O(nav²) `where:` in `_includes/modootoday/doc/pagination.html` with direct `push:`, add a `page.url` cache guard to `_includes/modootoday/lookup/crumbs.html`, add `contains` guards before unconditional `replace` chains in `markdown/components.html` and `markdown/inline.html`, and avoid `mt_nav | jsonify` in `assets/sheets.html`.
4. Add lazy single-pass HTML and front-matter caching in `lib/modootoday/check/context.rb` (`<= 150` lines).
5. Enable `RUBY_YJIT_ENABLE: "1"` in `.github/workflows/ci.yml` Ruby matrix jobs and the Track B (`!remote?`) branch of `script/starters/templates/pages.yml.erb`.

Phase 2 (attested zero-dep `modootoday-cli` GitHub Release tarball + Track B `.jekyll-cache`) and Phase 3 (conditional precompiled CSS pack / Rust CLI evaluation) stay deferred to follow-up ADRs.

## Consequences

Reduces build and CI wall time across both GitHub Pages standards with byte-identical HTML/CSS output and zero new dependencies.
