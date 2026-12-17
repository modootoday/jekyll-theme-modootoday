---
id: adr:modootoday/20261217005550
title: "llms.txt, llms-full.txt and plugin twins cover posts and output collections"
status: active
created: 2026-12-17T00:55:50Z
updated: 2026-12-17T00:55:50Z
rel:
  governs: [_includes/modootoday/markdown]
---

# llms.txt, llms-full.txt and plugin twins cover posts and output collections

## Context

adr:modootoday/20261029201116 gave every page a Markdown twin and listed pages in `llms.txt`, and said collections are not covered. Blog and newsroom posts and marketplace records therefore had no twin and were missing from `llms.txt` (audit E8; the blog starter's `llms.txt` had 3 links). On classic GitHub Pages a twin is a stub page whose permalink is the document's URL plus `index.md`, and a post's or record's URL comes from Jekyll's permalink rules, which a stub writer would have to copy.

## Decision

- `llms.txt` and `llms-full.txt` list, after the pages, the Markdown posts and documents of every collection with `output: true`, with the same filters as pages (language, the llms file's folder tree, `twin: false`, `layout: redirect`), by collection and URL. A document outside the file's folder is listed in its language's `<lang>/llms.txt` (a root post with `lang: ko` in `/ko/llms.txt`), but `llms-full.txt` holds only bodies under its folder, because `include_relative` cannot climb out of it. Document paths include `collections_dir`. A line links the twin when one is in the build, else the HTML URL; `llms-full.txt` holds each body.
- With `plugins: [jekyll-theme-modootoday]` the generator adds a twin for each such document, at its URL with `index.md` (or `.md` in place of `.html`, or added to a URL with no extension). The twin layout finds the source among documents as well as pages, and the page's `rel="alternate" type="text/markdown"` link follows the same URL rule.
- `modootoday-stubs --twins` stays pages only: on classic GitHub Pages, posts and documents are listed with their HTML URLs. A site that wants their twins there builds with the plugin in GitHub Actions.
- This amends adr:modootoday/20261029201116 for collections; its other decisions stand.

## Consequences

- Agents that read `llms.txt` find every post and record, on every build.
- `llms-full.txt` grows by the bodies of all posts and documents; a large blog gets a large file.
- `modootoday-check --twins` still requires twins for pages only.
