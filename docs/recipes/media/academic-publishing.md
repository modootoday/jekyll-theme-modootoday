---
nav_order: 30
title: Academic publishing
description: Convert BibTeX or CSL-JSON bibliographies and Jupyter notebooks into static md-components v1 pages compatible with print paper mode and static MathML.
last_modified_at: 2026-12-24T13:59:07+00:00
---
# Academic publishing

`modootoday-stubs` converts BibTeX/CSL-JSON bibliographies and Jupyter `.ipynb` notebooks into reproducible, plugin-free `md-components v1` files compatible with `print: paper` and static MathML.

## 1. BibTeX and CSL-JSON citations

Preview first, then write or check for drift in CI:

```sh
modootoday-stubs . --academic=bib:references.bib --out=docs/papers
modootoday-stubs . --academic=bib:references.bib --out=docs/papers --write
modootoday-stubs . --academic=bib:references.json --out=docs/papers --check
```

Supported BibTeX entry types include `article`, `inproceedings`, `book`, `misc`, `techreport`, and `phdthesis`, plus CSL-JSON arrays/objects. Output files:

- `_data/publications.yml`: deterministically sorted records (`id`, `type`, `title`, `authors`, `year`, `venue`, `doi`, `url`).
- `<out>/index.md` (default `out`: `publications`): static citation page with `layout: doc`, `print: paper`, zero raw HTML, safe URL scheme checks (`https://`/`http://`), and DOI validation.

## 2. Jupyter `.ipynb` notebooks

Convert nbformat v4 notebooks without executing arbitrary notebook HTML or scripts:

```sh
modootoday-stubs . --academic=ipynb:notebooks/demo.ipynb --out=docs/notebooks --write
```

- Markdown cells pass through directly, preserving `$` and `$$` math blocks for static MathML.
- Code cells become fenced code blocks with sanitized kernel language identifiers (`[a-z0-9_+-]+`).
- `stream` and `text/plain` outputs render as byte-capped fenced `text` blocks with ANSI escape sequences stripped.
- Raw `text/html`, `application/javascript`, and `<script>` outputs are dropped completely.
- Embedded `image/png` or `image/jpeg` outputs are saved locally only within size caps and `--out` containment.

## 3. JSONResume converter

Convert a standard JSONResume v1.0.0 file into a sanitized `layout: resume` Markdown page (zero external gems, symlink rejection, 2 MiB input cap):

```sh
modootoday-stubs . --resume=resume.json
modootoday-stubs . --resume=resume.json --out=cv --write
modootoday-stubs . --academic=resume:resume.json --check
```

`basics`, `work`, `education`, and `skills` map to `resume` front matter (`display_name`, `experience`, `education`, `skills`, `links`), while `projects`, `publications`, `awards`, `certificates`, `volunteer`, `languages`, `interests`, and `references` render as safe Markdown with raw HTML tags, control chars, and Liquid delimiters stripped.

See [Math and diagrams](../figures/math-diagrams.md) and [Print and PDF migration](../print-migration.md).
