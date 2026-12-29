---
id: adr:modootoday/20261229104501
title: Tabs code-title compatibility, zero-JS start line numbers, and registry compaction
status: active
created: 2026-12-29T10:45:00Z
updated: 2026-12-29T11:10:00Z
rel:
  governs: [assets/js/modootoday/structure, _includes/modootoday/markdown/code, _includes/modootoday/assets, src/components/content/code, crates/jekyll-modootoday-transform]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261229011502, sot:modootoday/governance-and-conventions]
---

# Decision

Fix the interaction between `c: tabs` and `[!code title:...]` headers, add zero-JS starting line numbers (`[!code start:N]`) across Liquid, CSS, and Rust, and compact `_includes/modootoday/assets/registry.html` below 145 lines for headroom.

## Changes

1. **`tabs.js` panel recognition (`assets/js/modootoday/structure/tabs.js`):**
   - Accept `.mt-code` wrappers and sibling `.mt-code-title` + `.highlighter-rouge|pre` pairs as tab panels (wrapping title + block in a single `div.mt-code` panel using safe DOM APIs only, zero `innerHTML`, Trusted Types compliant).
2. **Starting line numbers (`[!code start:N]`, `1..999999`):**
   - Parse `[!code start:N]` inside leading comment directives in both Liquid (`_includes/modootoday/markdown/code.html`, `code/lines.html`, `code/dx_title.html`, and `code/dx_word.html`) and Rust (`crates/jekyll-modootoday-transform/src/{code_directive,code_annotations}.rs`), stripping the directive line cleanly and allowing combination with `[!code title:...]`.
   - Emit `data-mt-ln="<number>"` on each `.mt-cl` line and style `.mt-code-lines .mt-cl[data-mt-ln]::before { content: attr(data-mt-ln); }` in `src/components/content/code/style.scss` (zero JS, strict CSP).
3. **`registry.html` compaction:**
   - Compact tail Liquid control lines while preserving exact `_mta_rows` and `_mta_fixed` parser contracts (`<=145L`).

## Consequences

- `c: tabs` seamlessly displays titled code blocks and preserves active-tab visibility.
- Code excerpts can display authentic file line offsets without runtime JavaScript.
