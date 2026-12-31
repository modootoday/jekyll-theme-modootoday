---
id: adr:modootoday/20261231050005
title: Rust standalone shell parity for blog, hub, news, and home layouts
status: active
created: 2026-12-31T05:00:05Z
updated: 2026-12-31T13:15:00Z
rel:
  governs: [crates/jekyll-modootoday-render/src/theme, crates/jekyll-modootoday-core/src, crates/jekyll-modootoday-cli/src, _layouts/home.html, _layouts/hub.html, _layouts/blog.html, _layouts/news.html]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261230105004]
---

# Rust standalone shell parity for `blog`, `hub`, `news`, and `home` layouts

## Context

Verified baseline (`main` `89cf6a33`, `v2.20.0`):
- `crates/jekyll-modootoday-render/src/theme/` has **5/12 files** (`mod.rs` `126L`, `chrome.rs` `136L`, `actions.rs` `121L`, `nav.rs` `85L`, `feedback.rs` `99L`). Currently `--theme-shell` renders `doc` pages only.
- Target Liquid layouts and exact DOM/CSS contracts:
  - `_layouts/home.html` (`10L`): `mt-shell-wide mt-home`, optional hero (`hero.title`, `hero.text`, `hero.actions`), page body, post list (`blog/home-list.html`).
  - `_layouts/hub.html` (`16L`): `mt-dx mt-dx-hub` + `modootoday-docs-extra.css`, `article[aria-labelledby="mt-dx-title"]`, `ul.mt-dx-cards[role="list"]` (`cards: [{title, text, url}]`), `div.mt-dx-body`.
  - `_layouts/blog.html` (`31L`): `div.mt-blog[data-variant="list|grid|magazine"]` + `modootoday-blog.css`, breadcrumb, optional `header.mt-blog-intro.mt-doc`, subscribe block, post list (`featured` auto-true on `magazine`), `p.mt-archive-empty`, pager.
  - `_layouts/news.html` (`22L`): `div.mt-news` + `modootoday-blog.css`, optional `header.mt-news-masthead.mt-doc`, `p.mt-archive-empty`, category list mode OR front-page lead + secondary grid + latest list + category sections.

## Proposed Decision (Draft — v2.21.0 WP5)

1. **New modular subdirectory `crates/jekyll-modootoday-render/src/theme/layouts/` (`5/12` files, each `<= 150L`):**
   - `mod.rs`: layout dispatcher (`"home" | "hub" | "blog" | "news" | _`) + shared escaping, stylesheet linking (`modootoday-docs-extra.css` / `modootoday-blog.css`), and `image_dims` injection hooks.
   - `home.rs`: hero (`title`, `text`, `actions` with safe URL checks), body, optional post list (`list_title`, `show_excerpts`).
   - `hub.rs`: `mt-dx-hub` header, `mt-dx-cards` linked card grid, `mt-dx-body`.
   - `blog.rs`: `mt-blog[data-variant=...]`, `mt-blog-intro`, `featured` card handling, empty state, and deterministic pager.
   - `news.rs`: `mt-news-masthead`, lead story, secondary grid (default `4`), latest list (default `6`), beat/category sections, and single-category fallback list.
2. **Extend core metadata minimally (`crates/jekyll-modootoday-core/src`):**
   - Keep `ABI_VERSION = 1` and existing `BuildConfig` JSON compatibility via `#[serde(default)]` for optional layout fields (`layout`, `variant`, `featured`, `hero`, `cards`, `news_sections`, `secondary`, `latest`, `category`, `tag`).
   - Preserve strict CSP (`script-src 'self'; style-src 'self'`), `#![forbid(unsafe_code)]`, zero new Cargo dependencies.
3. **Golden Liquid-vs-Rust Parity Tests:**
   - Rust integration tests: `crates/jekyll-modootoday-render/tests/layout_parity_test.rs` (`<= 280L`) asserting DOM classes, ARIA attributes, escaping, `image_dims`, empty states, and strict CSP across all 4 layouts.
   - Ruby parity harness: `test/build_engine/layout_parity_test.rb` (`<= 250L`) comparing Liquid-rendered output vs native CLI `--theme-shell` output on shared fixtures (skipped gracefully when native binary absent, mandatory in CI `native Rust workspace & parity` job).

## Security & Governance Constraints

- Escape all front matter titles/descriptions/URLs via `escape_html` and reject `javascript:`/`data:` URLs in `hero.actions` and `hub.cards`.
- `#![forbid(unsafe_code)]`, zero new crates in `Cargo.toml`/`Cargo.lock`, every `.rs` source file `<= 150L`.
- `cargo fmt --all -- --check` and `cargo clippy --workspace --all-targets -- -D warnings` must pass cleanly.

## Verification Plan

- `cargo fmt --manifest-path crates/Cargo.toml --all -- --check`
- `cargo clippy --manifest-path crates/Cargo.toml --workspace --all-targets --offline -- -D warnings`
- `cargo test --manifest-path crates/Cargo.toml --workspace --offline`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/build_engine/layout_parity_test.rb`

## Status

Draft only. Ready for implementation in `v2.21.0` upon operator approval.
