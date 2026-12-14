---
id: adr:modootoday/20261214230412
title: Wave 6 publishes the conference and podcast starters without the stage preset
status: active
created: 2026-12-14T23:04:12Z
updated: 2026-12-14T23:04:22Z
rel:
  governs: [.spec/sot/docs-demo-to-starter-map.sot.md]
  depends_on: [adr:modootoday/20261104171141, adr:modootoday/20261214213631]
---

# Wave 6 publishes the conference and podcast starters without the stage preset

## Context

The map gave wave 6 three prerequisites:
- the `stage` preset;
- a schedule;
- audio.

The preset does not exist yet. The other two are in the theme: the events layout lists sessions with a date tile and a calendar file, and the episode layout plays an `audio:` file and links a `transcript:`. The three rows (events, event and episode) render today with the theme defaults. As in waves 2 to 5, they need nothing a later preset would change.

## Decision

- Wave 6 publishes two new template repositories, in English. The operator approved both on 2026-12-14.
  - `modootoday/jekyll-theme-modootoday-conference-starter` takes events (`/schedule/`) and event (`/sessions/opening-talk/`).
  - `modootoday/jekyll-theme-modootoday-podcast-starter` takes episode (`/episodes/3/`). Its episodes play a three-second sample tone, so the demo carries no recording.
- Each new starter's showcase label is in the interface catalogs.

## Consequences

- Every one of the 32 layout demos now links a live starter. The docs keep the hero module stub for wave 7 and the filter stub for wave 8.
- The docs measure check has no page left (`MEASURE_PAGES` is empty). The starter audit measures the schedule and an episode in the conference and podcast demo builds, and the CI matrices list both starters.
- The `stage` preset stays a separate design.
