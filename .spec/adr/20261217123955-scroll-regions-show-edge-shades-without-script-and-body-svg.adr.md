---
id: adr:modootoday/20261217123955
title: "Scroll regions show edge shades without script, and body SVG illustrations scale to the column"
status: active
created: 2026-12-17T12:39:55Z
updated: 2026-12-17T12:39:55Z
rel:
  governs: [_sass/modootoday/tools]
---

# Scroll regions show edge shades without script, and body SVG illustrations scale to the column

## Context

The post-1.12 audit found clipped scroll regions with no cue: long code lines (L30), SVG figures cropped at 360px (L21), the sticky table of contents cut mid-item and the tab strip cut at its edge (L29). Body tables already drew edge shades with local backgrounds. Diff blocks tinted each line only to the box edge, so a long line scrolled out of its tint (L22).

## Decision

- One Sass mixin, `mt-scroll-shade` (`tools/_mixins.scss`), draws the table's cue on any scroll region with CSS only (CSP-safe): two covers in the region's fill scroll with the content and hide two shades fixed at the edges, so a shade shows only on a side with more to scroll. `pre` (its fill is `code-background`), `.mt-figure-scroll`, the tab strip and, from 64rem, the sticky table of contents and sidebar use it; the last two run top to bottom.
- The covers take `--mt-scroll-bg` (default the page background); a bleed band, feature and link cards, pricing plans, marketing grid cards and docs-extra columns set it to their own fill, so a strip inside them has no page-coloured patches.
- Only a filled region (`pre`) paints a background colour, written first as a plain `background` so it stays where `color-mix()` is unknown; the other regions stay transparent and show their container's fill.
- An SVG image in a page body (`figure.mt-figure-svg` that is not a `diagrams:` entry) scales to the column (`min-width: 0`); a diagram keeps `--mt-figure-min-width` or its `min_width` step and scrolls.
- In a ```diff block `pre code` is a grid, so every line box takes the widest line and a tint runs to the scroll end.

## Consequences

Scroll regions show where more content is in every browser, with no script. Body SVG illustrations get smaller on phones instead of scrolling; a site that wants one to scroll draws it as a diagram entry. A region whose background a site changes with its own CSS should set `--mt-scroll-bg` too (a `pre` reads `code-background`).
