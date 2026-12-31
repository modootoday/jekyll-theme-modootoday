---
id: adr:modootoday/20261231050001
title: Browser theme customizer live preview and DTCG token export
status: active
created: 2026-12-31T05:00:01Z
updated: 2026-12-31T13:15:00Z
rel:
  governs: [docs/guides/tools/theme-customizer.md, docs/assets/js/tools/theme-customizer.js, docs/assets/js/tools/customizer-model.js, docs/assets/css/tools/theme-customizer.css]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261224084503]
---

# Browser theme customizer live preview and DTCG token export

## Context

Baseline (`main` `89cf6a33`, `v2.20.0`) already ships a strict-CSP customizer widget:
- `docs/assets/js/tools/theme-customizer.js` (`144L` — only `6L` below the `150L` limit)
- `docs/assets/js/tools/customizer-model.js` (`125L`) — validates `ALLOWLIST` (`preset`, `neutral`, `contrast`, `colorScheme`, `fontHeading`, `radius`, `measure`), applies tokens via CSSOM `targetEl.style.setProperty`, exports `_config.yml` YAML and `_sass/modootoday/_site.scss`
- `docs/assets/css/tools/theme-customizer.css` (`2,872 B` raw)
- `script/tokens-json` (`101L`) — canonical DTCG `2025.10` generator (`$schema: "https://www.designtokens.org/tr/2025.10/format/"`, color values `{ "colorSpace": "srgb", "components": [r, g, b], "hex": "#rrggbb" }`, groups `primitive`/`base`/`light`/`dark`).

Gaps verified against Starlight Visual Customizer / Mintlify Studio and W3C DTCG `2025.10` (2025-10-28):
1. No DTCG `2025.10` `tokens.json` export matching `script/tokens-json`.
2. No WCAG contrast ratio numeric badge (`AA >= 4.5`, `AAA >= 7.0`) for `--mt-primary` vs `--mt-primary-foreground` and text vs background.
3. No allowlisted URL `#hash` sharing for reproducible preview links.
4. Preview pane lacks a mini header/search strip showing preset + header/search mode behavior.

## Proposed Decision (Draft — v2.21.0 WP1)

Split responsibilities cleanly so `theme-customizer.js` stays `<= 150L`:

1. **`docs/assets/js/tools/customizer-export.js` (new, `<= 110L`):**
   - Emit DTCG `2025.10` JSON matching `script/tokens-json` exactly: `$schema: "https://www.designtokens.org/tr/2025.10/format/"`, structured `srgb` color objects (`colorSpace`, `components` 0..1 rounded to 4 decimals, lowercase 6-digit `hex`), `dimension` tokens (`radius`, `radius-lg`, `measure`), and `light`/`dark` groups.
   - Keep existing `_config.yml` YAML and Sass snippet generators in `customizer-model.js` without changing existing output format.
2. **`docs/assets/js/tools/customizer-share.js` (new, `<= 100L`):**
   - Strict allowlist `#hash` serializer/parser reusing `validateState` from `customizer-model.js` (rejects unknown keys, control chars, non-HEX6 colors, out-of-range numbers; zero `localStorage`/`sessionStorage`, zero `history.pushState` external URL leaks).
   - Pure WCAG 2.2 relative-luminance contrast ratio calculator (`contrastRatio(fg, bg)`) returning numeric ratio and grade (`AAA >= 7.0`, `AA >= 4.5`, `AA Large >= 3.0`, `Fail < 3.0`).
3. **`docs/assets/js/tools/theme-customizer.js` (refactor, `<= 145L`):**
   - Add header/search preview strip inside `.tc-preview` (no inline `<style>` or `style=` HTML attributes; CSSOM `setProperty` only).
   - Add contrast ratio badge (`role="status"`), DTCG `2025.10` export panel with 1-click copy, and `Copy share link` button using `customizer-share.js`.
   - Keep full `en`/`ko`/`ja` UI labels and zero network calls.
4. **Tests:** Add `test/js/tools/customizer.test.js` (`<= 250L`) covering DTCG `2025.10` schema parity against `script/tokens-json`, `#hash` allowlist fuzz rejection, contrast ratio math (AA/AAA boundaries), and DOM-only zero-`innerHTML` rendering.

## Security & Budget Constraints

- Strict CSP (`script-src 'self'; style-src 'self'`), Trusted Types clean (no HTML sinks), zero `localStorage`, zero network.
- All files under `docs/assets/js/tools/` remain `<= 150L`; `docs/assets/css/tools/` stays `1` CSS file (`<= 4 KB` raw).

## Verification Plan

- `node --test test/js/tools/customizer.test.js`
- `ruby script/tokens-json --format=2025.10` schema parity comparison in test
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile sh script/ci/fast-gate`
- `npx -y @modootoday/specfold@0.15.0 check`

## Status

Draft only. Ready for implementation in `v2.21.0` upon operator approval.
