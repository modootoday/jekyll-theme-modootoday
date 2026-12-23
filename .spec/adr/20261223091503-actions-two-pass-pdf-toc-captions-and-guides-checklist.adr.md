---
id: adr:modootoday/20261223091503
title: Actions two-pass PDF build, table captions, print extensions, and Guides migration checklist
status: active
created: 2026-12-23T09:15:03Z
updated: 2026-12-23T09:15:03Z
rel:
  governs: [_sass/modootoday/print, _includes/modootoday/print, script, test/system/audit/features/print-pdf.mjs, docs]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261223000001, sot:modootoday/md-components]
---

# Actions two-pass PDF build, table captions, print extensions, and Guides migration checklist

## Context

`adr:modootoday/20261223000001` shipped Stages 1-2 of print styling (`workbook` and `paper` modes plus the 14th `print` starter) and deferred Stage 3 automation: deterministic PDF compilation with table-of-contents page numbers, optional table captions/numbering, secondary print extensions, and migration guidance for multi-page technical guides. Never touch external Guides repositories; migration validation stays 100% self-contained inside this theme repository.

## Decision

1. **Actions two-pass headless Chromium PDF build**:
   - Ship an opt-in script and starter workflow recipe that runs two serialized headless Chromium PDF passes: pass 1 renders the built HTML and extracts PDF outline bookmark page numbers; pass 2 injects a deterministic JSON/data-driven TOC page-number table and re-renders the final PDF.
   - Install CJK fonts conditionally when site languages include `ko`, `ja`, `zh-CN`, or `zh-TW`.
   - Fail the build on any bookmark-to-page mismatch between pass 1 and pass 2 (converging or halting deterministically).
2. **Optional table captions and numbering**:
   - Preserve `md-components v1` (`sot:modootoday/md-components`) grammar unchanged inside `1.x`.
   - Support optional table captions/numbering via a non-breaking additive mechanism (front matter metadata or opt-in figure-wrapper convention for `print: paper` / `print: workbook` pages) rather than mutating plain Markdown body rules; reserve syntax-level table captions for a major version decision.
3. **2nd and 3rd-priority print extensions**:
   - Add opt-in print running headers (matching `footer` escaping rules: escape backslashes and double quotes, reject newlines in `modootoday-check`), optional cover metadata block (version/date/authors) for `workbook`, and PDF bookmark outline tuning (`break-inside: avoid` refinements, orphan/widow controls).
   - Keep `print: true` output unchanged when extensions are not opted in, and keep margins/CMYK/crop marks out of scope.
4. **Self-contained Guides migration checklist and fixture**:
   - Publish a step-by-step migration checklist and a minimal synthetic multi-page fixture inside this repository (under `docs/` and `test/fixtures/`) covering `workbook` cover pages, `<hr>` breaks, landscape tables, `print: false` / `print: only`, CJK font setup, and strict CSP PDF checks. Do not modify external guide repositories from theme automation.

## Consequences

Enables reproducible PDF booklet and paper generation in GitHub Actions with verified TOC page numbers and a testable migration kit while leaving existing `print: true` sites and `md-components v1` unchanged.
