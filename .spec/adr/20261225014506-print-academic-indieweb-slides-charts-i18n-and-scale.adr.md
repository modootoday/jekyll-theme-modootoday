---
id: adr:modootoday/20261225014506
title: Print/academic polish, IndieWeb, slides, charts, i18n, and scale benchmarks
status: active
created: 2026-12-25T01:45:06Z
updated: 2026-12-25T01:45:06Z
rel:
  governs: [_layouts, _includes/modootoday, _sass/modootoday, assets/js/modootoday, lib/modootoday/check, i18n, script, docs]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261223000001, adr:modootoday/20261223091503, adr:modootoday/20261224135003, sot:modootoday/technical-standards, sot:modootoday/md-components]
---

# Print/academic polish, IndieWeb, slides, charts, i18n, and scale benchmarks

## Context

Completing the `v2.5.0` milestone closes remaining opt-in platform items across academic/print publishing, IndieWeb semantics, Markdown presentations, lightweight charts, i18n tooling, and large-site scale verification — all without changing `md-components v1` body rules or breaking Track A classic GitHub Pages.

## Decision

1. **Print and academic polish**:
   - Refine cross-reference anchors, citation formatting from `_data/publications.yml` (`adr:modootoday/20261224135003`), and `print: workbook` / `print: paper` edge-case breaks (keeping `print: true` unchanged and preserving strict CSP).
2. **IndieWeb opt-in semantics (`microformats2` & `webmention`)**:
   - Add opt-in Microformats2 (`h-entry`, `h-card`, `dt-published`, `p-name`, `u-url`) class annotations gated by config (default off to preserve byte-identical existing markup).
   - Provide receive-only static Webmention endpoint config/recipe (`<link rel="webmention">` HTTPS-only validation in `modootoday-check`; zero server process bundled).
   - Register `microformats2` and `webmention` (`experimental`) in `lib/modootoday/schema/standards.yml` and `sot:modootoday/technical-standards`.
3. **Markdown slides layout (`layout: slides`)**:
   - Add an opt-in Liquid-only `layout: slides` splitting sections on top-level `##` headings with keyboard navigation (`ArrowLeft`/`ArrowRight`/`Home`/`End`), screen-reader slide status, print-all-slides `@media print` view, `prefers-reduced-motion` compliance, strict CSP, and zero inline scripts/styles.
4. **Lightweight chart enhancements**:
   - Extend opt-in chart rendering (`data/chart`) with responsive accessible table fallbacks, print-safe rendering, and clear empty/error states while preserving external SRI requirements.
5. **i18n and scale polish**:
   - Verify all 23 locale catalogs (`ruby script/i18n-build --check`) stay complete for any new chrome labels added in `v2.5.0`.
   - Record reproducible large-site build and Search v2 / Pagefind payload benchmarks (`test/system/bench/`), ensuring classic GitHub Pages stays well below build-time limits.
6. **Non-breaking invariants**: zero changes to `md-components v1` body grammar, zero required Ruby plugins, and all caps (`code <= 150L`, `test <= 300L`, `dir <= 12` files) respected.

## Verification Results

Measured with `script/bench/scale.rb` (`github-pages`, Jekyll 3.9, Ruby 3.3.4):
- `100` pages (baseline, no backlinks/llms-nav): `26.433s`, `3.8 pages/s`, `62.9 MiB` RSS, `llms=7001 B`, `search=58033 B`.
- `150` pages (`--backlinks --llms-nav`) before Liquid optimization: `83.431s`, `1.8 pages/s`, `66.5 MiB` RSS, `llms=10601 B`, `search=87133 B`.
- `150` pages (`--backlinks --llms-nav`) after `llms-pages.html` `|url|` index & `backlinks.html` pre-filter: `79.308s`, `1.9 pages/s`, `66.6 MiB` RSS, `llms=10601 B`, `search=87133 B` (`-4.12s`, `~4.9%` faster, byte-identical output).

## Consequences

Completes the full `v2.5.0` feature surface cleanly in one cohesive milestone release with documented scale bounds and zero open residuals.
