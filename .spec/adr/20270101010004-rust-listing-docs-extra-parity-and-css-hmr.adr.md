---
id: adr:modootoday/20270101010004
title: Rust standalone shell parity for directory, archive, changelog, roadmap and typed SSE CSS hot-reload
status: active
created: 2027-01-01T01:00:04Z
updated: 2027-01-01T01:00:04Z
rel:
  governs: [crates/jekyll-modootoday-core/src/layout.rs, crates/jekyll-modootoday-render/src/theme, crates/jekyll-modootoday-cli/src]
  depends_on: [adr:modootoday/20261230105004, adr:modootoday/20261231050005]
---

# Rust standalone shell parity (`directory`, `archive`, `changelog`, `roadmap`) and CSS HMR

## Context

Verified baseline (`main` `44ccea14`, `v2.21.0`):
- `crates/jekyll-modootoday-render/src/theme/layouts/` (`7/12` files) supports `home`, `hub`, `blog`, `news`, and `post` under `--theme-shell`. Four documentation/listing layouts (`directory`, `archive`, `changelog`, `roadmap`) remain unsupported and fall back to Liquid detection.
- `crates/jekyll-modootoday-cli/src/http/util.rs` (`132L`) and `watch.rs` (`146L`) use an `AtomicU64` generation counter that always broadcasts `data: reload\n\n`, forcing a full browser page reload even when only `.css`/`.scss` files changed.

## Decision

1. **Extend core metadata with zero ABI break (`crates/jekyll-modootoday-core/src/layout.rs`, `<= 150L`, `ABI_VERSION = 1`):**
   - Add optional `#[serde(default)]` structs: `DirectoryItem`, `ChangelogRelease`, and `RoadmapItem`.
   - Add optional `#[serde(default)]` fields on `PageLayoutMeta`: `archive_by`, `filter`, `preset`, `directory_items`, `releases`, and `roadmap_items`.
   - Existing serialized JSON payloads remain 100% compatible without bumping `ABI_VERSION`.
2. **Add two cohesive layout modules (`crates/jekyll-modootoday-render/src/theme/layouts/`, `9/12` files, each `<= 150L` post-`cargo fmt`):**
   - `listing.rs`:
     - `directory`: `mt-shell-wide mt-dir-page`, card grid, `data-preset`/`data-filter` hooks, safe URL filtering (rejecting `javascript:`, `data:`, `vbscript:`, userinfo `@`, and control chars), deterministic empty state.
     - `archive`: `archive: tags | categories | years` grouped deterministically from `posts`, with empty state.
   - `docs_extra.rs`:
     - `changelog`: `mt-dx mt-dx-changelog`, `header.mt-dx-head`, `section.mt-dx-release`, Keep-a-Changelog sections (`added`, `changed`, `fixed`, `removed`, `security`) with `<time datetime>`.
     - `roadmap`: `mt-dx mt-dx-roadmap`, three columns (`now`, `next`, `later`) with `.mt-dx-count`.
   - Wire into `layouts/{mod,parse}.rs`, `liquid_detect.rs` (allow all 4 layouts when `theme_shell == true` and body contains no Liquid), and `theme/actions.rs` (`extra_css_for_layout`: `directory` -> `modootoday-directory.css`, `changelog`/`roadmap` -> `modootoday-docs-extra.css`, `archive` -> `modootoday-blog.css`).
3. **Typed SSE CSS hot-reload (`crates/jekyll-modootoday-cli/src/{serve,watch,http/mod,http/util}.rs`, each `<= 150L` post-`cargo fmt`):**
   - Pack `(gen << 1) | css_only_bit` in the existing `AtomicU64` (zero extra locks or atomics).
   - Add `pub(crate) fn is_css_only_change(prev: &[SnapEntry], next: &[SnapEntry]) -> bool` in `watch.rs`, returning `true` iff the symmetric diff of changed paths is non-empty and every changed path ends with `.css` or `.scss` (case-insensitive).
   - Update `serve_sse` in `http/util.rs` to emit `data: css\n\n` when `css_only_bit == 1`, else `data: reload\n\n`.
   - Update `RELOAD_JS` to hot-swap `<link rel="stylesheet">` `href` query stamps (`mt_hmr=<ts>`, replacing any existing `mt_hmr`) in place on `css` events without full page reload, and call `location.reload()` on `reload` events.

## Security & Governance Constraints

- `#![forbid(unsafe_code)]`; zero new Cargo dependencies.
- Escape all untrusted front matter values and reject dangerous schemes, userinfo, and control characters in rendered links.
- Strict CSP parity: zero inline `<script>` or `style=` attributes on rendered layouts; warm-cache `CachedPageMeta.post` preserved across incremental rebuilds.
- Every `.rs` source file `<= 150L` after `cargo fmt`; every test file `<= 300L`.

## Verification Plan

- `cargo fmt --manifest-path crates/Cargo.toml --all -- --check`
- `cargo clippy --manifest-path crates/Cargo.toml --workspace --all-targets --offline -- -D warnings`
- `cargo test --manifest-path crates/Cargo.toml --workspace --offline`
- `cargo build --manifest-path crates/Cargo.toml -p jekyll-modootoday-cli --offline`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/build_engine/layout_parity_test.rb`

## Status

Draft. Pending implementation on `v222/rust` and independent verification.
