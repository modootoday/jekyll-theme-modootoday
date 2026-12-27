---
id: adr:modootoday/20261226220004
title: Wave 7 migration of the orbit hero visual demo to landing-starter and docs cleanup
status: active
created: 2026-12-26T22:00:00Z
updated: 2026-12-27T03:15:00Z
rel:
  governs: [docs/layouts/demo/orbit.md, example/starters.yml, .spec/sot/docs-demo-to-starter-map.sot.md]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261104171141, sot:modootoday/docs-demo-to-starter-map, adr:modootoday/20261226220003]
---

# Wave 7 migration of the orbit hero visual demo to landing-starter and docs cleanup

## Context

`sot:modootoday/docs-demo-to-starter-map` tracks 46 demo rows across 8 waves. Seven waves (`1`–`6` and `8`) are `done`; **Wave 7** (`docs/layouts/demo/orbit.md` -> `landing` home hero) is the sole remaining open row. At the same time, `landing` is one of only two starters with zero image assets under `assets/images/`. Closing Wave 7 inside Wave B3 finishes the entire demo-to-starter migration and upgrades `landing`'s hero simultaneously.

## Decision

### 1. Move `orbit` visual into `landing-starter`

- Copy into `landing-starter` (`example/landing/` repo):
  - `_includes/sections/orbit-stage.html`
  - `assets/js/hero/orbit.js` (audited for strict CSP and Trusted Types `QA_TT=1`: zero `innerHTML`, zero inline style strings, clean `prefers-reduced-motion` poster fallback)
  - `assets/css/orbit.css`
  - `assets/images/hero/orbit-640.webp` and `assets/images/hero/orbit-960.webp`
- Register `orbit` under `modootoday.scripts` in `landing-starter/_config.yml`:
  ```yaml
  scripts:
    orbit: {src: /assets/js/hero/orbit.js, css: /assets/css/orbit.css}
  ```
- Wire `hero: {c: split, visual: orbit-stage, script: orbit, turn: 12, poster: {path: /assets/images/hero/orbit-960.webp, srcset: "/assets/images/hero/orbit-640.webp 640w, /assets/images/hero/orbit-960.webp 960w", width: 960, height: 960}}` on `landing-starter/index.md`.
- Verify `landing` under strict CSP, `QA_TT=1`, reduced motion, JS-off poster rendering, and Lighthouse `>= 95/100/100/100`.

### 2. Convert `docs/` demo page to redirect stub & clean up obsolete files

- Update `sot:modootoday/docs-demo-to-starter-map` Wave 7 status to `done` and record `/` as the target path in `landing`.
- Regenerate `docs/layouts/demo/orbit.{md,ko.md,ja.md}` as redirect stubs targeting `https://modootoday.github.io/jekyll-theme-modootoday-landing-starter/`.
- Remove obsolete demo-only files from `docs/`:
  - `docs/_includes/sections/orbit-stage.html`
  - `docs/assets/js/hero/orbit.js`
  - `docs/assets/css/orbit.css`
  - `docs/assets/images/hero/orbit-640.webp` and `docs/assets/images/hero/orbit-960.webp`
  - `orbit` entry in `docs/_config.yml` `modootoday.scripts`
- Update `test/system/audit/config.mjs` (remove `layouts/demo/orbit/` from `PAGES`, `PAGE_TYPES.visual`, and `CSP_PAGES`, shifting the visual-script page check to `landing` in `STARTERS`) and update `test/project/docs_moves_test.rb`.

## Consequences

- Completes 8/8 waves in `sot:modootoday/docs-demo-to-starter-map` (`46/46` rows migrated).
- Eliminates `landing`'s zero-image gap with a real, progressive-enhancement hero module and poster under strict CSP + Trusted Types.
- Removes the last demo-only script/style bundle from `docs/`.
