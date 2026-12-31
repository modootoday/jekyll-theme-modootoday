---
id: adr:modootoday/20261231050005
title: Rust standalone shell parity for blog, hub, news, and home layouts
status: draft
created: 2026-12-31T05:00:05Z
updated: 2026-12-31T05:00:05Z
rel:
  governs: [crates/jekyll-modootoday-render/src/theme, crates/jekyll-modootoday-cli]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261230105004]
---

# Rust standalone shell parity for `blog`, `hub`, `news`, and `home` layouts

## Context

The Rust standalone `--theme-shell` renderer delivers high-speed builds for `doc` pages, yet large blogs, newsrooms, help centers, and portals still fall back to Ruby/Liquid rendering for `blog`, `hub`, `news`, and `home` layouts.

## Proposed Decision (Draft — Deferred to v2.21.0+)

1. Extend `crates/jekyll-modootoday-render/src/theme/` with modular renderers for `home` (hero + CTA + post list), `hub` (card grid), `blog` (grid/list/magazine pagination), and `news` (lead + beat sections).
2. Add a shared Liquid-vs-Rust golden HTML parity test suite across all four layouts plus `image_dims` and `strict CSP` assertions.
3. Preserve `#![forbid(unsafe_code)]`, `<= 150` lines per `.rs` file, and zero new Cargo dependencies.

## Status

Draft only. No implementation code in `v2.20.0`.
