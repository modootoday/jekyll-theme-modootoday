---
id: adr:modootoday/20261226032501
title: Rust native zero-Jekyll standalone asset copying and feed/robots emission
status: active
created: 2026-12-26T03:24:32Z
updated: 2026-12-26T03:35:30Z
rel:
  governs: [crates/jekyll-modootoday-core, crates/jekyll-modootoday-index, crates/jekyll-modootoday-render, crates/jekyll-modootoday-cli]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261225052002, adr:modootoday/20261225233502]
---

# Rust native zero-Jekyll standalone asset copying and feed/robots emission

## Context

In `v2.9.0`, `--theme-shell` emits full strict-CSP documentation chrome (`sidebar`, `toc`, `breadcrumb`, `pagination`, `footer`, presets, theme toggle) and `serve` injects `/__mt_reload.js`. However, running `jekyll-modootoday build` or `serve` without a prior Jekyll build still leaves theme CSS/JS assets missing (`404`) and omits `feed.xml`, `feed.json`, and `robots.txt`.

## Decision

1. **Keep `render/src/` at `12/12` files, `ABI_VERSION = 1`, `#![forbid(unsafe_code)]`, and zero new Cargo dependencies**: add `#[serde(default)] pub theme_root: Option<String>` and `#[serde(default)] pub emit_feeds: bool` to `BuildConfig`.
2. **Incremental safe theme + site asset copying (`render/src/assets.rs`)**: add `copy_theme_and_site_assets(theme_root, src_root, dest_root)` copying `theme_root/assets/` first and `src_root/assets/` second (site overrides win). Skip symlinks and path escapes; skip copying unchanged files comparing `(len, modified)` so warm builds stay `< 0.3s`. Wire `--theme-root=DIR` on `build`, `watch`, and `serve` (auto-detecting local theme root when `--theme-shell` is set and `_includes/modootoday/version.html` exists).
3. **Pure-safe native feeds & robots (`index/src/feeds.rs`)**: deterministically generate `feed.xml` (Atom 1.0), `feed.json` (JSON Feed 1.1), and `robots.txt` (with `Sitemap:`) from the built page index (capped at 50 entries, respecting `baseurl` and `site_url`). Enable with `--emit-feeds` (or implicitly with `--theme-shell` unless `--no-feeds` is passed), skipping rewrites on warm runs via `global_digest`.

## Consequences

Enables true zero-Jekyll standalone publishing and live preview of 10k–100k page documentation sites from a single Rust binary while keeping warm builds under `0.3s` and preserving `ABI_VERSION = 1`.
