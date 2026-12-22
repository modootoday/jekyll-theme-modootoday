---
id: adr:modootoday/20261222021002
title: Runtime sheet slimming, hero priority invariant, and scroll progress scope
status: active
created: 2026-12-22T02:10:02Z
updated: 2026-12-22T02:25:31Z
rel:
  governs: [_includes/modootoday/assets/sheets.html, _includes/modootoday/assets/registry.html, _includes/modootoday/pages, _sass/modootoday/base/_reading.scss]
  depends_on: [adr:modootoday/20261102215138, adr:modootoday/20261216141644, adr:modootoday/20261217050041, adr:modootoday/20261217090140]
---

# Runtime sheet slimming, hero priority invariant, and scroll progress scope

## Context

Within the `1.x` minor series, public CSS URLs, Sass shadowing paths, and `_includes/modootoday/assets/registry.html` row contracts must stay backward compatible. Recon shows three runtime loading details worth auditing and locking down:

- `_includes/modootoday/assets/sheets.html` emits separate `<link>` triggers for several features (such as `table.css` plus `table-stack.css` when `<table` appears, and a `doc-nav` check loop even when doc extras are off).
- `fetchpriority="high"` is already emitted across five hero/cover templates (`pages/hero.html`, `pages/hero/poster.html`, `detail/cover.html`, `_layouts/post.html`, `sections/showcase.html`), risking duplicate high-priority hints or `loading="lazy"` conflicts when templates combine.
- `reading_progress` (`_sass/modootoday/base/_reading.scss`, `adr:modootoday/20261217050041`) already uses CSS Scroll-Driven Animations behind `@supports (animation-timeline: scroll())` with zero JavaScript.

## Decision

1. **1.x-compatible stylesheet link and CSS slimming**:
   - Preserve every public CSS URL, Sass shadowing path, and `registry.html` row contract.
   - Audit `_includes/modootoday/assets/sheets.html` to skip redundant `content contains` trigger scans when `mt_page_c` already contains `_mta_k` without breaking pages that render those components (verified byte-identical HTML/CSS across 345 docs pages; single-run `github-pages 232` build time `207.76s -> 196.55s`).
   - Keep the core `modootoday.css` sheet within its `5760` B gzip cap; update any modified sheet cap in `_includes/modootoday/assets/registry.html` using `measured * 1.1` rounded up to the next `128` B boundary in the same diff.
   - Verify `sheet_caps_test.rb`, `budgets/types.mjs`, strict CSP (`csp.mjs`), and axe zero-violation checks.
2. **Hero primary image priority invariant**:
   - Retain existing `fetchpriority="high"` attributes across the five hero/cover templates.
   - Prevent duplicate `fetchpriority="high"` elements on a single rendered page and prohibit `loading="lazy"` on primary hero or cover images.
   - Add automated tests asserting both invariants on representative layouts.
3. **Keep `reading_progress` zero-JS progressive enhancement**:
   - Do **not** add a JavaScript scroll listener fallback; browsers without `animation-timeline: scroll()` already expose scroll position via the native scrollbar, keeping CSP and JS budgets minimal.
   - Add regression tests covering `@supports (animation-timeline: scroll())`, RTL `transform-origin`, global opt-in, and per-page `reading_progress: false` opt-out.
   - Document the `content_visibility: true` estimated-height caveat in user docs (`adr:modootoday/20261217050041`).

## Consequences

Tightens runtime stylesheet dispatch and guards LCP image hints without breaking `1.x` shadowing contracts or adding JavaScript overhead for scroll progress.
