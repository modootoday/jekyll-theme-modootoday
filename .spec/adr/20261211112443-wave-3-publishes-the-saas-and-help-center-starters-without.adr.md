---
id: adr:modootoday/20261211112443
title: Wave 3 publishes the saas and help-center starters without the presets
status: active
created: 2026-12-11T11:24:43Z
updated: 2026-12-11T11:24:55Z
rel:
  governs: [.spec/sot/docs-demo-to-starter-map.sot.md]
  depends_on: [adr:modootoday/20261104171141, adr:modootoday/20261211025146]
---

# Wave 3 publishes the saas and help-center starters without the presets

## Context

The map gave wave 3 three prerequisites:
- the product features;
- the sibling-language mode;
- the `product` preset's scene layer, for the hero module row that [[adr:modootoday/20261211025146]] moved here.

The sibling-language mode is in the theme: a translation sits beside its page as `page.ko.md` with `lang:` and `permalink:`. Its layouts (feature, case-study, brand, contact, changelog, roadmap, glossary, hub, wide and error) all render today. The presets, the scene layer among them, do not exist yet. As in wave 2, the rows need nothing a later preset would change. A starter that takes a preset keeps its pages and paths.

## Decision

- Wave 3 publishes two new template repositories. The operator approved both on 2026-12-11.
  - `modootoday/jekyll-theme-modootoday-saas-starter`, in English.
  - `modootoday/jekyll-theme-modootoday-help-center-starter`, in English, Korean and Japanese in sibling mode, with an Arabic 404 page.
- Ten rows move:
  - Saas takes wide (`/`), feature (`/features/analytics/`), case-study (`/customers/northwind/`), brand, contact, changelog and roadmap.
  - Help-center takes hub (`/`), glossary (`/glossary/`) and the right-to-left error page (`/ar/404.html`).
- The hero module row moves to a new wave 7, which republishes landing when the `product` preset and its scene layer ship.
- Each new starter's showcase label is in the interface catalogs (`showcase.starters.saas`, `showcase.starters.help-center`). A demo that pins an older release names only the theme until it moves to the release that has them.

## Consequences

- Of the 32 layout demos, 17 now link a live starter.
- The docs QA loses the wide and right-to-left error demos. The starter audit opens the same layouts on the saas and help-center demo builds (`qa:` in `example/starters.yml`), and the CI matrices of the starter, Lighthouse and visual jobs list both starters.
- The docs site's changelog feed demo (`layouts/docs-extra/changelog.xml`) goes with its page. The saas starter publishes its own `changelog.xml`.
