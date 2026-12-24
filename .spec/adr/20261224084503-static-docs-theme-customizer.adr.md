---
id: adr:modootoday/20261224084503
title: Pure static strict-CSP Theme Customizer under docs/guides/tools
status: active
created: 2026-12-24T08:45:03Z
updated: 2026-12-24T08:45:03Z
rel:
  governs: [docs/guides, assets/js/modootoday/chrome, _includes/modootoday/assets/registry.html]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions, sot:modootoday/modularity-and-extensibility, adr:modootoday/20261222021004]
---

# Pure static strict-CSP Theme Customizer under docs/guides/tools

## Context

Users evaluating presets, accent colors, neutrals, contrast levels, border radius, and font stacks currently edit `_config.yml`, rebuild locally, and refresh to preview changes. Providing an interactive static customizer inside the docs site shortens onboarding while proving the theme's strict CSP and CSSOM token design.

Verified `test/system/docs/structure.rb` constraints:
- `docs/guides/` already holds 12/12 authored files (`index.md` + 11 pages) and 11/12 sidebar entries (`LIMIT_ENTRIES = 12`).
- Depth limit is `<section>/<group>/<page>.md` (`p.key.count("/") <= 2`), and every group directory requires an `index.md`.
- Therefore `docs/guides/tools/index.md` (plus `docs/guides/tools/theme-customizer.md`, localized in `ko`/`ja`) passes both `LIMIT_FILES = 12` (subdirs excluded from parent file count) and `LIMIT_ENTRIES = 12` (11 + 1 = 12 exact).

## Decision

1. **Path and docs IA**: place the group index at `docs/guides/tools/index.{md,ko.md,ja.md}` and the customizer page at `docs/guides/tools/theme-customizer.{md,ko.md,ja.md}`, stamped via `ruby script/docs-index`. Keep `docs/guides/tools/` free of banned words enforced by `test/system/docs/structure.rb`.
2. **Strict CSP and Trusted Types architecture**:
   - Update live preview tokens exclusively through CSSOM (`previewEl.style.setProperty("--mt-...", value)` or a dedicated `CSSStyleSheet` via `replaceSync` when supported — never `style=` attributes in markup, never `<style>` tag injection, never `innerHTML`).
   - Validate every user input against strict allowlists (`#rrggbb` hex, bounded numeric `rem` ranges, known preset/neutral/contrast enums) before applying to CSSOM or generating export text.
   - Zero network calls and zero `localStorage` requirements (optional reset button clears back to theme defaults).
3. **1-click copy exports**:
   - Generate clean `_config.yml` `modootoday:` snippet (`preset`, `color`, `tokens`, `color_scheme`) and matching `_sass/modootoday/_site.scss` token bridge override snippet (`$mt-overrides`, `$mt-overrides-dark`) using `navigator.clipboard.writeText` with polite `role="status"` live-region confirmation.
4. **Module packaging and budget**:
   - Ship as a dedicated, opt-in ES module loaded only on the customizer page (keeping zero cost on all other pages), `<= 150` lines, with explicit gzip cap in `_includes/modootoday/assets/registry.html` (or docs-scoped module under `docs/assets/` if excluded from gem runtime).
   - Maintain full WCAG 2.2 AA contrast/target-size compliance and keyboard operability.

## Consequences

New adopters tune presets and brand tokens interactively in any browser under strict CSP with zero server or build step, while copying validated `_config.yml` and Sass token-bridge snippets directly into their site.
