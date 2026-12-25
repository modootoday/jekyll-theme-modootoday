---
nav_order: 110
title: Print, academic, and scale
description: Use binding margins, 2-column papers, stdlib SVG QR codes, Marimo notebooks, APA/IEEE CSL citations, and the 1,000-page scale benchmark.
last_modified_at: 2026-12-25T03:15:00+00:00
---
# Print, academic, and scale

Complete your static publishing workflow with book-ready print styles, pure-stdlib academic converters, and reproducible scale benchmarking — with zero runtime JavaScript and zero required Ruby plugins.

## 1. Print bindings and 2-column papers

- **Binding margins**: set `modootoday.print.binding: true` for alternating `@page :left` / `:right` gutter margins on bound booklets and reports.
- **2-column papers**: use `print: {style: paper, columns: 2}` without changing existing `print: true` or single-column `print: paper` output. All styles stay Ruby Sass 3.7 safe (no `@supports selector(...)`).
- **Build-time SVG QR codes**: `lib/modootoday/stubs/print/qr.rb` generates escaped SVG QR codes using pure Ruby stdlib (zero runtime JS).

## 2. Marimo notebooks and CSL presets

Convert static Python notebooks and format bibliographies in CI without executing Python:

```sh
modootoday-stubs . --academic=marimo:notebook.py --out=docs/notebooks --write
modootoday-stubs . --academic=bib:refs.bib --csl=apa --out=docs/papers --write
modootoday-stubs . --academic=bib:refs.bib --csl=ieee --out=docs/papers --write
```

- `lib/modootoday/stubs/academic/marimo.rb` parses Marimo `.py` cells statically (never runs Python code).
- `--csl=apa|ieee` formats `_data/publications.yml` entries cleanly for academic citation lists.
- Pair inline `$...$` static MathML helpers under `script/figures/` for zero-JS math rendering.

## 3. Scale benchmarking

Measure build time and RSS memory on synthetic large sites without leaving files in the repository:

```sh
ruby script/bench/scale.rb --pages=100
ruby script/bench/scale.rb --pages=1000
```

Linear `O(N)` Liquid passes in `_includes/modootoday/` keep 1,000-page Track A and Track B builds fast and well within GitHub Pages build-time budgets.

See [Academic publishing](../media/academic-publishing.md) and [Print and PDF migration](../print-migration.md).
