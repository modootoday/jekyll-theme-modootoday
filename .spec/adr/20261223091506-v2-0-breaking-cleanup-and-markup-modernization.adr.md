---
id: adr:modootoday/20261223091506
title: v2.0.0 breaking cleanup and progressive markup modernization
status: active
created: 2026-12-23T09:15:06Z
updated: 2026-12-23T09:15:06Z
rel:
  governs: [_sass/modootoday, _includes/modootoday, _layouts, assets/js/modootoday/chrome, lib/modootoday/check, script/tokens-json, RULES.md]
  depends_on: [adr:modootoday/20261029224200, adr:modootoday/20261105075436, adr:modootoday/20261105112439, adr:modootoday/20261216141824, adr:modootoday/20261220181503, adr:modootoday/20261221163514, adr:modootoday/20261221165344]
---

# v2.0.0 breaking cleanup and progressive markup modernization

## Context

Multiple active `1.x` ADRs defer specific breaking cleanups and defaults to the next major release (`v2.0.0`). Importantly, `adr:modootoday/20261029204442` (`md-*` deprecated until `2.0`) was superseded by `adr:modootoday/20261029224200`: `md-*` and `--md-*` CSS aliases were already removed in `1.0.0`, while the content rule-set name `md-components` remains intentional. Stage 4 requires a pre-design verification check confirming dual-stack Sass/Jekyll compatibility and Baseline browser readiness before implementing breaking changes.

## Decision

Bundle only well-scoped, documented breaking changes and architectural cleanups into `v2.0.0` (paired with `adr:modootoday/20261221165344`):

1. **Remove legacy Sass partial paths** (`adr:modootoday/20261105075436`): keep only `_sass/modootoday/components/<ns>/_<id>.scss` (retiring legacy `core/chrome/`, `core/inline/`, `section/showcase/`, and `section/structure/` shadowing paths and promoting legacy-path warnings to errors with a complete migration map).
2. **Audit zero residual `md-*` CSS aliases** (`adr:modootoday/20261029224200`): confirm zero `md-*` class or `--md-*` custom-property aliases remain anywhere in shipped CSS, templates, or JS; retain the `md-components` rule-set identifier where naming Markdown rules.
3. **Flip `strict-schema` default to `true`** (`adr:modootoday/20261105112439`, `adr:modootoday/20261220181503`): promote nested JSON-LD object violations to errors by default (`--strict-schema` becomes the default; provide an explicit opt-out flag only if required during migration).
4. **Flip DTCG `2025.10` default format** (`adr:modootoday/20261221163514`): make `--format=2025.10` (with `$schema`) the default output of `script/tokens-json`, moving the prior format behind an explicit `--format=legacy` flag for transitional consumers.
5. **Re-evaluate code line marks and script-free tabs** (`adr:modootoday/20261216141824`): adopt line marks or script-free tabs only if GitHub Pages kramdown/Rouge parity and full WAI-ARIA `tabs` keyboard semantics (Arrow, Home, End) are proven without inline styles or broken highlighting; otherwise retain `diff` blocks and progressive `tabs.js` explicitly.
6. **Split `search.js` into focused modules**: regroup search loading, indexing/matching, ranking/filtering, rendering, and WebMCP integration under `assets/js/modootoday/chrome/search/` (each file well under 150 lines, zero barrel files, full `registry.html` transitive `deps` parity).
7. **Progressive HTML/CSS platform modernization**: adopt declarative `commandfor`/`command` invoker attributes, Popover API, and CSS Anchor Positioning where Baseline/progressive-enhancement checks confirm safe fallback, strict CSP compliance, and clean parsing on both Ruby Sass 3.7 and Dart Sass.

## Consequences

Consolidates all deferred breaking changes into one major release with clear upgrade guides, cleaner component namespaces, stricter schema and token defaults, and smaller, modular client-side search code.
