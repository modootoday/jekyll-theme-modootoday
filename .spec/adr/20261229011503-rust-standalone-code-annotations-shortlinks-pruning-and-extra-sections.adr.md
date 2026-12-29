---
id: adr:modootoday/20261229011503
title: "Rust standalone code annotations, shortlink pruning/i18n/recursive guard, and showcase c: section parity"
status: active
created: 2026-12-29T01:15:00Z
updated: 2026-12-29T01:25:00Z
rel:
  governs: [crates/jekyll-modootoday-core, crates/jekyll-modootoday-render, crates/jekyll-modootoday-cli]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261228194502, adr:modootoday/20261229011502]
---

# Decision

Expand standalone `jekyll-modootoday` Rust parity without changing `ABI_VERSION = 1`, breaking `#![forbid(unsafe_code)]`, or adding Cargo dependencies.

## Changes

1. **Code annotations & line numbers in standalone `BuildConfig`:**
   - Add `#[serde(default)] pub code_annotations: bool` and `#[serde(default)] pub code_line_numbers: bool` to `BuildConfig`, parse them from `_config.yml` in `jekyll-modootoday-cli`, wire into `emit.rs` (`maybe_transform`), include in `digest.rs` (`global_digest`), and invalidate cached pages when toggled.
2. **Shortlinks hardening (`standalone/shortlinks.rs` + `pipeline.rs`):**
   - Prune removed `s/<old-id>/index.html` stubs on rebuild using `SafeRoot` (skipping symlinks and unrelated directories).
   - Recursively percent-decode targets (up to 3 passes) in `validate_target` to reject nested `%252e%252e` traversal.
   - Localize redirect heading and fallback link copy across core locales (`en`, `ko`, `ja`, `es`, `fr`, `de`, `zh-CN`, `zh-TW`, `ar`, fallback `en`).
3. **Additional native `c:` renderers (`standalone/sections_showcase.rs`):**
   - Implement `pricing`, `linkcards`, `params`, and `gallery` matching Liquid section markup and CSS classes verbatim, falling back to Jekyll for unsupported options.

## Consequences

- Closes the remaining standalone Rust parity gaps reported in `v2.15.0` audits.
- Stale shortlink redirects no longer linger in standalone `_site/s/`.
