---
id: adr:modootoday/20261229011505
title: Progressive CSS Carousel indicators and academic CSL Chicago and Jupyter notebook output parity
status: active
created: 2026-12-29T01:15:00Z
updated: 2026-12-29T01:25:00Z
rel:
  governs: [src/components/showcase/gallery, _sass/modootoday, lib/modootoday/stubs/academic, test/check/v216]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions]
---

# Decision

Add progressive, scriptless CSS Carousel enhancements (`::scroll-marker`, `::scroll-button`) where supported and expand academic converters (`--csl=chicago` and safe `ipynb` output rendering) without violating strict CSP or breaking older browsers.

## Changes

1. **Progressive CSS Carousel (`src/components/showcase/gallery/style.scss`, `_sass/modootoday/doc/_slides-deck.scss`):**
   - Guard behind `@supports #{unquote("selector(::scroll-marker)")}` (compiles to `@supports selector(::scroll-marker)` under Ruby Sass 3.7.4) so browsers without support keep their exact existing scrollable layout.
   - Add `scroll-marker-group: after`, accessible `::scroll-marker` dot indicators, `::scroll-button(left)` / `::scroll-button(right)` with accessible label text, focus-visible ring, and `forced-colors` support (zero JS, strict CSP).
2. **Academic converter upgrades (`lib/modootoday/stubs/academic/`):**
   - Add `--csl=chicago` (Chicago 17th author-date) formatting alongside `apa` and `ieee` in `csl.rb`.
   - Upgrade `notebook.rb` / `notebook_outputs.rb` to render `text/markdown`, `text/latex` (display math fenced cleanly), `stream`/`text/plain` outputs, and safe `image/svg+xml` handling (write sanitized static `.svg` asset referenced by Markdown image syntax via strict REXML allowlist, never injecting untrusted raw inline SVG under strict CSP).

## Consequences

- Delivers zero-JS native carousel pagination on modern Chromium browsers with graceful degradation everywhere else.
- Strengthens academic parity with `al-folio` while preserving strict CSP guarantees.
