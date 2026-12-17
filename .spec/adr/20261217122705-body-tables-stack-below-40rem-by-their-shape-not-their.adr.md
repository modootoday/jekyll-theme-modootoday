---
id: adr:modootoday/20261217122705
title: "Body tables stack below 40rem by their shape, not their rendered text"
status: active
created: 2026-12-17T12:27:05Z
updated: 2026-12-17T17:00:00Z
rel:
  governs: [assets/js/modootoday/data/table-stack.js, _sass/modootoday/components/table]
---

# Body tables stack below 40rem by their shape, not their rendered text

## Context

The post-1.12 audit (L19, L20) found two- and three-column tables at 360px breaking words in the middle ("updat e", "headin gs", `news-artic/le`): below 40rem every later cell had `overflow-wrap: anywhere`, so a squeezed table always fit and `table-stack.js`, which stacked a two- or three-column table only when its region scrolled, never stacked it. Four-column tables stacked when a cell passed six lines. Both tests read the rendered text, and CJK text breaks between any two characters, so the same table stacked in English and stayed three narrow columns in Korean and Japanese.

## Decision

- No table cell breaks inside a word to make a table fit: cells of two- and three-column tables use `overflow-wrap: break-word` at every width, so only a word or code span longer than its column breaks; a table that still cannot fit scrolls, with the existing edge shade.
- Below 40rem `table-stack.js` decides from the table's shape: a plain body table of three or more columns (header cells counted by `colspan`) always stacks into labelled blocks, each cell labelled by the header above its column; a two-column table stacks only when its region scrolls, which only a word or code span longer than its column can cause, and those are mostly the same in every language.
- The classes `mt-table--stack`, `mt-table--dl` and `mt-table--fixed` stay the hooks for a site's own HTML; `mt-table--fixed` still keeps a table from stacking. Page bodies get no new switch (kramdown attribute lists stay outside the rules).

## Consequences

Every language stacks the same body tables at a phone width. Three-column tables that used to fit by breaking words now stack, so a page can grow taller below 40rem; tables of four or more columns no longer scroll sideways with a sticky first column on phones. Without JavaScript a table that cannot fit scrolls instead of breaking words.
