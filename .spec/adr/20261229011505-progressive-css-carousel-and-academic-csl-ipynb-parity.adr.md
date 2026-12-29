---
id: adr:modootoday/20261229011505
title: Progressive CSS Carousel indicators and academic CSL Chicago and Jupyter notebook output parity
status: draft
created: 2026-12-29T01:15:00Z
updated: 2026-12-29T01:15:00Z
rel:
  governs: [src/components/showcase/gallery, _sass/modootoday, lib/modootoday/stubs/academic, test/check/v216]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions]
---

# Decision

Add progressive, scriptless CSS Carousel enhancements (`::scroll-marker`, `::scroll-button`) where supported and expand academic converters (`--csl=chicago` and safe `ipynb` output rendering) without violating strict CSP or breaking older browsers.

## Changes

1. **Progressive CSS Carousel (`src/components/showcase/gallery/style.scss`, `_sass/modootoday/layouts/_slides.scss`):**
   - Guard behind `@supports selector(::scroll-marker)` so browsers without support keep their exact existing scrollable layout.
   - Add `scroll-marker-group: after`, accessible `::scroll-marker` dot indicators, `::scroll-button(left)` / `::scroll-button(right)` with accessible label text, focus-visible ring, and `forced-colors` support (zero JS, strict CSP).
2. **Academic converter upgrades (`lib/modootoday/stubs/academic/`):**
   - Add `--csl=chicago` (Chicago 17th author-date) formatting alongside `apa` and `ieee` in `bibtex.rb`.
   - Upgrade `ipynb.rb` to render `text/markdown`, `text/latex` (display math fenced cleanly), `stream`/`text/plain` outputs, and safe `image/svg+xml` handling (write sanitized/static SVG or fenced reference rather than injecting untrusted raw inline SVG under strict CSP).

## Consequences

- Delivers zero-JS native carousel pagination on modern Chromium browsers with graceful degradation everywhere else.
- Strengthens academic parity with `al-folio` while preserving strict CSP guarantees.
