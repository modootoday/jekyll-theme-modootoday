---
id: adr:modootoday/20261215181618
title: Pages change with a cross-document view transition the reader can turn off
status: active
created: 2026-12-15T18:16:18Z
updated: 2026-12-15T18:16:44Z
rel:
  governs: [_sass/modootoday/base, assets/css/modootoday.scss, lib/modootoday/check/config/keys/appearance]
---

# Pages change with a cross-document view transition the reader can turn off

## Context

Every page of a theme site is a full document load: a link click blanks the page and repaints the header, the sidebar and the text. Single-page apps hide that with a script router, which the theme does not have and its strict CSP keeps simple.

Cross-document view transitions do it without a script. One CSS rule, `@view-transition { navigation: auto; }`, on both the old and the new page, makes a same-origin navigation crossfade, and an element with the same `view-transition-name` on both pages morphs in place instead. The feature reached Baseline Newly available on 2026-12-08; a browser without it ignores the rule and loads the page as before. Both Sass engines the theme supports print the rule unchanged (tested 2026-12-15 with Ruby Sass 3.7.4 and Dart Sass).

The design scope of 2026-12-15 lists page transitions in the chrome track of P0, with the header and sidebar held still.

## Decision

- **On by default.** The core sheet prints `@view-transition { navigation: auto; }` inside `@media (prefers-reduced-motion: no-preference)`, so a reader who asks for less motion gets none.
- **The chrome stays put.** `.mt-header` is named `mt-header` and the doc sidebar `.mt-doc-nav` `mt-doc-nav`; each appears once on a page, as a name must. Their old snapshot is hidden and their new one is not animated, so the chrome switches at once and no frame shows two headers blended (the first-paint audit compares the header band of every frame with the settled page). Everything else uses the browser's default crossfade.
- **Outside the layers.** The at-rule is printed outside any `@layer` block; the two names sit in the base layer like the other base rules.
- **A site can turn it off.** `modootoday.view_transitions: false` in `_config.yml`, or `$mt-view-transitions: false` in the Sass hook, prints nothing. `modootoday-check` checks the key as a boolean.
- **The rule lives in the core sheet** as a base partial, `base/_transitions.scss` ([[adr:modootoday/20261104053143]]): both pages of a navigation must opt in, and every page links the core sheet.

## Consequences

- Readers on supporting browsers see a crossfade between pages; the header and the sidebar no longer flash. Screenshots and audits do not change: they load one page at a time.
- The core sheet grows by about 100 B gzip (4431 to 4536 B with Ruby Sass, 4462 to 4565 B with Dart Sass; cap 4608 B). That leaves 43 B: the next addition to the core sheet decides first whether the cap moves or something leaves.
- A layout that adds another persistent element gives it a unique `view-transition-name` in this partial.
- Same-origin only: a link to another site, or a site on another origin, loads as before.
