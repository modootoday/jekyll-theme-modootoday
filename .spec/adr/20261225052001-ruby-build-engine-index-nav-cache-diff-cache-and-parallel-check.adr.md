---
id: adr:modootoday/20261225052001
title: Ruby build engine, precomputed index, nav/diff caches, and parallel check
status: active
created: 2026-12-25T05:20:01Z
updated: 2026-12-25T06:03:00Z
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

## Measured Results (`jekyll4`, Ruby 3.3.4, `RUBY_YJIT_ENABLE=1`, 8 cores)

| Workload | Mode | Wall time | Notes / Parity |
| --- | --- | ---: | --- |
| Synthetic `150p` (`--backlinks --llms-nav`, `twins: false`) | Baseline (`build: false`) | `15.532s` | `html_files=151`, `llms_bytes=10601`, `search_bytes=87133`, `73.2 MiB` |
| Synthetic `150p` | `build-ruby` (`index` + `nav_cache`) | `14.072s` | `-9.4%`, exact byte/size parity (`76.5 MiB`) |
| Synthetic `150p` | `diff-cache` (edit 3) | `14.492s` cold / `14.051s` warm | exact parity (`75.9 MiB`) |
| Synthetic `150p` | `hybrid-ffi` (`strict: true`, edit 3) | `14.169s` cold / `13.896s` warm | `-10.5%` warm, exact parity (`77.0 MiB`) |
| Synthetic `150p` | `hybrid-cli` (`strict: true`) | `14.197s` | exact parity (`75.5 MiB`) |
| Synthetic `1,000p` (`--backlinks --llms-nav`) | Baseline (`build: false`) | `> 870s` | canceled at `14m30s` (`166 MiB`, O(N^2) Liquid) |
| Real `docs/` (`405` pages) | Baseline (`build: false`) | `67.996s` | `modootoday-check` OK (`405` pages) |
| Real `docs/` (`405` pages) | `build-ruby` (`modootoday.build: true`) | `53.937s` | `-20.7%`; `diff -rq` differs only in `sw.js` build hash |
| Real `docs/` (`405` pages) | `hybrid-ffi` (`markdown: native`, `strict: true`) | `54.549s` | `-19.8%`; `modootoday-check --twins --rich-results` OK (`405` pages) |
| `modootoday-check docs _site --twins --rich-results` | `--jobs=1` | `10.410s` | `rc=0` |
| `modootoday-check docs _site --twins --rich-results` | `--jobs=4` | `6.513s` | `1.6x` faster, byte-identical stdout & stderr |
