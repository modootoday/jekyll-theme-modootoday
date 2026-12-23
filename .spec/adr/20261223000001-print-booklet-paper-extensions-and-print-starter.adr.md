---
id: adr:modootoday/20261223000001
title: Print extensions (workbook and paper styles) and print starter proposal
status: active
created: 2026-12-23T00:00:01Z
updated: 2026-12-23T02:27:00Z
rel:
  governs: [_includes/modootoday/stylesheets.html, _includes/modootoday/markdown/sections.html, _includes/modootoday/markdown/components.html, _includes/modootoday/print/paper-meta.html, _layouts/doc.html, _includes/modootoday/assets/registry.html, _sass/modootoday/print, assets/css/modootoday/print, lib/modootoday/check/config/keys/pages/content.rb, lib/modootoday/check/page/page_sections.rb, lib/modootoday/check/page/print/print.rb, test/system/audit/features/print-pdf.mjs, example/starters.yml]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261112153723, adr:modootoday/20261103152846, adr:modootoday/20261103202417]
---

# Print extensions (workbook and paper styles) and print starter proposal

## Context

Printing a single Markdown page with `modootoday.print: true` produces clean web-page printouts, but lacks booklet/report controls such as fixed paper size (`A4` or `Letter`), running footers with page counts, cover pages, per-section page breaks, landscape overrides for wide tables, screen-only or print-only sections, and numbered academic figures/equations. Sites building printable workbooks or technical papers currently have to maintain custom print CSS and PDF scripts outside the theme.

A prototype tested on `v1.19.0` with Chromium 144, Chromium 159, and Edge 159 confirmed that CSS Paged Media handles these requirements without inline scripts or styles (preserving strict CSP), while existing `print: true` sites remain unchanged.

## Proposed Design

### Configuration and Front Matter Contract

- `_config.yml`: `modootoday.print` accepts `true`, `false` (default), or `{size: A4 | Letter, footer: "<single-line text>"}` (`size` defaults to `A4`; `footer` defaults to none so only page numbers print).
- Page front matter: `print: workbook` or `print: paper` (unset preserves current behavior).
- Section front matter: `print: false` (screen only), `print: only` (print only), `print: {break: none}` (continue on same page), or `print: {page: landscape}` (landscape named `@page` for that section).
- On pages with `print: workbook` or `print: paper`, Markdown horizontal rules (`---` / `<hr>`) act as page breaks in print while remaining horizontal rules on GitHub and web screens.

### Common, `workbook`, and `paper` Features

1. **Common (Stage 1, priority 1)**:
   - Paper size (`A4`, `Letter`), running footer with escaped CSS strings (backslashes and double quotes escaped; newlines rejected by checker), page number and total count (`counter(page) / counter(pages)`).
   - `<hr>` and section-level page breaks, run-on sections (`mt-print-run`), screen-only (`mt-print-none`), print-only (`mt-print-only`), and landscape sections (`mt-print-wide`).
   - Repeat table headers (`thead { display: table-header-group; }`) across pages.
   - Expand collapsed `details` and FAQ answers when printing styled pages by unlocking both `content-visibility` and `block-size: auto` on `::details-content` (keeping existing `print: true` behavior unchanged).
2. **`workbook` (Stage 1, priority 1)**:
   - Render hero as a dedicated cover page without footer (`@page mt-cover`).
   - Start each `##` section on a new page unless `break: none`.
   - Cap image height and keep heading, lead text, and figures together where practical.
3. **`paper` (Stage 2, priority 1)**:
   - Title, abstract, single-column justified body with hyphenation.
   - Automatic section, figure, and equation numbering (both screen and print CSS so web readers can resolve cross-references).
   - Exclude `.mt-math` from `figure.mt-figure` counters so equations do not consume figure numbers.
   - Endnotes (`[^1]`) and references section using existing static math (`modootoday.math.mode: static`).
   - Defer 2-column layout out of initial release because Edge 159 left a blank first page after title/abstract depending on fonts and `break-after`.
4. **`print` starter (Stage 2)**:
   - Single 14th starter `modootoday/jekyll-theme-modootoday-print-starter` (`github-pages` and `jekyll4` stacks, `check: [--twins]`, `showcase: {style: bar}`) showcasing one synthetic workbook (`workbooks/first-website/`) and one clearly labeled fictional paper (`papers/reading-on-paper/`).
5. **PDF automation and table captions (Stage 3)**:
   - Two-pass headless Chromium PDF build with outline bookmark page-number extraction for TOCs in GitHub Actions (with CJK fonts when needed, serialized printing, and fail-on-mismatch check).
   - Optional table captions/numbering (requires a separate Markdown rule decision).

### Implementation Constraints Discovered in v1.19.0 Testing

1. `stylesheets.html` checks `site.modootoday.print == true` and `config/keys/pages/content.rb` validates boolean only; both must support maps without breaking `print: true`.
2. `page_sections.rb` must allow `print` as a common section key so `_data/components.yml` validation does not fail.
3. `.mt-details::details-content` animates with `block-size: 0`, so print styles must set `block-size: auto !important` alongside `content-visibility: visible !important`.
4. Equations share `figure.mt-figure`, so counters must target `figure.mt-figure:not(.mt-math)`.
5. Table captions do not currently exist in `md-components v1`; italic lines below tables remain plain paragraphs.
6. `paper` numbering needs a small screen stylesheet in addition to print CSS so references like "Figure 2" match on the web.
7. Manual prose references ("Figure 2") are not auto-linked to CSS counters.
8. `print: only` remains present in HTML and Markdown twins and must be documented as non-secret.
9. `modootoday.print.footer` is emitted as a CSS string: escape `\` and `"`, and reject newlines in `modootoday-check`.

### Verification Criteria (PDF-based)

Existing `print.mjs` only emulates print media without pagination. Stages 1–2 add a real headless PDF check asserting semantic placement rather than exact page counts:
- Cover occupies one page with no footer.
- Content after `---` sits on a later page than content before it.
- `print: false` text is absent from the PDF; `print: only` text is visible only in print.
- Collapsed FAQ answers and all footnotes appear in the PDF.
- Only `page: landscape` sections use landscape orientation.
- Figure numbers do not skip across math equations.
- Dark-mode pages print on a light background.
- Footers containing double quotes and backslashes emit valid CSS.

### Out of Scope

- Crop marks, CMYK, and commercial press output.
- Specific journal/conference templates (LaTeX/Typst remain appropriate).
- Paged.js or Vivliostyle (reconsider only in Stage 3 if bottom-of-page footnotes become required).
- Configurable margins or print color palettes.

## Confirmed Decisions (2026-12-23)

1. Ship one combined 14th `print` starter (`modootoday/jekyll-theme-modootoday-print-starter`) rather than separate workbook and paper starters.
2. Treat `---` (`<hr>`) as a page break only on pages with `print: workbook` or `print: paper`.
3. Keep existing `print: true` FAQ printing behavior unchanged; expand collapsed `details` and FAQ answers only in the new print styles (`workbook`, `paper`).
4. Exclude 2-column layout from the initial `paper` release due to Edge 159 blank-first-page pagination variance.
5. Defer Markdown table captions/numbering to Stage 3 so Stages 1–2 do not alter `md-components v1` body rules.
6. For `paper` metadata, reuse existing `author`/`authors` front matter keys (via `modootoday/site/author.html`) and add only optional `affiliations` and `keywords`.

## Separate Bug Tracked (Appendix B)

`lib/modootoday/check/layouts/indexnow.rb` (`stub?`) raised `NoMethodError` on 0-byte `.txt` files because `File.read(f, 4096)` returns `nil`. Fixed independently via `.to_s` in the `v1.20.0` branch.
