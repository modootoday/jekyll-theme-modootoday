---
id: adr:modootoday/20261217050330
title: Long pages may skip rendering off-screen sections with content-visibility, opt in
status: active
created: 2026-12-17T05:03:30Z
updated: 2026-12-17T06:00:00Z
rel:
  governs: [_sass/modootoday/base/_visibility.scss]
---

# Long pages may skip rendering off-screen sections with content-visibility, opt in

## Context

Candidate 21 of [[research:modootoday/20261216220134]] (section 4.2): `content-visibility: auto` is Baseline since 2025-09-15 (research section 2.8) and lets the browser skip layout and paint of off-screen parts, which speeds up the first paint of long pages such as reference pages, yearly archives and changelogs. It has costs that make it unsafe as a blanket rule: `auto` always applies paint containment (content that overflows the box is clipped, and the box becomes the containing block of fixed-position descendants), a skipped box takes its height from `contain-intrinsic-size` until it is rendered (scroll position, the scrollbar and scroll-driven animations see the estimate), and printing must lay out everything.

## Decision

- **Opt in.** `modootoday.content_visibility: true`; off by default. Like the view transitions, the rules are compiled into the core sheet only when it is on (`$mt-content-visibility`), so sites that leave it off ship the same bytes.
- **Specificity.** The selector list sits in `:where()` (zero specificity, accepted by Ruby Sass 3.7.4 as in `components/bleed`), so `:is(…):has(:target) { content-visibility: visible }` wins over it; before, (0,3,0) lost to (0,5,0).
- **Which boxes.** Three kinds of long, self-contained blocks: a plain section of a doc page (`.mt-doc > .mt-section`) that is not a component (`[data-c]`), `bleed:` or `decor:` section, a year of the yearly archive (`.mt-archive-group`) and a release of the changelog layout (`.mt-dx-release`). Component sections are left out because several position content outside their box (the gallery's `:target` lightbox is `position: fixed`, the decor sits in the corner, bleed reaches the viewport edge) or measure their own size (charts, tables).
- **Estimate.** `contain-intrinsic-size: auto 20rem`: the `auto` keyword keeps the last rendered size, so a box scrolled past once stops moving the page. The fallback comes from the 99 plain sections of the docs site measured in Chromium: median 207 px (12.9rem) at 1280 px wide and 315 px (19.7rem) at 390 px, 75th percentile 294 px and 423 px. 20rem errs high on wide screens and is close on phones, where the gain matters most; a too-small estimate makes the page grow as the reader scrolls down, a too-large one makes it shrink, and either way the scrollbar thumb shifts until the blocks have been drawn once. A larger value (the earlier 30rem) would only overestimate more.
- **Clipping.** `overflow-clip-margin: .75rem`, so focus rings and shadows at the edge of a block are not cut off where the browser applies it to paint containment.
- **Anchors.** A block that holds the URL's target (`:has(:target)`) is always rendered. Find in page, fragment links and the accessibility tree reach skipped content in every engine that supports the property; the browser renders a block once it is the target of a search or a link.
- **Print.** The rules sit in `@media screen`, so the print sheet and a print preview lay out every block.

## Consequences

- On the first pass down a page the scrollbar and the reading progress bar of [[adr:modootoday/20261217050041]] move unevenly while estimates are replaced by real heights; scroll anchoring keeps the visible text in place.
- A doc page without `sections:` is one `div.mt-prose` and gains nothing; the setting helps sectioned pages, archives and changelogs.
- Content of a site that puts a fixed-position element inside a plain section would be positioned against that section; such content belongs in a component section.
