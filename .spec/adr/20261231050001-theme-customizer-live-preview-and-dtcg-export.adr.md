---
id: adr:modootoday/20261231050001
title: Browser theme customizer live preview and DTCG token export
status: draft
created: 2026-12-31T05:00:01Z
updated: 2026-12-31T05:00:01Z
rel:
  governs: [docs/guides/tools/theme-customizer.md, docs/assets/js/tools/theme-customizer.js]
  depends_on: [adr:modootoday/20261219133600]
---

# Browser theme customizer live preview and DTCG token export

## Context

`docs/guides/tools/theme-customizer.md` currently lets authors preview basic preset/color options. Competitors such as Starlight Visual Customizer and Mintlify Studio provide live side-by-side previewing of typography, spacing, header layout, and exportable configuration snippets.

## Proposed Decision (Draft — Deferred to v2.21.0+)

Extend the existing strict-CSP customizer tool (zero inline scripts/styles, CSSOM `CSSStyleSheet` or predefined `data-*` tokens) with:

1. Live preview pane across presets (`editorial`, `product`, `stage`, `studio`, `terminal`), 3-color brand tokens, light/dark toggle, and header/search modes.
2. One-click copy for `_config.yml` `modootoday:` YAML and DTCG `2025.10` `tokens.json` export.
3. Optional URL hash state sharing (validated strict allowlist, zero `localStorage` leaks) and contrast ratio badge (WCAG AA/AAA).

## Status

Draft only. No implementation code in `v2.20.0`.
