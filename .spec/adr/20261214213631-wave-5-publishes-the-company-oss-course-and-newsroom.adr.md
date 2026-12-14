---
id: adr:modootoday/20261214213631
title: Wave 5 publishes the company, oss, course and newsroom starters without the presets
status: active
created: 2026-12-14T21:36:31Z
updated: 2026-12-14T21:36:42Z
rel:
  governs: [.spec/sot/docs-demo-to-starter-map.sot.md]
  depends_on: [adr:modootoday/20261104171141, adr:modootoday/20261214184105]
---

# Wave 5 publishes the company, oss, course and newsroom starters without the presets

## Context

The map gave wave 5 four starters and one prerequisite, the `terminal` preset, which does not exist yet. The catalog also gives company the `studio` preset and course and newsroom the `editorial` preset. The eight rows (team, jobs, job, sponsors, news, news-article, course and book) render today with the theme defaults. As in waves 2 to 4, they need nothing a later preset would change: a starter that takes a preset keeps its pages and paths.

## Decision

- Wave 5 publishes four new template repositories, in English. The operator approved them on 2026-12-14.
  - `modootoday/jekyll-theme-modootoday-company-starter` takes team (`/team/`), jobs (`/careers/`) and job (`/careers/technical-writer/`).
  - `modootoday/jekyll-theme-modootoday-oss-starter` takes sponsors (`/sponsors/`).
  - `modootoday/jekyll-theme-modootoday-course-starter` takes course (`/course/`) and book (`/handbook/`).
  - `modootoday/jekyll-theme-modootoday-newsroom-starter` takes news (`/`) and news-article (`/energy/2026/12/08/winter-heating-bills/`).
- Each new starter's showcase label is in the interface catalogs (`showcase.starters.<name>`).
- The blog starter's `news/` page goes: the newsroom starter now shows the news layout, as the catalog planned.

## Consequences

- Of the 32 layout demos, 29 now link a live starter. The rest (events, event and episode) wait for wave 6.
- The team page leaves the docs measure check (`MEASURE_PAGES`); the starter audit measures `/team/` in the company demo build. The CI matrices of the starter, Lighthouse and visual jobs list the four starters.
- The presets stay separate designs. When one ships, the starters that take it keep their pages.
