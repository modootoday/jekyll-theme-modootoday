---
id: plan:modootoday/20270101070002
title: "v2.25.0 — Option C (Staged Draft): Rust full starter parity and local studio DX"
status: draft
created: 2027-01-01T07:00:02Z
updated: 2027-01-01T07:00:02Z
rel:
  governs: [crates/jekyll-modootoday-render, crates/jekyll-modootoday-cli, _layouts, schemas]
  depends_on: [plan:modootoday/20270101070000]
---

# v2.25.0 Plan (Draft) — Rust Full Starter Parity & Studio DX

Staged for a future release after `v2.23.0`. Not implemented or archived in `v2.23.0`.

## Proposed Scope

1. **Rust `--theme-shell` marketing 6 parity:** Achieve byte/structural parity for `showcase`, `brand-strip`, `pricing`, `cta`, `hero`, and `gallery` layouts/sections.
2. **Rust `--theme-shell` detail 5 parity:** Achieve parity for `software`, `article`, `changelog`, `faq`, and `status` detail layouts.
3. **Directory aliases 6 & global `hero:` parity:** Support all six directory alias variants and global `hero:` front matter rendering in `jekyll-modootoday-render` without regressing `ABI_VERSION = 1`.
4. **Loopback-only `serve --studio` / VS Code `md-components v1` diagnostics:** Add an opt-in, localhost-only live diagnostics/preview bridge in `jekyll-modootoday-cli` (no external network bindings, strict origin/CSRF checks) surfacing `md-components v1` schema and drift diagnostics in editors.
