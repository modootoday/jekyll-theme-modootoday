---
id: plan:modootoday/20261225052000
title: Dual-track build engine and modular native Rust workspace
status: archived
created: 2026-12-25T05:20:00Z
updated: 2026-12-25T06:03:00Z
rel:
  governs: [.spec, lib, _includes/modootoday/lookup, lib/modootoday/stubs, lib/modootoday/check/report, .github/workflows, test/project]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions, sot:modootoday/modularity-and-extensibility, adr:modootoday/20261221163516, adr:modootoday/20261221165343]
---

# Dual-track build engine and modular native Rust workspace

## Goal

Speed up both Track A (classic GitHub Pages, zero custom plugins) and Track B (GitHub Pages Actions / Jekyll 4) builds and scale seamlessly to **100,000+ pages** with byte-identical fallback parity, using a strictly layered Jekyll-scoped native Rust workspace (`crates/`) loaded cleanly through Ruby `Fiddle` FFI or CLI subprocess fallback (`adr:modootoday/20261225052001`, `adr:modootoday/20261225052002`).

## 3-Tier Architecture

- **Tier 1 — Track A Classic GitHub Pages (1–500p)**: 100% pure Liquid + Kramdown + Ruby Sass 3.7 (optional `_data/build_index.json` via `modootoday-stubs --precompute`).
- **Tier 2 — Track B Jekyll 4 Hybrid (500–5,000p)**: `Jekyll::Site` + `JekyllThemeModootoday::Build::*` (`IndexGenerator`, `NavCache`, `DiffCache`, `NativeLoader` via `Fiddle` `.so` or CLI, `MarkdownBridge`, `modootoday-check --jobs=N`).
- **Tier 3 — Full Native Streaming Pipeline (5,000–100,000+p)**: `jekyll-modootoday build` (CLI) and `jekyll_modootoday_build_site` (`Fiddle` `.so`):
  - Interned `u32` URL/string arena in `jekyll-modootoday-index` (~100 MiB for a 100k-page graph).
  - Parallel streaming chunks (`rayon`, default 2,048 pages/chunk) in `jekyll-modootoday-render` (bounded peak RSS target `< 1 GiB`; ceiling `4 GiB` / `120s` cold).
  - Automatic hybrid escape-hatch: detects custom Liquid tags (`{% ... %}` / `{{ ... }}`) or non-theme layouts and emits `fallback_paths` for Jekyll to render.
  - Protocol-safe global outputs: Sitemaps 0.9 auto-sharded `<sitemapindex>` at `<= 50,000` URLs/file (`sitemap.xml` -> `sitemap-1.xml`, `sitemap-2.xml`, ...), section-sharded `llms-<section>.txt` (skipping monolithic `llms-full.txt` above threshold), and sharded search manifest / Pagefind-ready output.
  - Content-addressed disk diff cache (`.jekyll-cache/jekyll-theme-modootoday/v1/`) with `mtime+size` fast-path + SHA-256 verification.
  - Streaming bounded-RSS parallel audit (`jekyll-modootoday-audit`) over 100,000 built HTML files.

## Option A Naming Table

| Surface | Canonical Name |
| --- | --- |
| Cargo workspace | `crates/Cargo.toml` (`publish = false`, excluded from gem) |
| L0 core crate | `crates/jekyll-modootoday-core/` (`jekyll_modootoday_core`, `rlib`, `u32` interner) |
| L1 markdown crate | `crates/jekyll-modootoday-markdown/` (`jekyll_modootoday_markdown`, `rlib`) |
| L1 index crate | `crates/jekyll-modootoday-index/` (`jekyll_modootoday_index`, `rlib`) |
| L1 audit crate | `crates/jekyll-modootoday-audit/` (`jekyll_modootoday_audit`, `rlib`) |
| L2 render crate | `crates/jekyll-modootoday-render/` (`jekyll_modootoday_render`, `rlib`) |
| L3 FFI crate / cdylib | `crates/jekyll-modootoday-ffi/` -> `lib/libjekyll_modootoday.{so,dylib}` |
| L3 CLI crate / binary | `crates/jekyll-modootoday-cli/` -> `bin/jekyll-modootoday` |
| Ruby Track B plugin | `lib/jekyll_theme_modootoday/build/` (via `lib/jekyll-theme-modootoday.rb`) |
| Precomputed index | `_data/build_index.json` (schema v1) |
| Page diff cache | `.jekyll-cache/jekyll-theme-modootoday/v1/` |
| Release archive | `jekyll-theme-modootoday-native-v<SEMVER>-<os>-<arch>.tar.gz` |
| Environment overrides | `JEKYLL_MODOOTODAY_{LIB,BIN,TRANSPORT,REQUIRE_NATIVE}` |

## Wave-1 7-Crate, 4-Layer Acyclic DAG

- **L0** (`#![forbid(unsafe_code)]`): `jekyll-modootoday-core` (no workspace dependencies; includes `u32` string interner).
- **L1** (`#![forbid(unsafe_code)]`): `jekyll-modootoday-markdown`, `jekyll-modootoday-index`, `jekyll-modootoday-audit` (each depends only on L0; zero L1-to-L1 edges).
- **L2** (`#![forbid(unsafe_code)]`): `jekyll-modootoday-render` (depends on L0 + L1) — chunked parallel `md-components v1` HTML shell + `.md` twin writer, buffered I/O, custom-Liquid fallback detection, diff-cache integration, static asset copy.
- **L3** (thin adapters, depend on L0–L2): `jekyll-modootoday-ffi` (`cdylib`, 8 exported symbols including `jekyll_modootoday_build_site`) and `jekyll-modootoday-cli` (`bin`, including `build`).
- **Deferred Wave-2 crate (not created in Wave 1)**: `crates/jekyll-modootoday-transform/` for optional post-build HTML/asset transforms.

## Work Packages (WP0–WP5)

- **WP0 — Spec-First canonicalization**: this master plan, ADRs `20261225052001`-`20261225052002`, and `sot:modootoday/governance-and-conventions` updates.
- **WP1 — Pure-Ruby build engine & Liquid O(1) index** (`adr:modootoday/20261225052001`): `modootoday.build` schema, `_data/build_index.json` schema v1, Liquid O(1) lookup fast paths with byte-identical fallback, Track B plugin under `lib/jekyll_theme_modootoday/build/`, safe page-level diff cache, `modootoday-stubs --precompute`, and `modootoday-check --jobs=N`.
- **WP2 — Modular Rust workspace (7 crates, 4 layers)** (`adr:modootoday/20261225052002`): Cargo workspace, L0–L3 crates (`core` interner, `markdown`, `index`, `audit`, `render`, `ffi`, `cli`), `#![forbid(unsafe_code)]` outside `ffi/src/abi.rs`, `ABI_VERSION = 1`, UTF-8 JSON envelope, unit tests.
- **WP3 — Ruby Fiddle FFI & CLI bridge**: `NativeLoader` (`auto|ffi|cli`), fail-closed `JEKYLL_MODOOTODAY_REQUIRE_NATIVE`, `MarkdownBridge` integration, Tier-3 `build_site` invocation + `fallback_paths` handoff, zero non-stdlib dependencies in `lib/modootoday/`.
- **WP4 — CI, release bundles & governance**: cross-compile matrix (`linux-x86_64`, `linux-aarch64`, `darwin-arm64`, `darwin-x86_64`), Sigstore provenance + `LC_ALL=C`-sorted `SHA256SUMS`, `LayoutTest` caps for `crates/`, `VersionTest` workspace version sync.
- **WP5 — Tiered benchmark matrix, parity & verification**: measure cold/warm wall time, peak RSS, and byte-identical HTML parity:
  - **Tier 1/2** (`150p`, `1,000p`, `5,000p` + real `docs/` `345p`): Baseline vs Ruby `modootoday.build: true` vs Diff Cache vs Hybrid `Fiddle .so` vs Hybrid CLI, plus `modootoday-check --jobs=1|4` vs native `audit`.
  - **Tier 3 Ultra-Scale** (`10,000p`, `50,000p`, `100,000p`): Full Native Streaming via BOTH `Fiddle .so` (`jekyll_modootoday_build_site`) and CLI (`jekyll-modootoday build`), cold + warm 5-page edit + `100k` streaming `audit`, verifying `sitemapindex` shards (`<= 50,000` URLs each) and peak RSS `< 4 GiB` / cold `< 120s`.

## Zero-Residual Exit Criteria

- All WP0–WP5 items complete with zero deferred Wave-1 residuals.
- Byte-identical HTML parity confirmed across pure Liquid, Ruby build engine, CLI transport, and FFI transport (and matching Tier-3 `fallback_paths` handoff).
- Tier-3 `100,000p` build passes `< 120s` cold and `< 4 GiB` peak RSS (`< 1 GiB` target) with valid `<sitemapindex>` shards (`<= 50,000` URLs/file).
- `lib/modootoday/**/*.rb` remains 100% Ruby stdlib (`StdlibRequiresTest`).
- `LayoutTest` (`<= 12` files/dir, `<= 150` lines code, `<= 300` lines tests incl. `crates/`), `VersionTest`, `specfold check` (0/0), and `specfold guard public-surface` (0/0) all pass.
- Dual-stack compatibility preserved (`github-pages`, `jekyll39`, `jekyll4`) and independent verifier PASS with zero open P0/P1/P2 findings.
