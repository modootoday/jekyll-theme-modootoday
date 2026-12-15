---
id: adr:modootoday/20261215002214
title: Wave 8 publishes the marketplace starter and moves the filter demo into it
status: active
created: 2026-12-15T00:22:14Z
updated: 2026-12-15T00:22:24Z
rel:
  governs: [.spec/sot/docs-demo-to-starter-map.sot.md]
  depends_on: [adr:modootoday/20261104171141, adr:modootoday/20261214230412]
---

# Wave 8 publishes the marketplace starter and moves the filter demo into it

## Context

The map gave wave 8 one prerequisite: the marketplace data shape. The theme already has everything that shape needs:
- record sets (`modootoday.records`) write one page per item of a data file, as the docs starter does with its plugins;
- the integrations layout lists them with a category filter and a text filter;
- section filters (`filter:` on a `sections:` item) narrow a list or a table, with buttons per value of a column.

Wave 7 moves the hero module demo into the landing starter and waits for the `product` preset's scene layer, which is a design. It adds no starter. Wave 8 does not depend on it.

## Decision

- Wave 8 publishes `modootoday/jekyll-theme-modootoday-marketplace-starter`, in English, as a template repository. The operator approved it on 2026-12-15.
  - Plugins and skills are two record sets with category and text filters.
  - It also has publishers (team), a submit page, a listing policy (legal), search and a catalog file at `api/catalog.json`, published byte for byte (`--byte-exact=api`).
- The filter demo row moves to the starter's submit page (`/submit/`), which filters a list by text and a table by the values of its Required column. The docs page becomes a redirect stub. The docs links to it point at the submit page.
- The checks of the filter page move with the row into the starter audit:
  - the `filter` page type's budget;
  - the strict CSP check.

  The docs component probe no longer opens the page.
- The starter's showcase label is in the interface catalogs.

## Consequences

- The catalog's thirteen starters are all published. The docs keep one demo, the hero module of wave 7.
- The starter, Lighthouse and visual matrices list marketplace.
