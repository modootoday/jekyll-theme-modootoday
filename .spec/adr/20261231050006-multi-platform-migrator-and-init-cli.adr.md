---
id: adr:modootoday/20261231050006
title: Multi-platform docs migrator (MkDocs Material, Just the Docs, Chirpy) and init CLI
status: draft
created: 2026-12-31T05:00:06Z
updated: 2026-12-31T05:00:06Z
rel:
  governs: [exe, lib/modootoday/stubs]
  depends_on: [adr:modootoday/20261219133600]
---

# Multi-platform docs migrator and interactive `init` CLI

## Context

With MkDocs Material in maintenance mode through mid-2027, teams evaluating alternatives want low-friction conversion from `mkdocs.yml`, Just the Docs, Chirpy, and Docusaurus into plain GFM (`md-components v1`), plus a single command to scaffold new sites from the 14 starters.

## Proposed Decision (Draft — Deferred to v2.21.0+)

1. Add stdlib-only migration subcommands (`modootoday-stubs --import=mkdocs|jtd|chirpy|docusaurus` or `modootoday-migrate`) converting nav trees, admonitions/callouts, tabs, and front matter into deterministic `md-components v1` output with a dry-run report of unsupported constructs.
2. Add `modootoday-init` (zero runtime deps) to scaffold a local repo from any of the 14 starters with chosen preset, primary color, language, and GitHub Pages track (`github-pages` or `jekyll4`).
3. Keep all migrations non-destructive (never delete source files; require `--write`).

## Status

Draft only. No implementation code in `v2.20.0`.
