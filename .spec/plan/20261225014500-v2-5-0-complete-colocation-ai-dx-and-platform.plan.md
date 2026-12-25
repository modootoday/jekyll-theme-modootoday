---
id: plan:modootoday/20261225014500
title: v2.5.0 complete colocation, AI/API DX, governance, and platform milestone
status: archived
created: 2026-12-25T01:45:00Z
updated: 2026-12-25T01:45:00Z
rel:
  governs: [.spec, src/components, script/components, script/mcp, script/dev, lib/modootoday, assets/js/modootoday, _includes/modootoday, _sass/modootoday, _layouts, docs]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions, sot:modootoday/modularity-and-extensibility, sot:modootoday/technical-standards, sot:modootoday/md-components, plan:modootoday/20261224135000]
---

# v2.5.0 complete colocation, AI/API DX, governance, and platform milestone

## Goal

Ship **one cohesive `v2.5.0` release** from clean `main` (`f5b733f2`, `v2.4.0` live, 14/14 starters synced) only after all items #1-#9 and `56/56` component colocation are 100% complete, audited with zero residuals, and merged (`adr:modootoday/20261225014501`).

## Batches

### Batch A — Policy, Complete Colocation, and Edge MCP
- **WP0 — Spec-First canonicalization**: `governance-and-conventions` section 8, this plan, ADRs `20261225014501`-`20261225014506`, and `standards.yml` / `sot:modootoday/technical-standards` parity.
- **Release policy** (`adr:modootoday/20261225014501`): codify SemVer 2.0.0 bump mapping and Zero-Residual Release Completeness Rule in governance docs (`CONTRIBUTING.md`, `RELEASING.md`, `AGENTS.md`).
- **Complete component colocation `56/56`** (`adr:modootoday/20261225014502`): migrate the remaining 30 components (`showcase` 10, `media` 4, `doc` 3, `marketing` 2, plus 11 single-component namespaces) into `src/components/<ns>/<id>/` with byte-identical projection and `components-build --check` green.
- **Edge MCP UTF-8, resources, prompts, and adapters** (`adr:modootoday/20261225014503`): UTF-8 safe decoding/truncation, MCP `resources` and `prompts` capabilities, and deployment adapters (Netlify Edge, Vercel Edge, Deno Deploy) reusing `script/mcp/worker-mcp.mjs`.

### Batch B — AI Facade, API Playground v2, Schemas, Dev Overlay, Federation, and Snapshots
- **BYO Ask-AI facade & API playground v2** (`adr:modootoday/20261225014504`): strict-CSP click-to-load BYO Ask-AI UI facade (zero default network, zero bundled paid AI) and OpenAPI/GraphQL/AsyncAPI playground v2 enhancements.
- **JSON Schemas, dev overlay, federation, and snapshots** (`adr:modootoday/20261225014505`): JSON Schema `2020-12` validation files for theme config/front matter/manifests, opt-in local dev diagnostic overlay, multi-site docs federation manifest/recipe, and visual/output snapshot verification helpers.

### Batch C — Print/Academic, IndieWeb, Slides, Charts, i18n, and Scale
- **Print/academic, IndieWeb, slides, charts, i18n, and scale** (`adr:modootoday/20261225014506`): remaining print/academic refinements, opt-in Microformats2 / Webmention static recipes, Markdown-driven slides layout, lightweight chart enhancements, i18n catalog/tooling polish, and large-site build/search scale benchmarks.

## Single `v2.5.0` Release Gate

No intermediate or mid-wave tags are cut. Tag and publish `v2.5.0` only after:
1. Batches A, B, and C are merged onto `main` with all planned items #1-#9 complete.
2. `src/components/` reaches `56/56` colocated components with `components-build --check` clean.
3. Independent verifier reports zero P0/P1/P2 residuals across all changed surfaces.
4. `specfold check` (0/0), `specfold guard public-surface` (0/0), `npm test`, `bundle exec rake test` across `github-pages`, `jekyll4`, and `jekyll39`, plus manual `ci.yml`, `lighthouse.yml`, and `visual.yml` release checks all pass.
5. All 14 starters sync cleanly to `@v2.5.0` with `starters: no drift` and 15/15 live HTTP 200.

## Constraints

- `sot:modootoday/md-components` (`md-components v1`) body grammar stays unchanged.
- Dual-stack runtime compatibility (`github-pages` / Ruby Sass 3.7, `jekyll39`, `jekyll4` / Dart Sass) and zero required custom Ruby plugins.
- Authoring caps: code `<= 150` lines, tests `<= 300` lines, `<= 12` files per directory, `README*.md <= 150` lines, `AGENTS.md <= 4096` bytes.
- Zero internal paths, private emails, tokens, or emojis in tracked files or commits.
