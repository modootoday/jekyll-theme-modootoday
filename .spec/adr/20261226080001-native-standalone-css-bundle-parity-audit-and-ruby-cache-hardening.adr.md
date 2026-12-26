---
id: adr:modootoday/20261226080001
title: Native standalone precompiled CSS bundle, render/audit/serve/watch parity, and Ruby build-cache hardening
status: active
created: 2026-12-26T08:00:00Z
updated: 2026-12-26T08:35:00Z
rel:
  governs: [crates, lib/jekyll_theme_modootoday/build, lib/jekyll_theme_modootoday/native, script/assets, script/release/pack-native.rb, .github/workflows/release.yml]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261225052002, adr:modootoday/20261226032501]
---

# Native standalone precompiled CSS bundle, render/audit/serve/watch parity, and Ruby build-cache hardening

## Context

The Domain 1 exhaustive audit (47 items) confirmed that while `v2.10.0` emits full `--theme-shell` chrome, theme assets, and feeds without Jekyll, standalone builds still suffer blocking gaps:
- Raw Liquid-bearing `.scss` files are copied instead of compiled `.css`, causing 404s on every stylesheet.
- ES modules (`theme-toggle.js`, `search-keys.js`) are loaded as classic scripts, search DOM lacks `<ul>`/`data-*`, and `.mt-main` is absent.
- `search.html`, `404.html`, `llms-full.txt`, and `search-vec.json` are missing; `liquid_detect.rs`, `scan.rs`, `frontmatter.rs`, and `worker.rs` silently drop or stale-cache edge cases.
- `jekyll-modootoday-audit` blindly whitelists `/assets/` and lacks CSS/a11y/`--llms-budget`/`--freshness`/`--report=sarif` checks.
- Ruby `native_loader.rb` misses Windows `jekyll_modootoday.dll` / `.exe`, and `DiffCache`/`OutputCache` omit `lang`/`print`/`zoom`/`i18n`/gem `VERSION` from cache keys.
- `crates/jekyll-modootoday-render/src/` is at `12/12` files (`MAX_FILES = 12`).

## Decision

1. **Keep `ABI_VERSION = 1`, `#![forbid(unsafe_code)]` outside `ffi/src/abi.rs`, zero new Cargo deps, and `render/src/` at `12/12` files** (new render modules live under `render/src/standalone/`). All new serde fields use `#[serde(default)]`.
2. **Precompiled default CSS bundle**: compile theme `.scss` sheets once via Jekyll/Sass in `script/assets/css-bundle.rb` during `release.yml`'s `push` job, pass `--css-dir=` into `pack-native.rb` for all 4 native targets (recording SHA-256 entries in `manifest.json`), export `JEKYLL_MODOOTODAY_CSS_DIR` from `jekyll-modootoday-native path`, skip `.scss` in `assets.rs`, and copy precompiled `.css` via `--css-dir`.
3. **Standalone HTML/JS/page/index parity**: emit `type="module"` scripts, `<search class="mt-search" ...><form class="mt-search-form"></form><ul id="mt-search-results" hidden></ul></search>`, `.mt-main`, extra theme CSS sheets, `canonical`/`dir="rtl"`, `search.html`, `404.html`, `llms-full.txt`, non-duplicated `/<lang>/search.json`, and deterministic Int8 `emit_search_vectors` (`index/src/vectors.rs`, `--emit-vectors`). Harden `liquid_detect.rs`, `scan.rs`, `frontmatter.rs`, `worker.rs`, `cache.rs`, `digest.rs`, `footnotes.rs`, and `transform/src/`.
4. **Audit, `serve`, `watch` parity**: remove blind `/assets/` whitelist in `audit/src/links.rs`, decode UTF-8 percent paths, check cross-page `#id`/`#top`/`<img>`/`<script>`, upgrade `jsonld.rs`, add built-CSS, basic a11y, `--llms-budget`, `--freshness`, and `--report=sarif` checks. Expand `http_util.rs` MIME types, add SSE heartbeat/disconnect probe, serve built `404.html`, exclude nested `--dest` in `watch.rs`, and fix `args.rs` trailing value-less flags.
5. **Ruby build-engine & native-manager hardening**: fix Windows `dll`/`.exe` discovery and default cache lookup in `native_loader.rb`, add fallback reason telemetry and ancestor symlink checks, isolate `DiffCache`/`MarkdownBridge`/`OutputCache` keys by `lang`/`print`/`zoom`/`layout`/`i18n`/gem `VERSION`, add `--require-attest` and post-extract `manifest.json`/`doctor` checks in `lib/jekyll_theme_modootoday/native/`, and run `cargo test --workspace --offline` on all 4 targets in `release.yml`.

## Consequences

Running the standalone `jekyll-modootoday` binary with its release bundle produces a genuinely styled, interactive, searchable, audited documentation site with zero Jekyll/Ruby dependency while preserving `ABI_VERSION = 1` and eliminating silent Ruby cache collisions.
