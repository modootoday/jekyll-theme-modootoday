---
id: adr:modootoday/20261211025146
title: Wave 2 of the starter map moves its rows without the presets
status: active
created: 2026-12-11T02:51:46Z
updated: 2026-12-11T02:52:02Z
rel:
  governs: [.spec/sot/docs-demo-to-starter-map.sot.md]
  depends_on: [adr:modootoday/20261104171141]
---

# Wave 2 of the starter map moves its rows without the presets

## Context

[[sot:modootoday/docs-demo-to-starter-map]] gave wave 2 one prerequisite: the preset registry, its config key and the `base`, `editorial` and `product` presets, so that docs, blog and landing would be republished on them. None of that exists in the theme yet, and it is design work with its own tokens, byte caps and visual review. The rows of wave 2 do not need it. A row moves its URL once, and a starter that later takes a preset keeps its pages and paths.

One row does need new theme work: the hero module demo (`layouts/demo/orbit.md`) targets the landing home. The landing home keeps `layout: home` (section 6 of the map), and that layout draws no hero visual, script or poster. The map names this target the `product` preset's scene layer.

## Decision

- Wave 2 moves its rows now, on the starters as they are, and has no theme prerequisite:
  - archive goes to blog `/archive/`.
  - download goes to landing `/download/`.
  - reference goes to docs `/reference/`, and the API page to docs `/api/`.
  - minimal goes to landing `/thanks/`.
  - error, search and the strict CSP demo go to docs `/404.html`, `/search/` and `/`.
  - redirect goes to docs `/getting-started/`.
  - `code_theme: github` goes to docs `/guide/`.
  - The demo index becomes a stub to Page shells.
- The hero module row moves to wave 3, which republishes landing once the `product` preset and its scene layer exist.
- The presets stay planned work. Starters adopt them in the wave that ships each preset, with no change to any URL this wave publishes.
- A map row with no starter (`–`) moves inside the docs. Its target page lists the old path in `moved_from:`, and `script/docs-index` writes that stub with the other in-docs redirects.

## Consequences

- Of the 32 layout demos, 9 now link a live starter. Seven shell and feature URLs become stubs.
- The docs starter sets `code_theme: github`, so its code blocks use GitHub's palettes. The token contrast check of that palette moves to the docs starter's `guide/` page (`STARTERS.docs.contrast` in `test/system/audit/config.mjs`).
- The docs site no longer needs `assets/css/code-github.scss`. The orbit files stay in the docs until wave 3.
