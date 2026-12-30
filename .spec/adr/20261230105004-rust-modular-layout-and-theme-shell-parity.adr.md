---
id: adr:modootoday/20261230105004
title: "Rust directory decomposition and standalone --theme-shell webmcp, doc_feedback, and open_in parity"
status: active
created: 2026-12-30T10:50:00Z
updated: 2026-12-30T10:58:00Z
rel:
  governs: [crates/jekyll-modootoday-core/src, crates/jekyll-modootoday-cli/src, crates/jekyll-modootoday-render/src]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions, adr:modootoday/20261229104502, adr:modootoday/20261229104503]
---

# Rust directory decomposition and standalone `--theme-shell` parity

## Context

1. `crates/jekyll-modootoday-cli/src/` and `crates/jekyll-modootoday-render/src/` are both at the `12/12` direct-file limit, forcing cramped edits near `150L`.
2. In `v2.17.0`, standalone Rust `--theme-shell` left `SectionCtx.webmcp` hardcoded to `false` and lacked `doc_feedback` and `page_actions.open_in` parity with the Jekyll theme.

## Decision

1. Regroup `crates/jekyll-modootoday-cli/src/{http,http_resp,http_util}.rs` into `crates/jekyll-modootoday-cli/src/http/{mod,resp,util}.rs` and split `config_read.rs` into `crates/jekyll-modootoday-cli/src/config_read/{mod,yaml}.rs` (`cli/src/` -> 10 direct entries).
2. Regroup `crates/jekyll-modootoday-render/src/{theme_shell,theme_chrome,theme_nav}.rs` into `crates/jekyll-modootoday-render/src/theme/{mod,chrome,nav}.rs` with new `theme/{actions,feedback}.rs` (`render/src/` -> 11 direct entries, 9 `.rs` files).
3. Extend `BuildConfig` (`crates/jekyll-modootoday-core`), `SiteDefaults` / `config_read/`, `build_cfg.rs`, `digest.rs`, and `standalone/sections/mod.rs` with `#[serde(default)]` fields for `webmcp`, `doc_feedback` (`repo`/`labels`/`url`), and `page_actions.open_in` (`claude`, `chatgpt`, `perplexity`, `gemini`, `grok`).
4. Render matching zero-JS `.mt-feedback` aside (strict `owner/repo` or HTTPS URL without userinfo/whitespace/control chars, single-escaped, single `rel="noopener noreferrer" target="_blank"`, honoring page `doc_feedback: false`) and `open_in` links in `crates/jekyll-modootoday-render/src/theme/` while preserving `ABI_VERSION = 1`, `#![forbid(unsafe_code)]`, and zero new Cargo dependencies.

## Consequences

- Both saturated Rust directories drop to `<= 11` direct entries (`<= 9` `.rs` files) with headroom for clean modular growth.
- Standalone Rust builds reach feature parity with Liquid for `webmcp`, `doc_feedback`, and AI `open_in` links.
