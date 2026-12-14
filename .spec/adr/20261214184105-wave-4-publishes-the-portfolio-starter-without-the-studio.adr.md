---
id: adr:modootoday/20261214184105
title: Wave 4 publishes the portfolio starter without the studio preset
status: active
created: 2026-12-14T18:41:05Z
updated: 2026-12-14T18:41:27Z
rel:
  governs: [.spec/sot/docs-demo-to-starter-map.sot.md]
  depends_on: [adr:modootoday/20261104171141, adr:modootoday/20261211112443]
---

# Wave 4 publishes the portfolio starter without the studio preset

## Context

The map gave wave 4 two starters, portfolio and marketplace, and two prerequisites:
- the `studio` preset;
- the marketplace data shape.

Neither exists yet. The portfolio rows (portfolio, project, links and resume) render today with the theme defaults. As in waves 2 and 3, they need nothing a later preset would change: a starter that takes a preset keeps its pages and paths. The marketplace starter has one row, the list and table filter, and it needs the data shape first.

## Decision

- Wave 4 publishes one new template repository, `modootoday/jekyll-theme-modootoday-portfolio-starter`, in English. The operator approved it on 2026-12-14.
- Four rows move to it:
  - portfolio (`/work/`);
  - project (`/work/harbor-app/`);
  - links (`/links/`);
  - resume (`/resume/`).
- The marketplace starter and the filter row move to a new wave 8, published when the marketplace data shape ships. The docs starter's `/plugins/` page is not their target: its `filter:` key already names the card filter field.
- The portfolio starter's showcase label is in the interface catalogs (`showcase.starters.portfolio`).

## Consequences

- Of the 32 layout demos, 21 now link a live starter.
- The project page leaves the docs measure check (`MEASURE_PAGES`). The starter audit measures `/work/harbor-app/` in the portfolio demo build instead, and the CI matrices of the starter, Lighthouse and visual jobs list the portfolio starter.
- The `studio` preset stays a separate design. When it ships, the portfolio starter takes it without moving a page.
