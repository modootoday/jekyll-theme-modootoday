---
id: adr:modootoday/20261225070000
title: Wave-2 100k I/O, parallel audit, OutputCache, parallel check sharding, and transform crate
status: draft
created: 2026-12-25T07:00:00Z
updated: 2026-12-25T07:00:00Z
rel:
  governs: [crates, lib/jekyll_theme_modootoday/build, lib/modootoday/check/report, _includes/modootoday/markdown]
  depends_on: [adr:modootoday/20261219133600, plan:modootoday/20261225052000, adr:modootoday/20261225052001, adr:modootoday/20261225052002]
---

# Wave-2 100k I/O, parallel audit, OutputCache, parallel check sharding, and transform crate

## Context

Wave 1 delivered the 7-crate, 4-layer native build engine and verified `100,000p` Tier-3 builds under `120s` cold and `1 GiB` peak RSS. Profiling identified nine focused, non-breaking Wave-2 optimizations across Rust filesystem I/O, directory scanning, auditing, Ruby `NavCache` / `OutputCache`, parallel `modootoday-check`, and an L1 HTML component transform crate (`crates/jekyll-modootoday-transform/`) matching `_includes/modootoday/markdown/components.html`.

## Decision

Adopt nine bounded Wave-2 optimizations under Option A Jekyll-scoped naming (preserving `ABI_VERSION = 1`, `md-components v1`, Track A zero-plugin compatibility, and strict `#![forbid(unsafe_code)]` outside `crates/jekyll-modootoday-ffi/src/abi.rs`):

1. **`SafeRoot` verified-directory cache and direct `write_all`**:
   - Cache verified parent directories inside `SafeRoot` behind `RwLock<HashSet<PathBuf>>` while continuing to enforce leaf symlink and containment checks on every write.
   - Drop redundant `BufWriter` (64 KB) wrapping in favor of direct `write_all` on pre-rendered page buffers.
2. **Opt-in `flat_urls: bool` (`BuildConfig` / `jekyll-modootoday build --flat-urls`)**:
   - Write flat `<slug>.html` output files instead of `<slug>/index.html` directories when opted in, eliminating 100,000 ext4 directory inodes on ultra-scale builds.
   - Default remains `false` (pretty URLs unchanged).
3. **`emit_outputs` zero-clone, 3-way `rayon::join`, `HashMap` `DiskCache`, and `global_digest` skip**:
   - Avoid cloning global output buffers in `emit_outputs`; execute independent global output families in parallel via 3-way `rayon::join`.
   - Back `DiskCache` lookups with an in-memory `HashMap`, and skip rewriting global aggregate outputs when their computed `global_digest` matches the cached digest.
4. **`jekyll-modootoday-audit` config, `baseurl`, `name=` anchors, and parallel collect**:
   - Introduce `AuditConfig { site_dir, baseurl }`, stripping configured `baseurl` prefixes before local-link containment checks.
   - Recognize legacy `<a name="...">` fragment targets alongside `id="..."` attributes.
   - Parallelize directory file collection via `rayon` and replace linear membership scans with O(1) `HashSet` lookups.
5. **Parallel `scan.rs` directory walk**:
   - Parallelize source directory traversal via `rayon` while sorting collected entries deterministically before arena interning and cache keying.
6. **Ruby `NavCache` `baseurl` support**:
   - Remove the empty-`baseurl` early return in `lib/jekyll_theme_modootoday/build/nav_cache.rb`; normalize `baseurl` (stripping trailing `/`) and prepend it to rendered `href` values while keeping the `UNSAFE_HTML` guard and `CGI.escapeHTML` escaping intact.
7. **Ruby `OutputCache` full `page.output` cache**:
   - Store rendered HTML for non-aggregate layouts (`DiffCache.cacheable?(layout)`) under `.jekyll-cache/jekyll-theme-modootoday/v1/pages/` using atomic temp+rename writes and symlink checks.
   - Key entries on site-wide `templates_digest` (sorted `_layouts/**`, `_includes/**`, `_data/nav*`, `_data/i18n*`, `_config.yml`, theme version, `baseurl`) plus per-page `(rel, raw_content_sha256, front_matter_digest, build_index_slice_digest)` covering `twins[url]`, `backlinks[url]`, and `crumbs[url]`.
8. **HTML-file-chunk sharding in `modootoday-check --jobs=N`**:
   - Enhance `lib/modootoday/check/report/parallel.rb` to shard heavy HTML-scanning work across `N` workers with deterministic sorted merging, `EOFError` fail-closed handling, and sequential fallback where `fork` is unavailable, preserving byte-identical stdout, stderr, and exit code versus `--jobs=1`.
9. **Wave-2 8th crate `crates/jekyll-modootoday-transform/`**:
   - Add L1 crate `jekyll-modootoday-transform` (`#![forbid(unsafe_code)]`, depending only on L0 `jekyll-modootoday-core`, `serde`, and `serde_json`) implementing `alerts`, `badges`, `kbd`, and `figures` transforms matching `_includes/modootoday/markdown/components.html`.
   - Export 9th C-ABI symbol `jekyll_modootoday_transform_html` from `jekyll-modootoday-ffi` (`catch_unwind`, `ABI_VERSION = 1`, UTF-8 JSON envelope) and add the `transform` subcommand to `jekyll-modootoday-cli`.
   - Add a zero-cost fast-path guard in `_includes/modootoday/markdown/components.html` skipping alerts/badges/kbd/figure Liquid split loops when `include.native_transformed == true` or `page.mt_native_transformed == true` (leaving existing output unchanged when unset).

## Consequences

Cuts filesystem inode and I/O overhead on `100,000p` builds, unlocks parallel auditing and `baseurl` parity across both Rust and Ruby engines, adds safe full-page caching for Track B, and prepares native HTML component transforms for parity-verified Liquid bypass while keeping `crates/` pure-safe outside `ffi/src/abi.rs`.
