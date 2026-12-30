---
id: adr:modootoday/20261230105002
title: "Zero-JS code collapse, clean diff copy, and shared Liquid/Rust golden parity corpus"
status: active
created: 2026-12-30T10:50:00Z
updated: 2026-12-30T10:58:00Z
rel:
  governs: [_includes/modootoday/markdown/code, src/components/content/code/style.scss, assets/js/modootoday/content/code-copy.js, crates/jekyll-modootoday-transform/src, test/fixtures/code-dx]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/md-components, adr:modootoday/20261229104501]
---

# Zero-JS code collapse, clean diff copy, and shared Liquid/Rust golden parity corpus

## Context

1. Compared with modern docs builders (Expressive Code, Starlight, Fumadocs), two code-block DX pieces remain missing: collapsing long boilerplate sections with zero JavaScript, and stripping deleted diff lines (`.mt-cl-del`) and collapse summary text when copying code.
2. Code directive logic currently lives independently in Liquid (`_includes/modootoday/markdown/code/`) and Rust (`crates/jekyll-modootoday-transform/src/`) with separate hand-maintained test cases, increasing the risk of parity drift.

## Decision

1. Add opt-in zero-JS strict-CSP `[!code collapse]` / `[!code collapse:<label>]` / `[!code collapse:end]` inside `modootoday.code_annotations: true` blocks across both Liquid (`_includes/modootoday/markdown/code/collapse.html`, wired in `code.html`) and Rust (`crates/jekyll-modootoday-transform/src/code_collapse.rs`, wired in `code_annotations.rs`). Wrap the collapsed lines in `<details class="mt-code-collapse"><summary class="mt-code-collapse-btn">...</summary>...</details>` with HTML-escaped labels (default `"Expand code"`), `@include mt-focus-ring;`, `forced-colors` rules, and `@media print` expanded.
2. Add DOM-only `extractCodeText(pre)` in `assets/js/modootoday/content/code-copy.js` (zero `innerHTML`, Trusted Types clean, `<= 150L`, within gzip cap) that omits `.mt-cl-del` lines and `<summary class="mt-code-collapse-btn">` text while preserving collapsed code lines and existing shell prompt stripping.
3. Introduce a single canonical golden fixture corpus `test/fixtures/code-dx/cases.json` (18 cases) executed by both `test/check/v218/code_collapse_and_parity_test.rb` and `crates/jekyll-modootoday-transform/tests/code_parity_corpus_test.rs`.

## Consequences

- Liquid and Rust code-DX behavior share one contract fixture, eliminating silent drift.
- Readers get accessible zero-JS collapsible code blocks and executable clean-diff clipboard copy.
