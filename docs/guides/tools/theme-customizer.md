---
nav_order: 10
title: Theme customizer
description: Preview presets, accent colors, neutrals, contrast, border radius, and font stacks via CSSOM and copy validated configuration snippets.
sections:
  - c: widget
    name: customizer
    widget: theme-customizer
    props: {lang: en}
  - how
last_modified_at: 2026-12-31T14:33:49+00:00
---
# Theme customizer

Tune a preset and brand tokens directly in your browser under a strict Content Security Policy. Every preview update uses CSSOM custom properties with zero inline style attributes, zero network calls, and zero local storage.

## Interactive customizer

Enable JavaScript to use the live theme customizer controls. Without JavaScript, set `preset`, `color`, and `tokens` directly in `_config.yml` or define `$mt-overrides` in `_sass/modootoday/_site.scss` following the [Brand tokens](../../recipes/brand-tokens.md) recipe.

## Apply your snippet

1. Preview header, search, and WCAG 2.2 contrast badge updates live, then copy a `#hash` share URL (allowlisted keys only, zero server calls).
2. Copy the `_config.yml` snippet, `_sass/modootoday/_site.scss` override map, or DTCG `2025.10` token JSON export.
3. Run `modootoday-check` to verify color contrast and token values before deploying.
