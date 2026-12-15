---
id: adr:modootoday/20261215225612
title: A preset is one sheet linked after the theme's sheets; studio is the first
status: active
created: 2026-12-15T22:56:12Z
updated: 2026-12-15T22:56:22Z
rel:
  governs: [_sass/modootoday/presets]
---

# A preset is one sheet linked after the theme's sheets; studio is the first

## Context

Every starter renders with the base look; the catalog names six presets (base, editorial, product, studio, stage, terminal) but the theme had no way to choose one. The UI plan of 2026-12-15 fixes each preset's values, and the operator settled its open questions the same day: product alone fills its primary button with the brand color, stage is dark first, editorial sets only headings in serif, and studio comes first because the portfolio and company starters wait for it.

A preset could have gone into the core sheet, but the core sheet has 43 B left under its cap ([[adr:modootoday/20261215181618]]), and a site that uses no preset should not pay for any.

## Decision

- **`modootoday.preset: <name>`** links `assets/css/modootoday/presets/<name>.css` after every theme sheet, in both `css` modes, and before the site's own sheets and inline `tokens`. A site's choices therefore still win over the preset's. `modootoday-check` accepts only the names that have a sheet.
- **A preset sheet holds only what differs from base**: custom property values in the tokens layer, then the few rules a token cannot express, in the base and components layers. It is a fixed registry row with its own gzip cap.
- **studio**: square corners (`radius` and `radius-lg` 0), heading weight 500 with -0.035em tracking (the base CJK rule keeps 0 for Korean, Japanese and Chinese), h1 and h2 at 1.3 times the base size (the hero title keeps its `hero-title-size` hook, which only a site sets), a 40rem measure, and a primary action drawn as a ruled text link in the foreground color.
- The other presets follow in this order: editorial, product, stage, terminal. Each adds one partial, one sheet and one registry row, and widens the checker's list.

## Consequences

- A site sets one key to change its look without touching Markdown or page paths.
- The studio sheet is about 330 B gzip (cap 512 B); sites without a preset load nothing more.
- The starters switch to their preset after the release that ships it, since they pin the gem.
