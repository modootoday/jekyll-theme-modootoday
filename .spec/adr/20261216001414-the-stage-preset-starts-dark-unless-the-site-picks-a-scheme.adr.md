---
id: adr:modootoday/20261216001414
title: The stage preset starts dark unless the site picks a scheme
status: active
created: 2026-12-16T00:14:14Z
updated: 2026-12-16T00:14:30Z
rel:
  governs: [_sass/modootoday/presets]
---

# The stage preset starts dark unless the site picks a scheme

## Context

Stage is the last of the catalog's preset looks, for conference and podcast sites ([[adr:modootoday/20261215235712]]). The UI plan draws it on a dark page, and on 2026-12-15 the operator chose dark first over following the device, as long as the reader's own toggle still wins.

The theme already has that behavior: `color_scheme: auto-dark` prints `data-theme="dark"` on `<html>`, shows the theme toggle, and lets the reader's stored choice replace it before first paint.

## Decision

- **`preset: stage` makes `auto-dark` the default color scheme.** `config.html` applies it only when the site sets no `color_scheme`, so any explicit value, `auto` included, still wins.
- **The sheet:**
  - 16/24px corners, heading weight 800, uppercase h1 and h2 at 1.15 times the base size with -0.01em tracking (CJK keeps 0 through the base rule), and an uppercase hero title at the heading weight;
  - the primary button filled through `var(--mt-button-primary-bg, var(--mt-primary))`, as in product. In dark mode that is brand-400 with dark text.
- `modootoday-check` accepts `stage`.

## Consequences

- All six catalog looks (base and five presets) are available.
- The stage sheet is about 300 B gzip, with a 512 B cap.
- A reader who prefers light switches once; the toggle stores the choice for the site.
