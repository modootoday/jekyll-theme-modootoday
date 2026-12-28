---
id: adr:modootoday/20261228194502
title: "Expand Rust standalone engine with extra c: sections and deterministic shortlink redirects"
status: active
created: 2026-12-28T19:45:00Z
updated: 2026-12-28T19:50:00Z
rel:
  governs: [crates/jekyll-modootoday-render]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261227203501, adr:modootoday/20261227203505]
---

# Decision

Expand the optional pure-safe Rust standalone engine (`ABI_VERSION = 1`, `#![forbid(unsafe_code)]`, zero new Cargo dependencies) to render five additional `c:` section types and emit deterministic `/s/<id>/index.html` redirect pages from `_data/shortlinks.yml`.

## Changes

1. `crates/jekyll-modootoday-render/src/standalone/sections_extra.rs` (wired into `sections.rs`, `section_parse.rs`, and `mod.rs`):
   - Support `filetree` (including `collapse: true` / `open: true` `<details><summary>` markup matching Liquid), `details` (including optional `exclusive:` `name`), `quote`, `cta`, and `timeline`.
   - Keep strict fallback to Jekyll when unsupported section options or dynamic Liquid tags are present.
2. `crates/jekyll-modootoday-render/src/standalone/shortlinks.rs` (wired into `pipeline.rs`):
   - Read `_data/shortlinks.yml` through safe root containment, rejecting symlinks, path traversal, protocol-relative `//`, and control characters.
   - Emit deterministic static `/s/<id>/index.html` redirect stubs matching `modootoday-stubs --shortlinks`.
   - Include the `shortlinks` file digest in `global_digest` warm-cache invalidation.

## Consequences

- Fewer pages fall back from the standalone Rust renderer to Jekyll when using common documentation and landing sections.
- Sites using `_data/shortlinks.yml` keep full `/s/<id>/` parity in standalone Rust builds.
