---
id: adr:modootoday/20261215235712
title: "The editorial, product and terminal presets, and a preset may give a hook its own fallback"
status: active
created: 2026-12-15T23:57:12Z
updated: 2026-12-15T23:57:30Z
rel:
  governs: [_sass/modootoday/presets]
---

# The editorial, product and terminal presets, and a preset may give a hook its own fallback

## Context

[[adr:modootoday/20261215225612]] made a preset one sheet linked after the theme's sheets and shipped studio. The UI plan of 2026-12-15 gives the values of the others, and the operator's choices settle the open points. Editorial sets serif in headings only. Product alone fills its primary button with the brand color. Stage is dark first, which touches the color scheme and comes in its own change.

The CSS test required every use of a hook to fall back to the hook's default. Product's button needs a different fallback: the brand color where base uses the foreground. A site's own `--mt-button-primary-bg` must still win over it.

## Decision

- **editorial** (blog, course, newsroom):
  - a system serif stack for headings, a paper background `#fbfaf6` in light mode, 2/4px corners and a 38rem measure;
  - the primary action is an underlined link;
  - Korean, Japanese and Chinese headings stay sans, because system serifs for those scripts read poorly. Body text is sans everywhere.
- **product** (landing, saas):
  - 12/16px corners, heading weight 700 with -0.025em tracking, and h1 and h2 1.1 times the base size;
  - the hero title takes the heading weight;
  - the primary button is filled with `var(--mt-button-primary-bg, var(--mt-primary))`, so a site's hook still wins.
- **terminal** (oss): monospace headings for Latin scripts (CJK stay sans), h1 and h2 0.95 times the base size, 4/6px corners, a 48rem measure, and a gray-50 page with gray-100 code panels in light mode.
- **studio** gets its larger hero title back, read through `var(--mt-hero-title-size, clamp(2.5rem, 1.5rem + 4vw, 4.5rem))`.
- **A preset may give a hook its own fallback.** The theme still never declares a hook, presets included. `test/theme/css_test.rb` checks fallbacks against the default only in the sheets outside `presets/`.
- **Light backgrounds only.** A preset that changes the background or muted color sets it on `:root`. The dark blocks are more specific, so dark mode keeps its own values.
- `modootoday-check` accepts `editorial`, `product`, `studio` and `terminal`.

## Consequences

- Five of the six catalog looks are one setting away. Each sheet is under 350 B gzip, with a 512 B cap each.
- The presets that draw the primary action as a link (editorial, studio) drop its fill even where a site sets the button hooks. A site that wants a filled button there sets its own rule or chooses another preset.
- Stage follows in a separate change, because it decides the default scheme.
