---
id: adr:modootoday/20261225052002
title: Modular Rust native workspace, Fiddle FFI ABI, CLI transport, and release bundles
status: draft
created: 2026-12-25T05:20:02Z
updated: 2026-12-25T05:20:02Z
rel:
  governs: [.spec, .github/workflows, test/project, lib]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261221165343, adr:modootoday/20261225052001, sot:modootoday/governance-and-conventions]
---

# Modular Rust native workspace, Fiddle FFI ABI, CLI transport, and release bundles

## Context

Pure-Ruby Markdown parsing, cross-page indexing, and site auditing scale linearly with Ruby interpreter overhead. An optional, strictly isolated Rust native workspace provides high-throughput Markdown rendering, index precomputation, and auditing for Track B and local developer machines without adding native compilation to the Ruby gem install or requiring Rust for Track A classic GitHub Pages.

## Decision

1. **Virtual Cargo workspace (`crates/Cargo.toml`)**:
   - `[workspace.package] version` stays synchronized with `jekyll-theme-modootoday.gemspec` (enforced by `VersionTest`).
   - `publish = false` on all workspace crates; `crates/` is excluded from gem `spec.files` so RubyGems installs remain pure Ruby.
2. **Wave-1 6-crate, 3-layer acyclic DAG** (L1 depends only on L0; zero cycles; Wave-2 `crates/jekyll-modootoday-transform/` deferred):
   - **L0**: `crates/jekyll-modootoday-core/` (`jekyll_modootoday_core`, `rlib`, `#![forbid(unsafe_code)]`) — shared types, errors, UTF-8 JSON envelope, deterministic sorting/hashing.
   - **L1**: `crates/jekyll-modootoday-markdown/` (`jekyll_modootoday_markdown`, `rlib`, `#![forbid(unsafe_code)]`) — `comrak` GFM parser, Kramdown compatibility adapter, lightweight Rouge wrapper for Wave 1, and optional `highlight` Cargo feature.
   - **L1**: `crates/jekyll-modootoday-index/` (`jekyll_modootoday_index`, `rlib`, `#![forbid(unsafe_code)]`) — precomputed `_data/build_index.json` schema v1 builder.
   - **L1**: `crates/jekyll-modootoday-audit/` (`jekyll_modootoday_audit`, `rlib`, `#![forbid(unsafe_code)]`) — fast structural/link/hygiene audit primitives.
   - **L2**: `crates/jekyll-modootoday-ffi/` (`jekyll_modootoday_ffi`, `cdylib` name `jekyll_modootoday` -> `lib/libjekyll_modootoday.{so,dylib}`): `unsafe` permitted **only** inside `src/abi.rs`, every exported boundary wrapped in `std::panic::catch_unwind`, `ABI_VERSION = 1`, UTF-8 JSON envelope, exporting:
     - `jekyll_modootoday_abi_version`
     - `jekyll_modootoday_version`
     - `jekyll_modootoday_free`
     - `jekyll_modootoday_render_markdown`
     - `jekyll_modootoday_render_batch`
     - `jekyll_modootoday_precompute_index`
     - `jekyll_modootoday_audit_site`
   - **L2**: `crates/jekyll-modootoday-cli/` (`jekyll_modootoday_cli`, `[[bin]]` name `jekyll-modootoday` -> `bin/jekyll-modootoday`) — subcommands/flags: `batch`, `precompute`, `audit`, `--version`, and `--abi-version`.
3. **Transport selection and environment overrides**:
   - Loaded via stdlib Ruby `Fiddle` (`ffi`) or subprocess (`cli`) with `transport: auto` preferring FFI when available and falling back to CLI, then pure Ruby (unless strict mode is requested).
   - Environment variables: `JEKYLL_MODOOTODAY_LIB`, `JEKYLL_MODOOTODAY_BIN`, `JEKYLL_MODOOTODAY_TRANSPORT`, and `JEKYLL_MODOOTODAY_REQUIRE_NATIVE`.
4. **GitHub Release bundles and supply-chain verification**:
   - Archive name: `jekyll-theme-modootoday-native-v<SEMVER>-<os>-<arch>.tar.gz` plus `.sigstore.json` attestation bundle and combined `LC_ALL=C`-sorted `SHA256SUMS`.
   - Supported tuples: `linux-x86_64`, `linux-aarch64`, `darwin-arm64`, and `darwin-x86_64`.
   - Internal archive layout: `bin/jekyll-modootoday`, `lib/libjekyll_modootoday.{so,dylib}`, and `manifest.json` (version, ABI version, target tuple, SHA-256 checksums).
5. **Governance and caps**:
   - Extend `LayoutTest` to enforce `<= 12` tracked files per directory, `<= 150` lines for `crates/*/src/**/*.rs`, and `<= 300` lines for `crates/*/tests/**/*.rs`.
   - Extend `VersionTest` to verify `crates/Cargo.toml` matches the gemspec version.

## Consequences

Delivers an auditable, memory-safe, cleanly decoupled native workspace with verifiable release provenance while keeping gem installs pure Ruby and Track A classic GitHub Pages unaffected.
