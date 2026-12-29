---
id: adr:modootoday/20261229104503
title: "Complete standalone Rust static c: section parity and submodule reorganization"
status: active
created: 2026-12-29T10:45:00Z
updated: 2026-12-29T11:10:00Z
rel:
  governs: [crates/jekyll-modootoday-render, crates/jekyll-modootoday-cli]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261229011503, sot:modootoday/governance-and-conventions]
---

# Decision

Reorganize the standalone Rust section renderers into a `sections/` subdirectory to restore directory-cap headroom, and implement the final 5 static `c:` components (`install`, `subscribe`, `tabs`, `accordion`, `split`) for complete static `c:` parity with Liquid.

## Changes

1. **Directory reorganization:**
   - Move `sections.rs`, `section_parse.rs`, `sections_extra.rs`, and `sections_showcase.rs` into `crates/jekyll-modootoday-render/src/standalone/sections/{mod,parse,core,extra,showcase,layout}.rs` so `standalone/` stays below 12 direct files and every module stays `<=150L`.
2. **Remaining 5 static `c:` renderers (`sections/layout.rs`):**
   - `install`: hidden `.mt-install` button + `.mt-install-hint` paragraph.
   - `subscribe`: static `.mt-subscribe` form when `BuildConfig.subscribe_action` is a valid HTTPS URL (no userinfo/ctrl, escaped attributes, optional WebMCP attributes).
   - `tabs`: `data-tabs`, `data-tabs-label`, optional `data-tabs-group`, `data-tabs-sync`, `data-tabs-scope`.
   - `accordion`: `mt-c-accordion` and optional `data-accordion-exclusive`.
   - `split`: `div.mt-section-in > div.mt-section-body + div.mt-section-visual` with `side: start`, `ratio: 5:7`, and `visual: code` (`chrome: terminal` bar).
3. **`BuildConfig`, cache digest, and CLI wiring:**
   - Add serde-default optional `subscribe_action`, `subscribe_method`, `subscribe_field`, and `tabs_sync` to `BuildConfig` (`crates/jekyll-modootoday-core/src/envelope.rs`), `cache.rs`, `digest.rs`, `flush.rs`, `worker.rs`, and `jekyll-modootoday-cli` (`build_cfg.rs`, `config_read.rs`) (zero new Cargo deps, `ABI_VERSION = 1`, `#![forbid(unsafe_code)]`).

## Consequences

- Every static `c:` section in `sections.html` renders natively in standalone Rust mode without Liquid fallback.
