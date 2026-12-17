---
id: adr:modootoday/20261217123958
title: "Blog, author and archive pages share one chrome: a breadcrumb and no doc sidebar"
status: active
created: 2026-12-17T12:39:58Z
updated: 2026-12-17T12:39:58Z
rel:
  governs: [_layouts/archive.html]
---

# Blog, author and archive pages share one chrome: a breadcrumb and no doc sidebar

## Context

The docs site showed three chromes for blog-type pages: the blog index had a breadcrumb, author pages had none, and category archives had the doc sidebar (audit L41). Below 64rem the doc sidebar disclosure was labelled with the generic sidebar label ("Docs") on pages outside every nav group (L35).

## Decision

- Blog, author and archive pages share one chrome: a breadcrumb and no doc sidebar or table of contents. `_layouts/author.html` prints the breadcrumb; `_layouts/archive.html` sets `mt_sidebar: false`, which `_layouts/doc.html` and the body class honour.
- The mobile sidebar summary names the current nav group; outside every group it names the page's breadcrumb section (its first parent page that exists), else the page title, and only then the label.

## Consequences

Category and tag archives lose the doc sidebar on sites that have one. A site that wants it back shadows the archive layout.
