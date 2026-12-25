---
id: adr:modootoday/20261225093500
title: Wave-3 v2.6.0 zero-residual finish (TransformBridge, Document OutputCache, render baseurl, 3-target release matrix)
status: active
created: 2026-12-25T09:35:00Z
updated: 2026-12-25T09:57:00Z
rel:
  governs: [crates, lib/jekyll_theme_modootoday/build, script/release, .github/workflows/release.yml, docs/guides/upgrade.md]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261225052001, adr:modootoday/20261225052002, adr:modootoday/20261225070000]
---

# Wave-3 v2.6.0 zero-residual finish

## Context

Wave 1 and Wave 2 delivered the 8-crate, 4-layer native build engine and verified `100,000p` Tier-3 builds (`31.226s` cold / `2.778s` warm with `--flat-urls`) plus `OutputCache` warm `docs/` rebuilds (`27.079s`). A pre-release zero-residual review against `sot:modootoday/governance-and-conventions` surfaced six concrete gaps that should close before tagging `v2.6.0`:

1. `crates/jekyll-modootoday-transform` and the `jekyll_modootoday_transform_html` C-ABI symbol are built and tested, yet Ruby `MarkdownBridge` does not invoke them to trigger `_includes/modootoday/markdown/components.html`'s `mt_native_transformed` fast-path.
2. `OutputCache` only caches `Jekyll::Page` (`.md`) and excludes `Jekyll::Document` (posts and output-collection documents).
3. `crates/jekyll-modootoday-render` does not propagate `BuildConfig.baseurl` into the HTML shell twin link, `sitemap.xml`, or `llms.txt`, and `SafeRoot::read_utf8` runs a redundant `fs::metadata` syscall after `lstat_ok`.
4. `.github/workflows/release.yml` only builds `linux-x86_64`, and `script/release/pins.rb` updates `crates/Cargo.toml` without keeping `crates/Cargo.lock` synchronized for `cargo build --locked`.
5. No automated dry-run test verifies `pages.yml.erb` + `pages-native.yml.erb` under `v2.6.0` or deterministic `pack-native.rb` archive generation.
6. `docs/guides/upgrade.{md,ko.md,ja.md}` lacks the `2.5 -> 2.6` row.

## Decision

Close all six items without breaking `ABI_VERSION = 1`, `md-components v1`, Track A plugin-free compatibility, or Option A naming (`#![forbid(unsafe_code)]` outside `crates/jekyll-modootoday-ffi/src/abi.rs`):

1. **`TransformBridge` wired into `MarkdownBridge`**:
   - Add `lib/jekyll_theme_modootoday/build/transform_bridge.rb` supplying localized labels (`site.data["i18n"]` + theme `i18n/<lang>.yml` fallback) and canonical 16px SVG callout icons matching `_includes/modootoday/brand/icon.html`.
   - Bypass native transform transparently when `zoom: true` (site or page), when the site shadows `_includes/modootoday/brand/icon.html` or `_includes/modootoday/markdown/components.html`, or for non-`.md` / aggregate layouts.
   - Namespace `DiffCache` as `native-tx:<transport>` when active and set `doc.data["mt_native_transformed"] = true` on both cache misses and hits for eligible docs.
2. **`OutputCache` support for `Jekyll::Document`**:
   - Extend `OutputCache#cacheable?` to include writable `.md` `Jekyll::Document` entries (skipping empty, `SKIP_EXTRA`, and `DiffCache::SKIP_LAYOUTS`).
   - Include `collection`, `previous` (`[url, title]`), and `next` (`[url, title]`) in the cache key slice while normalizing `Jekyll::Document` values shallowly to prevent circular serialization.
3. **Rust `BuildConfig.baseurl`, L2 `render` transform fast-path, and `SafeRoot::read_utf8` syscall cut**:
   - Add `#[serde(default)] pub baseurl: String` to `BuildConfig` and `CachedPageMeta` (invalidating cache and `global_digest` on toggle).
   - Add `emit_llms_shards_with_baseurl` in `jekyll-modootoday-index` and prefix HTML twin `<link>`, `sitemap.xml` `<loc>`, and `llms.txt` URLs with normalized `baseurl`.
   - Add `jekyll-modootoday-transform` (L1) as a dependency of `jekyll-modootoday-render` (L2) and apply it when rendered HTML contains `[!`, `status:`, `tag:`, `kbd:`, or `<p><img `.
   - Return `(PathBuf, Option<fs::Metadata>)` from `SafeRoot::check_target` so `read_utf8` reuses the `lstat_ok` metadata instead of calling `fs::metadata` twice.
   - Accept `--baseurl=PREFIX` in `jekyll-modootoday build`.
4. **3-target `release.yml` matrix, `pack-native.rb`, and `Cargo.lock` sync**:
   - Add pure-stdlib deterministic packer `script/release/pack-native.rb` (`linux-x86_64`, `linux-arm64`, `macos-arm64`, sorted entries, `mtime = 0`).
   - Split `.github/workflows/release.yml` into `push`, `native` matrix (`ubuntu-24.04`, `ubuntu-24.04-arm`, `macos-15`), and `publish-release` merging unified `SHA256SUMS` and all 4 Sigstore bundles.
   - Sync `jekyll-modootoday-*` package versions in `crates/Cargo.lock` inside `Release::Pins.bump` and assert lockfile parity in `VersionTest`.
5. **Automated Wave-3 tests (`test/build_engine/wave3_build_test.rb`)**:
   - Cover `TransformBridge` parity and zoom opt-out, `OutputCache` `Jekyll::Document` caching and neighbor invalidation, deterministic `pack-native.rb`, and `pages.yml.erb` + `pages-native.yml.erb` rendering at `2.6.0`.
6. **Upgrade guides (`2.5 -> 2.6`) and measured verification**:
   - Add the `2.5 -> 2.6` row and summary bullet to `docs/guides/upgrade.{md,ko.md,ja.md}` and update `roadmap` and `print-academic-and-scale` EN/KO/JA docs with Wave-3 measurements.

## Verified Wave-3 Measurements (8 cores, Jekyll 4.4.1, Ruby 3.3.4, YJIT)

- Real `docs/` (`405` pages, `baseurl: /jekyll-theme-modootoday`):
  - `OutputCache` (now including writable `.md` `Jekyll::Document` posts/collections + `{"o","c"}` restore): cold `50.643s` (`0/334`, +10 posts vs Wave-2 `324`) -> warm 2 guides + 1 post edit **`25.080s`** (`331/3` = **`99.1%` hit**, **`2.65x`** vs baseline `66.473s`); `diff -rq out-edit-off out-warm` shows **0 HTML/CSS/XML/JSON diffs** (only `sw.js` build hash).
  - `hybrid-tx` (`markdown: native`, `strict: true`, `TransformBridge` active in `:pre_render` with exact-SHA guard and `pulldown-cmark` blockquote indent normalization on fallback): `46.178s`–`51.489s`, `tx_docs=395`, `modootoday-check --twins` **`OK (405 pages)` (`exit=0`)**.
- Tier-3 `10k --flat-urls --baseurl=/sub` (after `SafeRoot::read_utf8` redundant `stat` cut + `emit_llms_shards_with_baseurl`): build **`1.745s`**, `audit --baseurl=/sub` **`0.504s`** (`files=10001`, **`errors=0`**, **`warnings=0`**), twin `href="/sub/index.md"`, sitemap `<loc>https://example.com/sub/</loc>`.

## Consequences

Brings `v2.6.0` to zero-residual completion: `hybrid-ffi` exercises the native transform fast-path end to end, `OutputCache` accelerates blog/newsroom/release-note rebuilds alongside docs pages, Tier-3 streaming supports GitHub Pages `baseurl` subpaths, ARM64 Linux and Apple Silicon macOS receive attested native bundles, and `upgrade.{md,ko.md,ja.md}` stays aligned with `v2.6.0`.
