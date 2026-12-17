---
id: adr:modootoday/20261217012932
title: The course layout prints a start action
status: active
created: 2026-12-17T01:29:32Z
updated: 2026-12-17T01:29:32Z
rel:
  governs: [_layouts]
---

# The course layout prints a start action

## Context

The course layout printed the facts, the body and the
syllabus, but no way to begin: a reader had to find the first lesson in the syllabus at the end of the page (audit S5).

## Decision

- `layout: course` prints a start action, `p.mt-actions.mt-dx-start`, between the facts line and the body.
- `start: {label, url}` sets it. Without `start:`, it links the first lesson in `modules` that has a `url`, labelled
  with the new string `layouts.start` ("Start the course", in every theme language). `start: false`, or no lesson
  with a `url`, prints none.
- The link is the row's first link, so it takes the preset's primary-action look (adr:modootoday/20261216231716).

## Consequences

Existing course pages whose lessons have URLs gain the action with no change. The i18n catalogs gain one key, so a
site's own `_data/i18n/<lang>.yml` overrides may add `layouts.start`.
