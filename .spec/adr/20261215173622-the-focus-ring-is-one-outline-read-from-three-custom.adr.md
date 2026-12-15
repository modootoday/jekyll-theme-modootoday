---
id: adr:modootoday/20261215173622
title: The focus ring is one outline read from three custom properties
status: active
created: 2026-12-15T17:36:22Z
updated: 2026-12-15T17:42:44Z
rel:
  governs: [_sass/modootoday/base, _sass/modootoday/tools]
---

# The focus ring is one outline read from three custom properties

## Context

The theme draws one focus ring for every element: `:focus-visible` in `base/_reset.scss`, a 2px outline in the `ring` token, 2px out. Twenty-three more rules, one in each of 23 partials, restated it. Eight repeated it word for word on the focused element; seven of them only repeated the global rule, and the eighth, the accordion trigger, needs it because its `all: unset` also clears the global outline. Four moved it inside the box (menus, the TOC, scroll regions, embedded frames), because a scroll container clips an outline drawn outside it, and three moved it to 1px for form fields. Two changed its color on dark surfaces (the showcase region, the toast). Six drew it on another element or for the kit: a label after a hidden radio, a card around its title link, a directory item around its link, and the theme's kit buttons.

A rule that restates a value has to be found and changed with it. A site that wants a thicker ring, or the more-contrast scheme of [[adr:modootoday/20261215152921]], would change 24 rules.

The other half of an accessibility floor, the 24px target size of WCAG 2.2 (2.5.8), is already enforced: the docs audit runs axe with the `wcag22aa` tag, which includes its `target-size` rule (axe-core 4.14), on every page at every width. On coarse pointers the shell already grows its targets to 44px (`_access.scss`).

## Decision

- **One outline, three properties.** The mixin `mt-focus-ring` writes `outline: var(--mt-focus-width, 2px) solid var(--mt-focus-color, var(--mt-ring)); outline-offset: var(--mt-focus-offset, 2px)`. The global `:focus-visible` rule uses it, and so does every rule that draws the ring on another element.
- **A component changes only what differs.** It sets the custom property on the focused element (`--mt-focus-offset: 1px`, `--mt-focus-color: var(--mt-background)`). It does not restate the outline. Rules that only repeated the global ring are removed. A rule stays, through the mixin, where the element resets its own outline (`all: unset`), since that reset beats the global rule.
- **Inside the box follows the width.** An inset ring is `--mt-focus-offset: calc(var(--mt-focus-width, 2px) * -1)`, so it stays inside a scroll container at any width.
- **More contrast widens it.** The more-contrast block sets `--mt-focus-width: 3px`.
- **The properties are site inputs, not tokens.** They are not in the semantic maps and have no value in the core sheet; the fallback in `var()` is the default. A site sets them in its own stylesheet, and the core sheet does not grow by a declaration per scheme.
- **Target size stays with the audit.** No new rule: axe `target-size` already fails a page with a target under 24px that is not inline text.

## Consequences

- Default output is unchanged: the same outline, width, color and offsets, shown by the docs screenshots. In the more-contrast scheme the ring is 3px.
- 23 partials lose their copy of the ring; the core sheet changes by a few bytes.
- A new component that needs the ring elsewhere uses the mixin; one that needs it inside sets the inset offset.
- `forced-colors` is unaffected: the outline color is replaced by the system color, as before.
