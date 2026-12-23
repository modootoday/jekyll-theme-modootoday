---
nav_order: 35
title: Print and PDF migration
description: Self-contained checklist for moving multi-page technical guides to paged print mode, table captions, running headers, and two-pass PDF builds.
last_modified_at: 2026-12-23T21:05:01+00:00
---
# Print and PDF migration

Use this checklist to move a multi-page guide or workbook onto the theme's paged print extensions and deterministic two-pass PDF build without adding Jekyll plugins or inline scripts. A synthetic reference fixture lives in `test/fixtures/sites/print-guide/`.

## 1. Enable paged print in `_config.yml`

Replace `print: true` with a map under `modootoday:` (existing `print: true` sites keep unchanged output):

```yaml
modootoday:
  print:
    size: A4                    # A4 (default) or Letter
    header: "Guide Edition"     # Optional single-line running header (suppressed on cover)
    footer: "Published Guide"   # Optional single-line running footer (suppressed on cover)
    pdf: true                   # Opt into the >= 1.23.0 starter workflow PDF build
```

Both `header` and `footer` must be single-line strings without control characters, newlines, or `#{`. `modootoday-check` validates these fields and escapes them for CSS output.

## 2. Migrate page front matter

Add `print: workbook` (or `paper`) on each printable guide page:

```yaml
print: workbook
edition: "Second Edition"       # Optional single-line workbook cover metadata
date: 2026-12-23                # Optional cover date
authors:                        # Optional author / authors metadata
  - "Example Author"
tables:                         # Optional semantic table captions (1-based body order)
  - {index: 1, caption: "Configuration options summary"}
```

- `tables:` keeps `md-components v1` body Markdown unchanged: no kramdown IAL or HTML wrappers are needed. Each `index` must be a unique positive integer matching rendered table order, with a single-line `caption`.
- Screen and print render sequential labels (`Table 1.`, `Table 2.`) through the `mt-t` counter using the `print.table` catalog label across all 23 languages.
- `edition`, `date`, and `author`/`authors` render inside the `.mt-hero` cover block on `print: workbook` pages only.

## 3. Control sections and page breaks

Use standard `sections:` metadata and horizontal rules without altering body prose:

- `---` inserts a forced print page break on styled (`workbook` / `paper`) pages.
- `print: false` hides a section when printing (screen only).
- `print: only` shows a section in print only (remains in HTML and Markdown twins; never put secrets in it).
- `print: {break: none}` keeps a section together without forcing a break before it.
- `print: {page: landscape}` puts wide reference tables on a landscape page.
- `details`, accordion, and FAQ answers expand automatically on styled print pages.

## 4. Configure two-pass PDF builds

Run the zero-dependency headless Chromium generator after building the site:

```sh
node script/pdf/build-pdf.mjs \
  --site _site \
  --page /guide/ \
  --out dist/guide.pdf \
  --toc-json dist/guide-toc.json \
  --strict-csp \
  --check
```

- **Pass 1** prints the built HTML with `outline: true` and extracts PDF bookmark page numbers (`script/pdf/outline.mjs`).
- **Pass 2** fills `[data-mt-pdf-toc]` entries (`[data-mt-toc-target="<id>"] .mt-toc-page`) using `textContent` only (strict CSP safe, no inline script, no Jekyll rebuild) and re-renders the PDF.
- **Mismatch guard**: the script exits `1` if any bookmark moves between pass 1 and pass 2, preventing stale TOC page numbers.
- **CJK fonts**: in Actions workflows, install `fonts-noto-cjk` only when `modootoday.languages` (or page `lang:`) includes `ko`, `ja`, `zh-CN`, or `zh-TW`.
- Starter workflows generated for theme versions `>= 1.23.0` include the PDF step only when `modootoday.print.pdf: true`.

## 5. Verification checklist

1. Run `modootoday-check SRC _site --twins` with zero errors on `print`, `header`, `footer`, `edition`, `tables`, and `sections[].print`.
2. Confirm cover metadata appears on page 1 with no running header, footer, or counter leak.
3. Confirm sequential table captions stay with their table headers and work on `landscape` pages.
4. Confirm zero CSP violations under strict CSP headers (`--strict-csp`).
5. Confirm `build-pdf.mjs --check` exits `0` with matching pass-1 and pass-2 bookmark page numbers.
6. Test against `test/fixtures/sites/print-guide/` before adopting custom guide pages.

## Out of scope

Custom `@page` margins, bleed, crop marks, CMYK color output, two-column `paper` layout, commercial press workflows, and external PDF engines (`wkhtmltopdf`, `weasyprint`, LaTeX/Typst) remain intentionally excluded. See [Configuration](../guides/configuration.md) and [Public API](../reference/api.md) for all supported keys and classes.
