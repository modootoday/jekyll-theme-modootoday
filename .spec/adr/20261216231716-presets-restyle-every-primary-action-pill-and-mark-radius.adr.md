---
id: adr:modootoday/20261216231716
title: Presets restyle every primary action; pill and mark radius tokens
status: active
created: 2026-12-16T23:17:16Z
updated: 2026-12-16T23:17:16Z
rel:
  governs: [_sass/modootoday/presets]
---

# Presets restyle every primary action; pill and mark radius tokens

## Context

The audit after 1.12.0 (P1 to P3, P5) found that each preset restyled only `.mt-actions > a:first-child`. The other primary actions are built by `mt-kit-button` under their own classes (`.mt-mk-btn` on the marketing layouts, `.mt-detail-btn` on detail pages, `.mt-search-submit` on the search page), so studio showed filled buttons and product and stage showed neutral ones on those pages. Pills, chips, tags, badges, the plan flag, the billing switch and the header brand mark used literal radii (999px, .4rem), so a square or slightly rounded preset could not reach them. The marketing page title used the hero size and a fixed weight, so it ignored the preset's heading scale, and every plan on a pricing grid had a primary link.

## Decision

- **One contract for primary actions.** `_sass/modootoday/presets/_primary.scss` holds two selector lists. Primary links: `.mt-actions > a:first-child` (with the `.mt-home` and `.mt-shell-minimal` copies), `a.mt-mk-btn:first-child` and `a.mt-detail-btn:first-child`. Form submits: `button.mt-mk-btn:first-child` and `.mt-search-submit`. A text-link preset (studio: ruled link; editorial: underlined link) restyles the links and leaves form submits as filled buttons in its own shape, because a submit drawn as a link loses its affordance. A brand preset (product, stage) fills both with the brand color through the `button-primary-*` hooks, which a site still sets. A new primary class joins these lists.
- **Two new semantic tokens.** `radius-pill` (default `var(--mt-p-radius-full)`, 999px) for pills, chips, tags, badges, the plan flag and the billing switch, and `radius-mark` (default `.4rem`) for the header brand mark. Both are public: a site sets them in `modootoday.tokens` or the token bridge. Studio sets 0 and 0, editorial 2px and 4px, terminal 4px and 6px.
- **One primary per pricing grid.** Only `.mt-plan-recommended` keeps the primary look (whatever the preset makes it); the other plans' first links take the secondary, outlined look. The recommended plan gets a 2px ring in `primary`. This covers `layout: pricing` and `c: pricing` sections.
- **Marketing titles are h1s.** `.mt-mk-head h1` no longer sets size, weight or tracking, so base and the preset's h1 rules apply; `hero-title-size` is for heroes only.
- **Wide pages keep a reading measure.** Paragraphs, quotes and unclassed lists placed directly in a `layout: wide` page stop at `measure`; tables, grids and sections keep the container.

## Consequences

- Every starter shows one primary style per page, in its preset's look.
- The preset sheets grow by 45 to 80 B gzip and stay under their 512 B caps.
- A site that set `--mt-hero-title-size` to size marketing titles now sizes them as h1s; it sets `h1` in its own sheet instead.
- A pricing grid without a recommended plan has no primary link.
