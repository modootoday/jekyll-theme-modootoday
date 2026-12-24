---
id: adr:modootoday/20261224135003
title: Stdlib BibTeX/CSL-JSON citations and Jupyter notebook converter for academic publishing
status: active
created: 2026-12-24T13:50:03Z
updated: 2026-12-24T13:50:03Z
rel:
  governs: [lib/modootoday/stubs, exe/modootoday-stubs, docs/recipes/media]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261223000001, sot:modootoday/md-components]
---

# Stdlib BibTeX/CSL-JSON citations and Jupyter notebook converter for academic publishing

## Context

Researchers and technical writers using `print: paper` (`adr:modootoday/20261223000001`) and static MathML currently convert BibTeX bibliographies and Jupyter `.ipynb` notebooks manually before committing Markdown. Adding deterministic stdlib-only converters inside `modootoday-stubs` enables reproducible academic and data-science publishing while keeping Track A classic GitHub Pages plugin-free.

`lib/modootoday/stubs/` is at 12/12 files, so converters live in `lib/modootoday/stubs/academic/`.

## Decision

1. **CLI surface**: extend `exe/modootoday-stubs` with `--academic=bib:FILE|ipynb:PATH [--out=DIR] [--write|--check]` (preview by default; reject unknown kinds, missing files, and unsafe `--out` paths containing `\0`, `\`, leading `/`, or `..`).
2. **BibTeX and CSL-JSON converter (`lib/modootoday/stubs/academic/bibtex.rb`, `<= 150` lines)**:
   - Stdlib-only parser handling common BibTeX entry types (`article`, `inproceedings`, `book`, `misc`, `techreport`, `phdthesis`) and CSL-JSON arrays/objects.
   - Emits deterministic sorted `_data/publications.yml` (normalized keys: `id`, `type`, `title`, `authors`, `year`, `venue`, `doi`, `url`) and a companion `md-components v1` bibliography Markdown page (zero raw HTML, safe URL scheme allowlist `https://`/`http://`, valid `doi` pattern).
3. **Jupyter `.ipynb` converter (`lib/modootoday/stubs/academic/notebook.rb`, `<= 150` lines)**:
   - Reads nbformat v4 JSON safely with strict file-size cap; maps `markdown` cells directly (preserving `$$` / `$` math syntax for static MathML compatibility) and `code` cells to fenced blocks using the notebook's declared kernel language (sanitized to `[a-z0-9_+-]+`).
   - Formats `stream` and `text/plain` outputs as capped fenced `text` blocks with ANSI escape codes stripped (never emitting raw `text/html`, `application/javascript`, or `<script>` outputs — zero XSS/raw-HTML risk).
   - Optionally writes embedded `image/png` or `image/jpeg` outputs as deterministic local static files only when safe size caps are respected and paths stay contained inside `--out`.
   - Emits valid `layout: doc` front matter compatible with `print: paper` and `modootoday-check`.
4. **Docs and verification**:
   - Document workflow under `docs/recipes/media/` (currently 3/12 EN pages).
   - Test with synthetic BibTeX, CSL-JSON, and `.ipynb` fixtures verifying ANSI stripping, output truncation, raw-HTML suppression, path traversal rejection, and `md-components v1` cleanliness.

## Consequences

Brings reproducible bibliography management and safe Jupyter notebook publishing to static Jekyll sites with zero runtime plugins or Ruby gem dependencies.
