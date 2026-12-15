---
id: adr:modootoday/20261215152921
title: Color comes from three site inputs mixed at runtime in oklab
status: active
created: 2026-12-15T15:29:21Z
updated: 2026-12-15T15:37:21Z
rel:
  governs: [_sass/modootoday/tokens, assets/css/modootoday.scss, lib/modootoday/check/config/keys/appearance]
---

# Color comes from three site inputs mixed at runtime in oklab

## Context

A site changes the theme's color today by rewriting semantic tokens one by one, in `modootoday.tokens` and again in `tokens_dark`, or in the three maps of the Sass hook ([[adr:modootoday/20261102232225]]). A brand color touches `primary`, `brand`, `ring`, `link` and the surfaces around them, twice. Nothing derives the dark values from the light ones, and the theme has no high-contrast scheme.

The platform now covers this without a script or a build step the theme does not have:

- `color-mix()` is Widely available (web-features `color-mix`, since 2025-11-09). Ten theme sheets already use it, in `srgb`. Mixing in `oklab` keeps the perceived lightness steps even.
- `prefers-contrast` is Widely available (Baseline 2022).
- `contrast-color()` is Newly available (since 2026-04-10); relative color syntax is Newly available and reaches Widely in 2027-03; `light-dark()` became Widely available on 2026-11-13.
- Both Sass engines the theme supports pass these functions through unchanged: Ruby Sass 3.7.4 (the GitHub Pages stack) and Dart Sass (Jekyll 4) compiled `color-mix(in oklch, ...)`, `oklch(from ...)`, `contrast-color()`, `light-dark()` and `@view-transition` verbatim in a test on 2026-12-15.

The design scope of 2026-12-15 puts these foundations first (P0): the presets, the components and the expressive layers all read color from them.

## Decision

- **Three inputs.** `accent` (a color), `neutral` (`neutral`, `warm` or `cool`) and `contrast` (`standard` or `more`). A site sets them in `_config.yml` as `modootoday.color: {accent, neutral, contrast}`, which `assets/css/modootoday.scss` passes to Sass at compile time (the route of `$mt-font-langs`), or as `$mt-color` in the Sass hook. All three are optional.
- **Where it lives.** A new token partial, `tokens/_inputs.scss`, imported by the core sheet between the code presets and the merge: it is a tokens part, which the core sheet holds ([[adr:modootoday/20261104053143]]).
- **Default output does not change.** With no input set, the semantic tokens keep their primitive values and the core sheet prints the same bytes as before, except for the contrast block below.
- **With an accent.** The core sheet prints the input as `--mt-color-accent` (the semantic `accent` token is already the shadcn-style hover surface, so the input gets its own name). It writes the accent-derived tokens as mixes against the scheme's own surfaces, so dark mode follows without a second list:
  - `brand` is the input;
  - `primary`, `link` and `ring` are `color-mix(in oklab, var(--mt-color-accent) 85%, var(--mt-foreground))`;
  - the `accent` surface is `color-mix(in oklab, var(--mt-color-accent) 6%, var(--mt-background))`.

  The light and dark blocks hold the same formulas; only `background` and `foreground` differ.
- **The twelve steps are roles.** The docs name which semantic token takes which step of a Radix-style twelve-step scale:
  - 1 is `background` and 2 is `muted`;
  - 3 to 5 are the hover and pressed surfaces;
  - 6 is `border`, 7 is `border-input` and 8 is `ring`;
  - 9 is `brand` and 10 its hover;
  - 11 is `link` and muted text, and 12 is `foreground`.

  Presets and components ask for a role, never a step number.
- **Text on the accent.** `primary-foreground` keeps each scheme's default (white in light, the page background in dark) unless the site sets `accent_foreground`, and it stays the text color on `primary`. Under `@supports (color: contrast-color(red))` it becomes `contrast-color(var(--mt-primary))`. `modootoday-check` computes the WCAG contrast of `primary` and `primary-foreground` in light and dark in Ruby and fails below 4.5:1, so the fallback is never unreadable.
- **Neutral hue.** `warm` and `cool` tint the gray primitives by mixing 3% of a fixed hue (55 and 250 degrees in OKLCH) in `oklab`. `neutral` keeps today's grays.
- **More contrast.** One block raises the following, written as mixes of `foreground` into `background` so it holds in both schemes:
  - `muted-foreground` to 75% of `foreground`;
  - `border` and `border-input` to 55%;
  - link underlines to 2px.

  It applies under `@media (prefers-contrast: more)` for every site; with `contrast: more` the site applies it always. Its selector is `:root:not([data-contrast="standard"])`, placed after the dark blocks: it has their specificity, so it wins in dark mode too, and a later toggle can opt out with the attribute. Under `forced-colors: active` the existing per-component rules stay; the block adds nothing there.
- **Precedence.** `modootoday.tokens`, `tokens_dark` and the Sass hook maps apply after the inputs, so every site that sets tokens today keeps its colors.
- **Not adopted now:**
  - `light-dark()`: the scheme keeps the media query and `data-theme` pair, because replacing both maps changes every page and the function became Widely available only a month ago.
  - Relative color syntax: `color-mix` gives the same ramp in `oklab`.

  Both are revisited when the presets land.

## Consequences

- A brand color is one line, and its dark mode comes with it.
- Every site gains a high-contrast scheme that follows the visitor's setting.
- The core sheet grows by the contrast block for every site (measured 2026-12-15: 4328 to 4400 B gzip with Ruby Sass, 4361 to 4430 B with Dart Sass), and by the accent formulas only for sites that set an accent. The 4608 B cap in the registry holds.
- Checks:
  - `modootoday-check` validates the keys and computes the `primary` pair in both schemes (the oklab mix of the CSS, in Ruby).
  - `test/theme/tokens/color_inputs_test.rb` builds the inputs with both Sass engines: no input, config, hook, the maps winning, and unsafe values.
  - `tokens.json` is unchanged: the inputs are configuration, not tokens.
- The visual run against the last release must show no difference for the docs site and the starters, which set no input.
- The presets ([[adr:modootoday/20261104171141]] names six) become input values plus type and radius, so their ADR builds on this one.
- Done in the change that lands this: the Sass input map and formulas, the contrast block, the config key and its check, and the docs (Configuration and Brand tokens, in three languages). Left for later: moving the chart sheet's two eight-color categorical palettes (light and dark, 16 literals) into the token layer as a named data palette, so presets and the contrast block can reach them.
