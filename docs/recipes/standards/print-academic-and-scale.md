---
nav_order: 110
title: Print, academic, and scale
description: Use binding margins, 2-column papers, stdlib SVG QR codes, Marimo notebooks, APA/IEEE CSL citations, and the 1,000-page scale benchmark.
last_modified_at: 2026-12-25T06:34:53+00:00
---
# Print, academic, and scale

Complete your static publishing workflow with book-ready print styles, pure-stdlib academic converters, and reproducible scale benchmarking — with zero runtime JavaScript and zero required Ruby plugins.

## 1. Print bindings and 2-column papers

- **Binding margins**: set `modootoday.print.binding: true` for alternating `@page :left` / `:right` gutter margins on bound booklets and reports.
- **2-column papers**: use `print: {style: paper, columns: 2}` without changing existing `print: true` or single-column `print: paper` output. All styles stay Ruby Sass 3.7 safe (no `@supports selector(...)`).
- **Build-time SVG QR codes**: `lib/modootoday/stubs/print/qr.rb` generates escaped SVG QR codes using pure Ruby stdlib (zero runtime JS).

## 2. Marimo notebooks and CSL presets

Convert static Python notebooks and format bibliographies in CI without executing Python:

```sh
modootoday-stubs . --academic=marimo:notebook.py --out=docs/notebooks --write
modootoday-stubs . --academic=bib:refs.bib --csl=apa --out=docs/papers --write
modootoday-stubs . --academic=bib:refs.bib --csl=ieee --out=docs/papers --write
```

- `lib/modootoday/stubs/academic/marimo.rb` parses Marimo `.py` cells statically (never runs Python code).
- `--csl=apa|ieee` formats `_data/publications.yml` entries cleanly for academic citation lists.
- Pair inline `$...$` static MathML helpers under `script/figures/` for zero-JS math rendering.

## 3. Scale benchmarking

Measure build time and RSS memory on synthetic large sites without leaving files in the repository:

```sh
ruby script/bench/scale.rb --pages=100
ruby script/bench/scale.rb --pages=1000
```

Linear `O(N)` Liquid passes in `_includes/modootoday/` keep 1,000-page Track A and Track B builds fast and well within GitHub Pages build-time budgets.

## 4. Dual-track build engine and native workspace

Opt in via `modootoday.build` (`false` by default) to scale across three tiers while keeping Track A classic GitHub Pages plugin-free and gem installs pure Ruby:

| Tier | Target scale | Execution path |
| --- | --- | --- |
| Tier 1 (Track A) | 1–500 pages | Pure Liquid + Kramdown + Ruby Sass 3.7 (optional `_data/build_index.json` via `modootoday-stubs --precompute`) |
| Tier 2 (Track B hybrid) | 500–5,000 pages | `JekyllThemeModootoday::Build::*` (`IndexGenerator`, `NavCache` with `baseurl` support, `DiffCache`, `OutputCache` full `page.output` cache, `MarkdownBridge`, file-sharded `modootoday-check --jobs=N`) |
| Tier 3 (Native streaming) | 5,000–100,000+ pages | `jekyll-modootoday build [--flat-urls]` CLI or `jekyll_modootoday_build_site` (`Fiddle` `.so`), `SafeRoot` dir cache + direct `write_all`, `rayon::join` 2,048-page chunks, parallel `scan.rs`, `global_digest` skip, sharded `sitemapindex` (`<= 50,000` URLs/file), `fallback_paths` hybrid escape hatch |

The optional 8-crate, 4-layer acyclic Rust workspace (`crates/Cargo.toml`, `publish = false`, excluded from the gem):

- **L0**: `jekyll-modootoday-core` (`u32` string interner, JSON envelope, `SafeRoot` dir cache + path containment, SHA-256).
- **L1**: `jekyll-modootoday-markdown` (`pulldown-cmark` GFM + Kramdown compat), `jekyll-modootoday-index` (`u32` arena, parallel `scan.rs`, `_data/build_index.json` v1), `jekyll-modootoday-audit` (streaming parallel audit with `--baseurl=PREFIX`), and Wave-2 `jekyll-modootoday-transform` (`#![forbid(unsafe_code)]`, alerts/badges/kbd/figures matching `_includes/modootoday/markdown/components.html`).
- **L2**: `jekyll-modootoday-render` (direct `write_all` + `rayon::join` streaming HTML/twin writer, diff cache with `global_digest` skip, optional `flat_urls`, sharded `sitemapindex`/`llms-<section>.txt`).
- **L3**: `jekyll-modootoday-ffi` (`libjekyll_modootoday.{so,dylib}`, `ABI_VERSION = 1`, 9 C-ABI symbols incl. `jekyll_modootoday_transform_html`, `unsafe` confined to `src/abi.rs`) and `jekyll-modootoday-cli` (`jekyll-modootoday` binary).

Transport selection (`transport: auto | ffi | cli`) prefers in-process `Fiddle` FFI, falls back to the CLI binary, then pure Ruby (unless `strict: true`). Environment overrides: `JEKYLL_MODOOTODAY_LIB`, `JEKYLL_MODOOTODAY_BIN`, `JEKYLL_MODOOTODAY_TRANSPORT`, `JEKYLL_MODOOTODAY_REQUIRE_NATIVE`.

The page-level differential cache (`.jekyll-cache/jekyll-theme-modootoday/v1/`) and Track B full `page.output` `OutputCache` (`.jekyll-cache/jekyll-theme-modootoday/v1/pages/`) use an `mtime+size` fast-path verified by SHA-256 and always skip global aggregate layouts (`llms`, `llms-full`, `sitemap`, `search`, `search-chunks`, `feed`, `podcast-feed`, `changelog-feed`, `schemamap`, `schema-feed`, `directory`, `blog`, `news`). Benchmark tiers (`150p`, `1,000p`, `5,000p`, real `docs/` `345p`, plus `10k`/`50k`/`100k`) run via `script/bench/scale.rb` (with optional `--flat-urls` and `--audit`) tracking cold wall time, warm edit time, and peak RSS. Measured `100,000p` Tier-3 baseline: `108.170s` cold, `3.383s` warm 5-page edit, `476.3 MiB` peak RSS (Wave-2 numbers pending re-benchmark).

See [Academic publishing](../media/academic-publishing.md) and [Print and PDF migration](../print-migration.md).
