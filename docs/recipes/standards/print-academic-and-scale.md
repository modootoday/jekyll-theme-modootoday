---
nav_order: 110
title: Print, academic, and scale
description: Use binding margins, 2-column papers, stdlib SVG QR codes, Marimo notebooks, APA/IEEE CSL citations, and the 1,000-page scale benchmark.
last_modified_at: 2026-12-29T01:52:16+00:00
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
- `--csl=apa|ieee|chicago` formats `_data/publications.yml` entries cleanly for academic citation lists.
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
| Tier 1 (Track A) | 1–500 pages | Pure Liquid + Kramdown + Ruby Sass 3.7 (optional `_data/build_index.json` via `--precompute`) |
| Tier 2 (Track B hybrid) | 500–5,000 pages | Ruby `IndexGenerator`, `NavCache`, `DiffCache`, `OutputCache`, and `modootoday-check --jobs=N` |
| Tier 3 (Native streaming) | 5,000–100,000+ pages | `jekyll-modootoday build` CLI or FFI `.so` with parallel chunks, diff cache, and sharded `sitemapindex` |

The optional 8-crate, 4-layer acyclic Rust workspace (`crates/Cargo.toml`, `publish = false`, excluded from the gem):

- **L0**: `core` (`u32` string interner, JSON envelope, `SafeRoot` path containment, SHA-256).
- **L1**: `markdown` (GFM + Kramdown compat + 25-language highlighter), `index` (parallel `scan.rs`), `audit`, and `transform` (zero-`unsafe` alert/badge/kbd/figure pass).
- **L2**: `render` (streaming HTML/twin writer, diff cache, optional `flat_urls` and sharded `sitemapindex`/`llms-<section>.txt`).
- **L3**: `ffi` (`ABI_VERSION = 1`, 9 C-ABI symbols) and `cli` (`jekyll-modootoday` binary).

Transport selection (`transport: auto | ffi | cli`) prefers in-process `Fiddle` FFI, then falls back to the CLI binary and pure Ruby unless `strict: true`.

Environment overrides: `JEKYLL_MODOOTODAY_LIB`, `JEKYLL_MODOOTODAY_BIN`, `JEKYLL_MODOOTODAY_TRANSPORT`, and `JEKYLL_MODOOTODAY_REQUIRE_NATIVE`.

### Caching and benchmarks

The page-level differential cache (`.jekyll-cache/jekyll-theme-modootoday/v1/`) and Track B `OutputCache` use an `mtime+size` fast-path verified by SHA-256.

Aggregate layouts (`llms`, `llms-full`, `sitemap`, `search`, `search-chunks`, `feed`, `podcast-feed`, `changelog-feed`, `schemamap`, `schema-feed`, `directory`, `blog`, `news`) always rebuild fresh.

Run `script/bench/scale.rb` (with optional `--flat-urls` and `--audit`) to measure cold time, warm edit time, and peak RSS:

| Scenario | Mode | Cold | Warm | Peak RSS / notes |
| --- | --- | --- | --- | --- |
| `100,000p` Tier 3 | Pretty URLs | `112.599s` | `3.041s` | `442.5 MiB` RSS |
| `100,000p` Tier 3 | `--flat-urls` | `31.226s` | `2.778s` | `443.9 MiB` RSS (`3,202.4 p/s`) |
| `10,000p` Tier 3 | `--flat-urls` | `0.955s` | — | `audit` `0.224s` (0/0) |
| `10,000p` Tier 3 | `--flat-urls --baseurl=/sub` | `1.745s` | — | `audit` `0.504s` (0/0) |
| Real `docs/` (`405p`) | `OutputCache` (3-page edit) | `66.473s` base | `27.079s` | `321/324` (`99.1%`) hits |
| Real `docs/` (`405p`) | Posts + guides edit | — | `25.080s` | `331/334` hits, 0 diffs |
| Real `docs/` (`405p`) | `check --jobs=4` / `audit` | `6.331s` (`1.52x`) | — | `audit --baseurl` `0.438s` (0/0) |

Placing `200,000` flat files in a single directory slows ext4 `audit` lookups (`105.62s`). Use `--shard-depth=1|2` for ultra-scale flat sites.

### Native CLI capabilities by release

- **2.6**: `TransformBridge` native HTML pass (`modootoday-check --twins` across all `405` docs pages), writable post/collection `OutputCache`, `BuildConfig.baseurl`, and 3-target Sigstore-attested archives.
- **2.7**: Pure-safe Rouge-compatible highlighter, flat-URL hex sharding (`--shard-depth=1|2`), per-language Search v2 shards (`--no-search`), `watch`, `jekyll-modootoday-native`, `serve.rb --native`, and 4-target releases (`+ windows-x86_64`).
- **2.8**: 25-language highlighting, opt-in strict-CSP `--theme-shell` (zero inline scripts/styles), and loopback-only (`127.0.0.1`) `serve` with `/__mt_reload` SSE live reload.
- **2.10**: Standalone Zero-Jekyll builds via `--theme-root=DIR`, incremental asset copy (site overrides win), and automatic `feed.xml`/`feed.json`/`robots.txt` (`--emit-feeds` / `--no-feeds`, max 50 entries).
- **2.11**: Precompiled CSS bundling (`--css-dir=DIR`), `--site-url`, `--no-twins`, `--no-diff-cache`, `--emit-vectors`, and native `audit` with `--llms-budget`, `--freshness`, and `--report=sarif`.

See [Academic publishing](../media/academic-publishing.md) and [Print and PDF migration](../print-migration.md).
