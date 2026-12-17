---
id: adr:modootoday/20261217124002
title: "Dark code blocks sit one grey step above the page, skeletons use border greys, and the hero title floor is 2.25rem"
status: active
created: 2026-12-17T12:40:02Z
updated: 2026-12-17T12:40:02Z
rel:
  governs: [_sass/modootoday/tokens]
---

# Dark code blocks sit one grey step above the page, skeletons use border greys, and the hero title floor is 2.25rem

## Context

Low-contrast surfaces (audit L33): the skeleton shimmer ran from `muted` (gray-50) to `accent` (gray-100) on white, nearly invisible; dark code blocks (`#171717`) barely stood apart from the page (`#0a0a0a`). At 360px the hero title floor of 40px split 14-letter words in es, it and de homes (D29).

## Decision

- Skeletons shimmer from `accent` to `border`, the line under a text skeleton is `accent`.
- The dark `code-background` is gray-800 (`#262626`), one step above `muted`; every dark code token keeps 4.5:1 on it (red-400 is the lowest at 4.51:1). Light is unchanged.
- The `hero-title-size` hook default is `clamp(2.25rem, 1.5rem + 3vw, 3.5rem)`: 36px below about 400px, the same as before from about 533px.

## Consequences

Visible skeletons and code blocks in both schemes; hero titles at phone widths are 4px smaller. Sites that set these tokens or the hook keep their values.
