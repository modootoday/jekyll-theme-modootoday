---
id: adr:modootoday/20261225052002
title: Modular Rust native workspace, Fiddle FFI ABI, CLI transport, and release bundles
status: active
created: 2026-12-25T05:20:02Z
updated: 2026-12-25T06:03:00Z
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
2. **Wave-1 7-crate, 4-layer acyclic DAG** (strict layer direction; Wave-2 `crates/jekyll-modootoday-transform/` deferred):
   - **L0**: `crates/jekyll-modootoday-core/` (`jekyll_modootoday_core`, `rlib`, `#![forbid(unsafe_code)]`) — shared types, errors, UTF-8 JSON envelope, deterministic sorting/hashing, and `u32` string/URL interner.
   - **L1** (depend only on L0):
     - `crates/jekyll-modootoday-markdown/` (`jekyll_modootoday_markdown`, `rlib`, `#![forbid(unsafe_code)]`) — `pulldown-cmark` GFM parser (`0.13.4`, offline-reproducible and smaller/faster than `comrak`), Kramdown compatibility adapter, lightweight Rouge wrapper for Wave 1, and optional `highlight` Cargo feature.
     - `crates/jekyll-modootoday-index/` (`jekyll_modootoday_index`, `rlib`, `#![forbid(unsafe_code)]`) — interned `u32` URL/string arena (~100 MiB for 100k graph) and precomputed `_data/build_index.json` schema v1 builder.
     - `crates/jekyll-modootoday-audit/` (`jekyll_modootoday_audit`, `rlib`, `#![forbid(unsafe_code)]`) — streaming bounded-RSS parallel structural/link/hygiene audit over 100,000+ built HTML files.
   - **L2** (depends on L0 + L1):
     - `crates/jekyll-modootoday-render/` (`jekyll_modootoday_render`, `rlib`, `#![forbid(unsafe_code)]`) — chunked parallel streaming pipeline (`rayon`, default 2,048 pages/chunk; target `< 1 GiB` peak RSS, ceiling `4 GiB` / `120s` cold) emitting `md-components v1` HTML shells and `.md` twins with buffered I/O, static asset copy, content-addressed disk diff cache (`mtime+size` fast-path + SHA-256 verification), automatic hybrid escape-hatch (`fallback_paths` for custom Liquid `{% ... %}` / `{{ ... }}` or non-theme layouts), Sitemaps 0.9 auto-sharded `<sitemapindex>` (`<= 50,000` URLs/file), section-sharded `llms-<section>.txt` (skipping monolithic `llms-full.txt` above threshold), and sharded search manifest / Pagefind-ready output.
   - **L3** (thin adapters, depend on L0–L2):
     - `crates/jekyll-modootoday-ffi/` (`jekyll_modootoday_ffi`, `cdylib` name `jekyll_modootoday` -> `lib/libjekyll_modootoday.{so,dylib}`): `unsafe` permitted **only** inside `src/abi.rs`, every exported boundary wrapped in `std::panic::catch_unwind`, `ABI_VERSION = 1`, UTF-8 JSON envelope, exporting 8 symbols:
       - `jekyll_modootoday_abi_version`
       - `jekyll_modootoday_version`
       - `jekyll_modootoday_free`
       - `jekyll_modootoday_render_markdown`
       - `jekyll_modootoday_render_batch`
       - `jekyll_modootoday_precompute_index`
       - `jekyll_modootoday_audit_site`
       - `jekyll_modootoday_build_site`
     - `crates/jekyll-modootoday-cli/` (`jekyll_modootoday_cli`, `[[bin]]` name `jekyll-modootoday` -> `bin/jekyll-modootoday`) — subcommands/flags: `build`, `batch`, `precompute`, `audit`, `--version`, and `--abi-version`.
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

## Measured Results (8 cores, release stripped `lto = "thin"`, `1.4 MiB` binary & `.so`)

Manifest-only `DiskCache` (`manifest.json` with `mtime_secs`, `mtime_nanos`, `size`, `sha256`, and page metadata/links — zero per-page cache JSON files; warm hits skip `.md` read, Markdown parse, and HTML rewrite) reduced `10k` warm from `8.022s` to `0.336s` (`23.9x`) and `50k` warm from `100.296s` to `2.583s` (`38.8x`).

| Pages | Transport | Cold time | Cold p/s | Warm (5p edit) | Warm p/s | Peak RSS | Sitemap shards |
| ---: | :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `1,000` | `native-stream:ffi` (`Fiddle .so`) | `0.169s` | `5,915.0` | `0.218s` | `4,589.6` | `37.8 MiB` | `1` |
| `10,000` | `native-stream:ffi` (`Fiddle .so`) | `4.072s` | `2,455.7` | `0.336s` | `29,755.4` | `76.6 MiB` | `1` |
| `10,000` | `native-stream:cli` (`jekyll-modootoday build`) | `10.058s` | `994.2` | `0.899s` | `11,125.9` | `32.1 MiB` (CLI) | `1` |
| `50,000` | `native-stream:ffi` (`Fiddle .so`) | `54.951s` | `909.9` | `2.583s` | `19,353.6` | `254.1 MiB` | `2` |
| `100,000` | `native-stream:ffi` (`Fiddle .so`) | `108.170s` | `924.5` | `3.383s` | `29,558.6` | `476.3 MiB` | `3` |

- `10,000`-page streaming `jekyll-modootoday audit`: **`8.27s`**, **`8.0 MiB`** peak RSS, `rc=0` (`files_scanned=10001`, `errors=0`, `warnings=0`).
- Real `docs/` (`405` pages) `jekyll-modootoday audit`: **`0.390s`** (`16.7x` faster than `modootoday-check --jobs=4`). Known Wave-1 gap: `jekyll-modootoday-audit` does not yet strip `baseurl` path prefixes or match full `modootoday-check` fragment rules.
- All `100,000`-page Tier-3 targets passed: cold `108.170s < 120s`, peak RSS `476.3 MiB < 1 GiB` target (`8.6x` under `4 GiB` ceiling), `fallback_count=0`, `3` valid Sitemaps 0.9 shards (`<= 50,000` URLs each).
- Zero `libruby` linkage (`ldd libjekyll_modootoday.so`: only `libgcc_s.so.1` and `libc.so.6`).
