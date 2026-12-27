---
id: adr:modootoday/20261227073004
title: Collapsible c:filetree, global backlinks graph, and inline static MathML
status: active
created: 2026-12-27T07:30:00Z
updated: 2026-12-27T07:50:00Z
rel:
  governs: [src/components/structure/filetree, _includes/modootoday/markdown/c/filetree.html, lib/modootoday/check/page/page_sections.rb, lib/modootoday/check/config/keys/pages/content.rb, lib/modootoday/stubs/precompute/graph.rb, _includes/modootoday/doc/backlinks.html, assets/js/modootoday/doc/backlinks-global.js, lib/modootoday/figures.rb, lib/modootoday/check/page/figures/math_static.rb, _includes/modootoday/markdown/figures/math.html]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/md-components, adr:modootoday/20261224135005]
---

# Collapsible `c: filetree`, global backlinks graph, and inline static MathML

## Context

1. `c: filetree` already exists as a colocated zero-JS component (`src/components/structure/filetree/`), so creating a separate `c: tree` would duplicate it. Adding opt-in native `<details><summary>` folding delivers interactive trees with zero JavaScript and strict CSP compliance.
2. `backlinks_graph: true` renders a local neighborhood graph for the current page. Authors of connected knowledge bases also want an opt-in site-wide interactive graph without bloating the local module above its `1792 B` gzip cap.
3. `modootoday.math.mode: static` currently rejects inline `$...$` expressions, forcing authors to convert short equations into display blocks even when pre-rendered MathML is straightforward to store alongside block entries.

## Decision

### 1. Opt-in collapsible `c: filetree`

- Keep `c: filetree` output byte-identical when `collapse` is omitted or `false`.
- When `s.collapse == true` (with optional `s.open == true` to expand folders by default), transform folder items (`<li>Label<ul>...</ul></li>`) into native `<li><details[ open]><summary>Label</summary><ul>...</ul></details></li>` in pure Liquid.
- Style `.mt-c-filetree details` and `summary` in `src/components/structure/filetree/style.scss` (staying within the `512 B` gzip cap) and project via `script/components-build`.
- Allow boolean `collapse` and `open` keys on `filetree` in `lib/modootoday/check/page/page_sections.rb`.

### 2. Opt-in `backlinks_graph: global`

- Extend `backlinks_graph` in `lib/modootoday/check/config/keys/pages/content.rb` to accept `true`, `false`, or `"global"` (warning when `backlinks != true`).
- Emit a capped site-wide graph payload (`MAX_GLOBAL_NODES = 120`, `data-mt-bl-mode="global"`) when configured as `"global"`.
- Add `assets/js/modootoday/doc/backlinks-global.js`, dynamically imported only when `data-mt-bl-mode="global"` is present, so `backlinks-graph.js` stays under `1792 B` gzip. Use `createElementNS` SVG, client-side text filter, and semantic HTML fallback list — zero `innerHTML`, strict CSP and Trusted Types safe.

### 3. Inline static MathML (`$...$`)

- Extend `Modootoday::Figures` with linear, ReDoS-free `inline_math(text)` and `math_items(text)` scanning single-line `$...$` outside code fences, inline code, `$$...$$` blocks, escaped `\$`, and plain currency (`$5`, `$ 10`), returning `{kind: :block | :inline, line:, body:}` in document order.
- Update `Modootoday::Check::MathStatic` to include inline entries in `record`, `data`, and `--math` JSON output (`kind: "inline"`) instead of rejecting them. Pages with only display blocks remain 100% compatible.
- Update `_includes/modootoday/markdown/figures/math.html` to replace kramdown's inline `\(...\)` delimiters alongside `\[...\]` and `language-math` fences in document order, wrapping inline entries in `<span class="mt-math-inline">...</span>`.

## Consequences

- File trees gain accessible folding without adding JS or a duplicate component name.
- Knowledge bases can opt into a filtered site-wide backlinks graph without penalizing local-graph pages.
- Static math pages can mix inline `$...$` and display `$$...$$` expressions under strict CSP with zero client-side math runtime.
