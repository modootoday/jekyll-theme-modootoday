---
id: adr:modootoday/20261225052001
title: Ruby build engine, precomputed index, nav/diff caches, and parallel check
status: draft
created: 2026-12-25T05:20:01Z
updated: 2026-12-25T05:25:00Z
rel:
  governs: [lib, lib/jekyll-theme-modootoday.rb, _includes/modootoday/lookup, lib/modootoday/stubs, lib/modootoday/check/report]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261221163516, sot:modootoday/modularity-and-extensibility]
---

# Ruby build engine, precomputed index, nav/diff caches, and parallel check

## Context

On large sites (1,000+ pages), repeated Liquid scans across `site.pages` / `site.documents` (URL lookups, twin mapping, backlinks, breadcrumbs), redundant Markdown conversion on unchanged content pages, and single-process checking dominate build and verification latency. Both Track A (classic GitHub Pages, zero custom plugins) and Track B (Actions / Jekyll 4) must remain fast and byte-identical when optional optimizations are enabled or absent.

`lib/modootoday/` must stay strictly Ruby stdlib-only (`StdlibRequiresTest`), so Jekyll plugin integration lives under `lib/jekyll_theme_modootoday/build/` loaded from `lib/jekyll-theme-modootoday.rb`.

## Decision

1. **Configuration schema (`modootoday.build`)**:
   - Accepts `false` (default, unchanged behavior), `true` (enables safe defaults: `index`, `nav_cache`, `diff_cache`, `markdown: kramdown`, `transport: auto`), or a map with keys:
     - `index`: boolean (enable `_data/build_index.json` fast paths).
     - `nav_cache`: boolean (memoize resolved navigation per language/version).
     - `diff_cache`: boolean (enable page-level differential Markdown cache).
     - `markdown`: `kramdown` (default) | `native`.
     - `transport`: `auto` (default) | `ffi` | `cli`.
     - `library`: optional path override for native shared library.
     - `binary`: optional path override for native CLI binary.
     - `strict`: boolean (fail closed on missing/mismatched native artifact when requested).
2. **Precomputed index (`_data/build_index.json`, schema v1)**:
   - Fields: `version` (`1`), `page_urls_bar` (pipe-delimited sorted URL set), `twins` (source URL -> twin URL map), `backlinks` (target URL -> sorted referring URL list), and `crumbs` (URL -> breadcrumb trail array).
   - Liquid templates under `_includes/modootoday/lookup/` read `site.data.build_index` when `version == 1` for O(1) lookup, and fall back to existing pure-Liquid scans whenever absent or mismatched, guaranteeing byte-identical HTML on both Track A and Track B.
3. **Track B Jekyll plugin (`lib/jekyll_theme_modootoday/build/`)**:
   - Loaded via `lib/jekyll-theme-modootoday.rb` (leaving `lib/modootoday/` 100% stdlib-only).
   - Components (`<= 150` lines/file): `Config`, `NativeLoader`, `IndexGenerator`, `NavCache`, `DiffCache`, and `MarkdownBridge`.
4. **Safe page-level differential cache (`.jekyll-cache/jekyll-theme-modootoday/v1/`)**:
   - Stores converted HTML keyed by content digest (`mtime+size` fast-path with SHA-256 verification), theme version, converter mode (`kramdown`/`native`), and config hash.
   - Always skips global aggregate layouts whose output depends on cross-page state: `llms`, `llms-full`, `sitemap`, `search`, `search-chunks`, `feed`, `podcast-feed`, `changelog-feed`, `schemamap`, `schema-feed`, `directory`, `blog`, and `news`.
   - For Tier-3 sites (`5,000–100,000+` pages), delegates full streaming builds to `jekyll-modootoday build` / `jekyll_modootoday_build_site` (`adr:modootoday/20261225052002`), rendering only `fallback_paths` through Jekyll.
5. **CLI precompute and parallel checker**:
   - `modootoday-stubs --precompute` (`lib/modootoday/stubs/precompute/builder.rb`, stdlib-only): deterministically writes `_data/build_index.json` for Track A and CI builds.
   - `modootoday-check --jobs=N` (`lib/modootoday/check/report/parallel.rb`, stdlib `Process.fork` + `IO.pipe`): distributes page checks across `N` workers with automatic sequential fallback where `fork` is unavailable, merging errors/warnings in deterministic sorted order.

## Consequences

Provides immediate Track A and Track B O(1) lookup speedups, safe page-level caching without stale cross-page aggregates, parallel stdlib checking, and zero changes when `modootoday.build` is disabled.
