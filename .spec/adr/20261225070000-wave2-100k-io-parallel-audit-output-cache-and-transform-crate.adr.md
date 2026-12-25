---
id: adr:modootoday/20261225070000
title: Wave-2 100k I/O, parallel audit, OutputCache, parallel check sharding, and transform crate
status: active
created: 2026-12-25T07:00:00Z
updated: 2026-12-25T08:10:00Z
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

## Verified Benchmarks (Wave 1 vs Wave 2, 8 cores, Jekyll 4.4.1, Ruby 3.3.4, YJIT)

### Tier 3 (`native-stream:ffi`, `Fiddle .so`, 0 fallbacks)

| Scale / Mode | Wave-1 Cold | Wave-2 Cold | Wave-1 Warm (5p edit) | Wave-2 Warm (5p edit) | Peak RSS (W1 -> W2) | Audit (errors / warnings) |
| --- | --- | --- | --- | --- | --- | --- |
| `10k` pretty | `4.072s` | `4.092s` (`2,443.7 p/s`) | `0.336s` | `0.258s` (`38,713.6 p/s`) | `76.6 -> 77.5 MiB` | `8.27s` -> `0.456s` (`0 / 0`) |
| `10k` `--flat-urls` | n/a | `0.955s` (`10,466.4 p/s`) | n/a | `0.294s` (`34,057.1 p/s`) | `77.4 MiB` | `0.224s` (`0 / 0`) |
| `50k` pretty | `54.951s` | `53.163s` (`940.5 p/s`) | `2.583s` | `2.119s` (`23,597.7 p/s`) | `254.1 -> 240.1 MiB` | — |
| `50k` `--flat-urls` | n/a | `11.671s` (`4,284.2 p/s`) | n/a | `1.185s` (`42,210.3 p/s`) | `241.3 MiB` | — |
| `100k` pretty | `108.170s` | `112.599s` (`888.1 p/s`) | `3.383s` | `3.041s` (`32,884.1 p/s`) | `476.3 -> 442.5 MiB` | — |
| `100k` `--flat-urls` | n/a | `31.226s` (`3,202.4 p/s`) | n/a | `2.778s` (`35,996.1 p/s`) | `443.9 MiB` | `105.62s` (`0 / 0`, `100,001` files) |

Empirical ext4 observation: `--flat-urls` cuts `100,000p` cold build time `3.46x` (`108.170s` -> `31.226s`), while placing `200,000` flat files inside a single `docs/` directory causes `audit` to spend `105.62s` on single-directory ext4 dentries; sharding output subdirectories (for example `docs/00/..99/`) is recommended for future work.

### Real `docs/` (`405` pages, `baseurl: /jekyll-theme-modootoday`)

| Workload | Wave-1 | Wave-2 | Notes |
| --- | --- | --- | --- |
| Baseline (`build: false`) | `67.996s` | `66.473s` | No theme plugin |
| `build-ruby` (`index` + `nav_cache`) | `53.937s` | `51.000s` | `-23.3%` vs baseline; `0` HTML/CSS/XML/JSON diffs (`sw.js` hash only) |
| `OutputCache` cold (`diff_cache: true`) | n/a | `53.282s` | `oc_hits=0`, `oc_misses=324` |
| `OutputCache` warm (3-page edit) | n/a | `27.079s` | `oc_hits=321`, `oc_misses=3` (`99.1%` hit, `2.45x` vs baseline); `0` content diffs (`sw.js` hash only) |
| `hybrid-ffi` (`markdown: native`, `strict: true`) | `54.549s` | `51.546s` | Exit `0` |
| `modootoday-check --twins --rich-results` | `10.410s` -> `6.513s` | `9.608s` (`--jobs=1`) -> `6.331s` (`--jobs=4`) | `1.52x`, exact `0`-byte stdout/stderr diff |
| Native `jekyll-modootoday audit --baseurl` | `0.390s` | `0.438s` | `files=405`, `errors=0`, `warnings=0` (JSON-LD 1.1 `@graph` supported) |

## Implementation Fixes Captured During Verification

- Bounded `SafeRoot::verified_dirs` (`MAX_CACHED_DIRS = 4096`) and skipped already-cached prefix segments (`escape_html` moved to `crates/jekyll-modootoday-core/src/text.rs`) to eliminate `RwLock::write()` contention on pretty-URL builds and parallel audits.
- Added flat `.html` trailing-slash URL aliases in `crates/jekyll-modootoday-audit/src/runner.rs` and JSON-LD 1.1 `@graph` support in `crates/jekyll-modootoday-audit/src/jsonld.rs`.
- Fixed `NavCache#resolve_nav` to check `main-<page.lang>` before `main` and skip when `modootoday.versions.list` is populated.
- Excluded volatile Jekyll config keys (`time`, `source`, `destination`, etc.) from `OutputCache#compute_templates_digest` so warm rebuilds keep `99.1%` hit rates across runs.

## Consequences

Cuts filesystem inode and I/O overhead on `100,000p` builds (`31.226s` cold / `2.778s` warm with `--flat-urls`), speeds up parallel auditing (`10k` flat `0.224s`, `docs/` `0.438s` at `0/0`), delivers `2.45x` warm rebuilds on real `docs/` via `OutputCache`, and preserves `baseurl` + i18n parity across both Rust and Ruby engines while keeping `crates/` pure-safe outside `ffi/src/abi.rs`.
