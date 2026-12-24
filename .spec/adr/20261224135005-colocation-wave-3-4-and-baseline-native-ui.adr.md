---
id: adr:modootoday/20261224135005
title: Colocation Waves 3-4 (26/56 components) and Baseline progressive UI enhancements
status: active
created: 2026-12-24T13:50:05Z
updated: 2026-12-24T13:50:05Z
rel:
  governs: [src/components, script/components, _sass/modootoday, _includes/modootoday, assets/js/modootoday]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261221165344, adr:modootoday/20261224084504, sot:modootoday/modularity-and-extensibility]
---

# Colocation Waves 3-4 (26/56 components) and Baseline progressive UI enhancements

## Context

`src/components/content/` currently holds 6 colocated components (`badge`, `callout`, `footnotes`, `kbd`, `progress`, `reveal`) projected deterministically via `script/components/components-build`. Completing the remaining 3 `content` components plus `chrome` (7), `structure` (9), and `data/chart` (1) brings colocation to 26 of 56 components while keeping runtime output byte-identical.

In parallel, Baseline 2025/2026 HTML/CSS primitives (`commandfor` invoker commands and CSS `::scroll-marker` carousel/gallery markers) allow progressive simplification while preserving strict CSP, accessibility, and Ruby Sass 3.7 compatibility (which rejects `@supports selector(...)`).

## Decision

1. **Colocation Waves 3-4 (`src/components/`, projected by `components-build`)**:
   - **Wave 3**: finish remaining 3 in `content/` (`anchor`, `code`, `code-copy` -> 9/9) and migrate `chrome/` (7: `banner`, `breadcrumb`, `header`, `nav`, `pagination`, `showcase`, `theme-toggle`).
   - **Wave 4**: migrate `structure/` (9: `accordion`, `details`, `faq`, `filetree`, `params`, `split`, `steps`, `tabs`, `timeline`) and `data/chart` (1) -> **26/56** colocated components total.
   - Verify byte-identical projected Sass/HTML output, `components-build --check` green in CI, every directory `<= 12` tracked files, and every component `test.rb` green on both `github-pages` (Ruby Sass 3.7) and `jekyll4` (Dart Sass).
2. **Baseline 2025/2026 progressive UI enhancements**:
   - **`commandfor` progressive modal/sheet enhancement**: emit declarative `commandfor`/`command` attributes alongside existing progressive button attributes on compatible theme disclosures/dialogs (matching the established `zoom.html` dual-attribute pattern) with clean JS fallback when invoker commands are absent.
   - **CSS `::scroll-marker` progressive carousel/gallery**: add opt-in horizontal scroll-snap marker styling on gallery/scroll containers using plain progressive CSS cascade — **never use `@supports selector(...)`**, because Ruby Sass 3.7 throws a syntax error on it.
   - Preserve strict CSP, Trusted Types cleanliness, WCAG 2.2 AA contrast/target-size (`>= 24x24px`), keyboard navigation, and `prefers-reduced-motion` across both enhancements.
3. **Byte-cap and compatibility guard**:
   - Verify every affected sheet/module stays inside `_includes/modootoday/assets/registry.html` gzip caps and dual-stack Ruby Sass 3.7 / Dart Sass compiles with zero errors.

## Consequences

Consolidates nearly half of all theme components into self-contained colocated directories with automated projection checks and progressively adopts modern Baseline UI primitives safely across Track A and Track B.
