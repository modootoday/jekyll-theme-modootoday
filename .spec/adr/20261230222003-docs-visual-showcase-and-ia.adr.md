---
id: adr:modootoday/20261230222003
title: "Docs visual showcase diagrams and hub page rhythm"
status: active
created: 2026-12-30T22:20:00Z
updated: 2026-12-30T22:26:00Z
rel:
  governs: [docs/assets/images/diagrams, docs/index.md, docs/guides/install.md, docs/guides/customize.md, docs/guides/index.md, docs/reference/index.md, docs/recipes/index.md]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions]
---

# Docs visual showcase diagrams and hub page rhythm

## Context

Only 8 of 145 English docs pages include any visual element (5.5%). High-traffic entry pages (`index`, `install`, `customize`, and section hubs) read like raw text lists instead of showcasing the theme's own visual and component capabilities.

## Decision

1. Author three deterministic, strict-CSP, light/dark-safe static SVG diagrams under `docs/assets/images/diagrams/` (`one-source-pipeline.svg`, `presets-and-tokens.svg`, `install-tracks.svg`), using `shape-rendering="geometricPrecision"`, explicit `viewBox`/`width`/`height`, accessible `<title>`, and zero `ui-monospace` font stacks.
2. Embed these diagrams cleanly in `docs/index.{md,ko.md,ja.md}`, `docs/guides/install.{md,ko.md,ja.md}`, and `docs/guides/customize.{md,ko.md,ja.md}`.
3. Tighten prose and improve visual rhythm on `docs/index` and section hubs (`guides`, `reference`, `recipes`) across EN/KO/JA while keeping `<!-- spec:docs-index:begin/end -->` intact.

## Consequences

- First-time visitors immediately see how plain Markdown maps to GitHub, web sites, AI twins, presets, and dual-track installation.
- Zero external assets, zero inline scripts, and full strict-CSP compatibility.
