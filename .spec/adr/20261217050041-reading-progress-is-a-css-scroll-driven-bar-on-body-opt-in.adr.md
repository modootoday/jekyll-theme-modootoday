---
id: adr:modootoday/20261217050041
title: Reading progress is a CSS scroll-driven bar on body, opt in
status: active
created: 2026-12-17T05:00:41Z
updated: 2026-12-17T05:00:41Z
rel:
  governs: [_sass/modootoday/base/_reading.scss, _layouts/default.html]
---

# Reading progress is a CSS scroll-driven bar on body, opt in

## Context

Candidate 10 of [[research:modootoday/20261216220134]] (section 4.2): long docs pages and posts benefit from a sign of how far the reader is. A script that listens to `scroll` would be one more module under the strict CSP and runs on the main thread. Scroll-driven animations are Baseline since 2026-10-27 (research section 2.8), and the theme already uses them behind `@supports` for table edges and the reveal.

## Decision

- **Opt in.** `modootoday.reading_progress: true` turns it on; off by default. The rules are compiled into the core sheet only when it is on (`$mt-reading-progress`, like `$mt-view-transitions`), so a site that leaves it off ships the same bytes as before and no extra request either way. On, the core sheet grows by about 150 B gzip.
- **Where.** Every page gets the `mt-reading` class on `body`; front matter `reading_progress: false` leaves it off on one page.
- **Drawing.** `body.mt-reading::before` is a fixed 3 px bar in the `primary` color at the top edge (below the safe-area inset), scaled from 0 to 1 along the inline axis by `animation-timeline: scroll(root block)`, growing from the right on right-to-left pages. `pointer-events: none`; it sits above the sticky header (z-index 25) and below the skip link (30).
- **Assistive technology.** A generated box with empty `content` has no accessible node: the bar is decorative and is not announced, focused or read. The scroll position it shows is what the scrollbar already exposes.
- **Gates.** Inside `@supports (animation-timeline: scroll())` and `@media screen and (prefers-reduced-motion: no-preference)`: no bar where scroll timelines are missing, in print, or for readers who ask for less motion (WCAG 2.3.3, research section 1.3). It moves only with the reader's own scrolling, so WCAG 2.2.2 does not ask for a pause control.

## Consequences

- With `content_visibility: true`, sections not yet rendered count with their estimated height, so the bar can move unevenly on the first pass down a long page.
- A site that wants it on only some layouts turns it on and opts out pages with front matter; per-layout control is left for later.
- Forced colors mode drops the bar's background color, which is acceptable for a decorative element.
