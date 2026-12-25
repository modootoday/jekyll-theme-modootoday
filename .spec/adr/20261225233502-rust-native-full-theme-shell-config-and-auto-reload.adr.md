---
id: adr:modootoday/20261225233502
title: Rust native full theme-shell chrome, _config.yml metadata reader, and strict-CSP loopback auto-reload
status: active
created: 2026-12-25T23:36:41Z
updated: 2026-12-25T23:50:00Z
rel:
  governs: [crates/jekyll-modootoday-core, crates/jekyll-modootoday-render, crates/jekyll-modootoday-cli]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261225052002, adr:modootoday/20261225185502]
---

# Rust native full theme-shell chrome, _config.yml metadata reader, and strict-CSP loopback auto-reload

## Context

`v2.8.0` shipped opt-in `--theme-shell` (`theme_shell.rs`) and loopback `jekyll-modootoday serve` with `/__mt_reload` SSE. However, `--theme-shell` currently renders only a minimal `<header>` + `<article>`, ignores `_config.yml` metadata (`title`, `lang`, `baseurl`, `modootoday.preset`), omits sidebar navigation, right-hand TOC, breadcrumbs, prev/next pagination, footer, and theme-toggle scripts, and `serve` does not inject a strict-CSP client script to subscribe to `/__mt_reload`.

## Decision

1. **Zero-new-dep `_config.yml` metadata reader**: add `preset: String` (`#[serde(default)]`) to `BuildConfig` while keeping `ABI_VERSION = 1` and `#![forbid(unsafe_code)]`. Read top-level `title:`, `lang:`, `baseurl:`, and `modootoday.preset:` from `_config.yml` via a minimal pure-safe reader (`config_read.rs`) as defaults whenever `--title`, `--lang`, `--baseurl`, or `--preset` CLI flags are omitted on `build`, `watch`, and `serve`.
2. **Full strict-CSP `--theme-shell` chrome**: split helpers into `theme_shell.rs` and `theme_chrome.rs` (each `<= 150L`). Reuse 1-pass headings extracted by `jekyll-modootoday-markdown::extract` for right-hand `<aside class="mt-toc">` (`h2`/`h3`, shown when `>= 2` headings). Build a deterministic sorted site navigation index in `pipeline.rs` when `cfg.theme_shell` is true to emit left `<aside class="mt-sidebar">` (`aria-current="page"`), `<nav class="mt-breadcrumb">` for nested pages, `<nav class="mt-pagination">` (prev/next), and `<footer class="mt-footer">` with `/llms.txt`. Allowlist presets (`editorial|product|stage|studio|terminal`) for `data-preset` and preset CSS `<link>`. Wire external `theme-init.js`, `theme-toggle.js`, and `search-keys.js` with zero inline `<script>` tags or `style=` attributes.
3. **Loopback-only strict-CSP auto-reload client**: serve `/__mt_reload.js` from `http.rs` (connects to `EventSource('/__mt_reload')` and reloads on `reload`, strict CSP `script-src 'self'`). Inject `<script src="/__mt_reload.js" defer></script>` before `</body>` only in loopback HTTP responses, never writing it into `_site/` artifacts. Keep all loopback binding, traversal, symlink, bounded-read, and connection-cap invariants.

## Consequences

Turns the optional Rust engine from a minimal HTML wrapper into a practical standalone preview and large-site publishing shell for 10k+ page documentation sites without introducing external Cargo dependencies or breaking `ABI_VERSION = 1`.
