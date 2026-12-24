---
id: plan:modootoday/20261224135000
title: v2.3.0 to v2.4.0 edge MCP, specs, academic, DX, colocation, and platform upgrades
status: archived
created: 2026-12-24T13:50:00Z
updated: 2026-12-24T13:50:00Z
rel:
  governs: [.spec, script, script/mcp, lib/modootoday/stubs, lib/modootoday/check, src/components, script/components, _sass/modootoday, docs]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions, sot:modootoday/modularity-and-extensibility, sot:modootoday/technical-standards, sot:modootoday/md-components, plan:modootoday/20261224084500]
---

# v2.3.0 to v2.4.0 edge MCP, specs, academic, DX, colocation, and platform upgrades

## Scope

Competitive upgrade roadmap from clean `main` (`08c93335`, `v2.2.0`, 14/14 starters live) delivered in two sequential minor releases without touching external Guides repositories:

### Stage 1 (`v2.3.0`) — Items #1 to #4
1. **#1 Edge Streamable HTTP MCP Worker** (`adr:modootoday/20261224135001`): zero-dep Cloudflare Worker template `script/mcp/worker-mcp.mjs` (Streamable HTTP MCP `2025-03-26`, `Accept: text/markdown` twin rewrite, `Link` discovery headers, strict guards) + `script/mcp/wrangler.toml.example`.
2. **#2 OpenAPI 3.1, GraphQL SDL, and AsyncAPI stubs** (`adr:modootoday/20261224135002`): OpenAPI 3.1 webhooks, cycle-guarded `$ref` expansion, response examples, plus GraphQL SDL and AsyncAPI static Markdown generators.
3. **#3 Academic BibTeX and Jupyter notebook publishing** (`adr:modootoday/20261224135003`): stdlib BibTeX/CSL-JSON static citations (`_data/publications.yml`) and `.ipynb` to `md-components v1` converter compatible with `print: paper` and static MathML.
4. **#4 Local authoring DX and Sveltia local backend** (`adr:modootoday/20261224135004`): stdlib `script/dev/serve.rb` wrapper (Jekyll 4 `--incremental --livereload`, manifest/stub watch, `--dry-run`/`--check-only`) plus Sveltia local backend workflow guide.

### Stage 2 (`v2.4.0`) — Items #5 to #8
1. **#5 & #6 Colocation Waves 3-4 and Baseline native UI** (`adr:modootoday/20261224135005`): migrate remaining `content` (3), `chrome` (7), `structure` (9), and `data/chart` (1) into `src/components/` (`26/56` total colocated, byte-identical projection), plus progressive `commandfor` modal/sheet enhancement and CSS `::scroll-marker` carousel/gallery without `@supports selector(...)`.
2. **#7 & #8 Unified AEO audit report, optional external link check, and translation-lag CLI** (`adr:modootoday/20261224135006`): `modootoday-check --report=json|md`, opt-in SSRF-guarded external HTTP link checking under `--links`, and `modootoday-stubs --translation-lag [--json]` plus BYOK/Sveltia translation workflow.

### Explicit P3 Non-Goals
- No drag-and-drop canvas page builder.
- No bundled paid AI chatbot or proprietary LLM backend.
- No required custom Ruby Jekyll plugins (Track A classic GitHub Pages compatibility remains mandatory).

## Release Boundary and Gates

- **PR-merge boundary**: complete WP0, implement and PR-merge Stage 1 (`v2.3.0`) and Stage 2 (`v2.4.0`) to `main` with full CI and independent verifier PASS, then **STOP before tagging or publishing `v2.3.0` / `v2.4.0`** pending explicit operator approval.
- **Stage 1 gate**: `specfold check` (0/0), `specfold guard public-surface` (0/0), `docs structure: OK`, `layout_test.rb`, `spec_ids_test.rb`, `readme_test.rb`, dual-stack `github-pages` / `jekyll4` / `jekyll39`, `npm test`, and independent verifier PASS.
- **Stage 2 gate**: same verification suite plus `components-build --check` across all 26 colocated components, Ruby Sass 3.7 + Dart Sass parity, strict CSP + axe 0 violations, SSRF negative tests, and independent verifier PASS.

## Constraints

- `sot:modootoday/md-components` (`md-components v1`) body grammar stays unchanged.
- Authoring caps: code `<= 150` lines, tests `<= 300` lines, `<= 12` files per directory (`test/project/` is currently `12/12`), `README*.md <= 150` lines (all three currently `149/150`).
- Zero internal paths, personal emails, tokens, or emojis in tracked files or commits.

## Verification

- `specfold check` and `specfold guard public-surface`
- `bundle exec rake test` across `github-pages`, `jekyll4`, and `jekyll39`
- `npm test`, `ruby test/system/docs/structure.rb`, and `script/hooks/pre-push`
