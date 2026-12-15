---
id: adr:modootoday/20261215210220
title: "Interactions use native HTML first: details items can share a name, the menus stay details"
status: active
created: 2026-12-15T21:02:20Z
updated: 2026-12-15T21:02:38Z
rel:
  governs: [_includes/modootoday/markdown/c]
---

# Interactions use native HTML first: details items can share a name, the menus stay details

## Context

The design scope of 2026-12-15 puts "interactions without JavaScript" in P1: use the platform's own elements where they now do what a theme script did. Three candidates were looked at.

- **Exclusive disclosure.** Several `<details>` elements with the same `name` form a group in which opening one closes the others. Chromium, Safari and Firefox all ship it (Baseline since September 2024); an older browser ignores the attribute and lets several stay open.
- **Animated disclosure.** `::details-content` with `interpolate-size: allow-keywords` lets a `<details>` panel transition to an automatic height. Only some engines support it; the rest ignore the rule.
- **Menus as popovers.** A `popover` element opened by a `popovertarget` button also needs no script and lands in the top layer.

`c: accordion` already builds a disclosure with a script, and its markup (`h3 > button[aria-expanded]`) is a documented part; `c: details` and `c: faq` already print native `<details>`. The header menus are `details.mt-menu` (the language switch, nav groups and the mobile sheet); without JavaScript they still open, and `chrome/menu.js` adds Escape, arrow keys and outside click ([[adr:modootoday/20261104053147]]).

## Decision

- **`exclusive: true` on a `c: details` or `c: faq` section** gives every item `name="mt-x-<section name>"`, so the browser keeps one open. The default stays independent items. It is a section param in `_data/components.yml`, so `modootoday-check` accepts only `true` or `false`.
- **`c: accordion` stays as it is.** Rebuilding it on `<details>` would change a documented part; a site that wants a script-free accordion uses `c: details` with `exclusive: true`.
- **Details panels ease open** where the browser supports `interpolate-size`, inside `@supports` and `prefers-reduced-motion: no-preference`; elsewhere they switch at once as before.
- **The menus stay `<details>`.** A popover menu would gain the top layer but changes the menus' markup, and in a browser without `popover` it neither opens nor stays hidden the way the theme styles it, while `<details>` opens in every browser. The light dismiss a popover gives is already done by `menu.js`. The question returns if the menus need the top layer.

## Consequences

- An FAQ or a list of answers can behave like an accordion with no script and no extra bytes of JavaScript.
- The details sheet grows from about 500 to 558 B gzip; its cap moves from 512 to 640 B, the cap of the FAQ sheet.
- A site that styles `.mt-details` keeps working: the class and markup are unchanged, only `name` is added when asked for.
