---
id: plan:modootoday/20261225052000
title: Dual-track build engine and modular native Rust workspace
status: draft
created: 2026-12-25T05:20:00Z
updated: 2026-12-25T05:20:00Z
rel:
  governs: [.spec, lib, _includes/modootoday/lookup, lib/modootoday/stubs, lib/modootoday/check/report, .github/workflows, test/project]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions, sot:modootoday/modularity-and-extensibility, adr:modootoday/20261221163516, adr:modootoday/20261221165343]
---

# Dual-track build engine and modular native Rust workspace

## Goal

Speed up both Track A (classic GitHub Pages, zero custom plugins) and Track B (GitHub Pages Actions / Jekyll 4) builds with byte-identical fallback parity, using a strictly layered Jekyll-scoped native Rust workspace (`crates/`) loaded cleanly through Ruby `Fiddle` FFI or CLI subprocess fallback (`adr:modootoday/20261225052001`, `adr:modootoday/20261225052002`).

## Option A Naming Table

| Surface | Canonical Name |
| --- | --- |
| Cargo workspace | `crates/Cargo.toml` (`publish = false`, excluded from gem) |
| L0 core crate | `crates/jekyll-modootoday-core/` (`jekyll_modootoday_core`, `rlib`) |
| L1 markdown crate | `crates/jekyll-modootoday-markdown/` (`jekyll_modootoday_markdown`, `rlib`) |
| L1 index crate | `crates/jekyll-modootoday-index/` (`jekyll_modootoday_index`, `rlib`) |
| L1 audit crate | `crates/jekyll-modootoday-audit/` (`jekyll_modootoday_audit`, `rlib`) |
| L2 FFI crate / cdylib | `crates/jekyll-modootoday-ffi/` -> `lib/libjekyll_modootoday.{so,dylib}` |
| L2 CLI crate / binary | `crates/jekyll-modootoday-cli/` -> `bin/jekyll-modootoday` |
| Ruby Track B plugin | `lib/jekyll_theme_modootoday/build/` (via `lib/jekyll-theme-modootoday.rb`) |
| Precomputed index | `_data/build_index.json` (schema v1) |
| Page diff cache | `.jekyll-cache/jekyll-theme-modootoday/v1/` |
| Release archive | `jekyll-theme-modootoday-native-v<SEMVER>-<os>-<arch>.tar.gz` |
| Environment overrides | `JEKYLL_MODOOTODAY_{LIB,BIN,TRANSPORT,REQUIRE_NATIVE}` |

## Wave-1 6-Crate, 3-Layer Acyclic DAG

- **L0**: `jekyll-modootoday-core` (no workspace dependencies).
- **L1**: `jekyll-modootoday-markdown`, `jekyll-modootoday-index`, `jekyll-modootoday-audit` (each depends only on L0; zero L1-to-L1 edges).
- **L2**: `jekyll-modootoday-ffi` (`cdylib`), `jekyll-modootoday-cli` (`bin`) (depend on L0 and L1).
- **Deferred Wave-2 crate (not created in Wave 1)**: `crates/jekyll-modootoday-transform/` for optional post-build HTML/asset transforms.

## Work Packages (WP0–WP5)

- **WP0 — Spec-First canonicalization**: this master plan, ADRs `20261225052001`-`20261225052002`, and `sot:modootoday/governance-and-conventions` updates.
- **WP1 — Pure-Ruby build engine & Liquid O(1) index** (`adr:modootoday/20261225052001`): `modootoday.build` schema, `_data/build_index.json` schema v1, Liquid O(1) lookup fast paths with byte-identical fallback, Track B plugin under `lib/jekyll_theme_modootoday/build/`, safe page-level diff cache, `modootoday-stubs --precompute`, and `modootoday-check --jobs=N`.
- **WP2 — Modular Rust workspace (6 crates)** (`adr:modootoday/20261225052002`): Cargo workspace, L0/L1/L2 crates, `#![forbid(unsafe_code)]` outside `ffi/src/abi.rs`, `ABI_VERSION = 1`, UTF-8 JSON envelope, unit tests.
- **WP3 — Ruby Fiddle FFI & CLI bridge**: `NativeLoader` (`auto|ffi|cli`), fail-closed `JEKYLL_MODOOTODAY_REQUIRE_NATIVE`, `MarkdownBridge` integration, zero non-stdlib dependencies in `lib/modootoday/`.
- **WP4 — CI, release bundles & governance**: cross-compile matrix (`linux-x86_64`, `linux-aarch64`, `darwin-arm64`, `darwin-x86_64`), Sigstore provenance + `LC_ALL=C`-sorted `SHA256SUMS`, `LayoutTest` caps for `crates/`, `VersionTest` workspace version sync.
- **WP5 — 4-way benchmark matrix, parity & verification**: measure cold and warm wall time, peak RSS, and byte-identical HTML parity across:
  1. `150p` synthetic site
  2. `1,000p` synthetic site
  3. `5,000p` synthetic site
  4. Real `docs/` site (`345p`)
  Compare baseline Ruby vs Ruby index/diff-cache vs CLI transport vs Fiddle FFI transport.

## Zero-Residual Exit Criteria

- All WP0–WP5 items complete with zero deferred Wave-1 residuals.
- Byte-identical HTML parity confirmed across pure Liquid, Ruby build engine, CLI transport, and FFI transport.
- `lib/modootoday/**/*.rb` remains 100% Ruby stdlib (`StdlibRequiresTest`).
- `LayoutTest` (`<= 12` files/dir, `<= 150` lines code, `<= 300` lines tests incl. `crates/`), `VersionTest`, `specfold check` (0/0), and `specfold guard public-surface` (0/0) all pass.
- Dual-stack compatibility preserved (`github-pages`, `jekyll39`, `jekyll4`) and independent verifier PASS with zero open P0/P1/P2 findings.
