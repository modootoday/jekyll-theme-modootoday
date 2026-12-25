---
id: adr:modootoday/20261225014502
title: Complete component colocation (56/56) via deterministic projection
status: active
created: 2026-12-25T01:45:02Z
updated: 2026-12-25T01:45:02Z
rel:
  governs: [src/components, script/components, _sass/modootoday/components, _includes/modootoday, assets]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261221165344, adr:modootoday/20261224135005, adr:modootoday/20261225014501, sot:modootoday/modularity-and-extensibility]
---

# Complete component colocation (56/56) via deterministic projection

## Context

`v2.4.0` brought component colocation to `26/56` (`content` 9, `chrome` 7, `structure` 9, `data/chart` 1). Under the zero-residual release completeness rule (`adr:modootoday/20261225014501`), `v2.5.0` finishes the remaining 30 components so every shipped component has a single authoritative directory under `src/components/<ns>/<id>/`.

Exact remaining 30 components:
- `showcase/` (10): `card`, `contributors`, `cta`, `gallery`, `install`, `linkcards`, `pricing`, `push`, `quote`, `subscribe`
- `media/` (4): `diagram`, `embed`, `figure`, `widget`
- `doc/` (3): `page-actions`, `sidebar`, `toc`
- `marketing/` (2): `cta`, `hero`
- Single-component namespaces (11): `bleed/bleed`, `figure/figure-svg`, `filter/filter`, `footer/footer`, `lists/lists`, `loading/loading`, `search/search`, `table-stack/table-stack`, `table/table`, `terminal/terminal`, `visual/visual`

## Decision

1. Migrate all 30 remaining components into `src/components/<ns>/<id>/{manifest.yml,style.scss,template.html,test.rb}` (including `script.js` references where applicable without breaking `esm-manifest.mjs` / `css-manifest.mjs` parity).
2. Keep every directory at or under `12` tracked files (`showcase/` reaches `10/12`), every code file `<= 150` lines, and every test file `<= 300` lines.
3. Require **byte-identical** projected output in `_sass/modootoday/components/<ns>/_<id>.scss` and templates verified by `script/components/components-build --check` in CI.
4. Run all `56` component `test.rb` suites on both `github-pages` (Ruby Sass 3.7) and `jekyll4` (Dart Sass) with zero regressions and zero changes to public runtime shadowing paths or `md-components v1`.

## Consequences

Eliminates split component authorship completely (`56/56` colocated), removing the last mid-wave migration residual from the repository.
