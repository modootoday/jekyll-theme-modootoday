---
id: adr:modootoday/20261217141555
title: A post card without an image is a text card
status: active
created: 2026-12-17T14:15:55Z
updated: 2026-12-17T14:15:55Z
rel:
  governs: [_sass/modootoday/blog]
---

# A post card without an image is a text card

## Context

In a grid or magazine list where any card has a cover, a card without one drew an empty bordered 16:9 box so its meta and title lined up with the row. On the newsroom front page a story without `image:` looked like a broken picture. A post without an image is legitimate.

## Decision

- A card without a cover in such a list draws no box: it is a text card whose meta, title and excerpt start at the top of its cell (flex instead of the shared subgrid tracks).
- The other cards keep the subgrid, so covers, meta and titles still line up among the cards that have covers; the column grid is unchanged.
- This holds for every list built from `blog/list.html`: blog grids, the news front page and its sections, and related posts.

## Consequences

An image-less story's title sits higher than its neighbours' titles in the same row. Lists with no covers at all are unchanged.
