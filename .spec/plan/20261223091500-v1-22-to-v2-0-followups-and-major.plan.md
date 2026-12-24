---
id: plan:modootoday/20261223091500
title: Full roadmap from v1.22.0 follow-ups through v2.0.0 major
status: archived
created: 2026-12-23T09:15:00Z
updated: 2026-12-23T09:15:00Z
rel:
  governs: [.spec, script, .github/workflows, _includes/modootoday, _sass/modootoday, assets, lib/modootoday, docs, i18n]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions, sot:modootoday/modularity-and-extensibility, sot:modootoday/technical-standards, sot:modootoday/md-components, adr:modootoday/20261223000001, adr:modootoday/20261221165344]
---

# Full roadmap from v1.22.0 follow-ups through v2.0.0 major

## Scope

Executes the post-`v1.21.0` roadmap across four sequential releases from clean `main` (`e2583d04`, 14 starters, `specfold` 0/0 in 284 docs):

- **WP0 (Spec-First)**: commit this master plan, Stage 1-4 draft ADRs (`20261223091501`-`20261223091506`), and supplement `adr:modootoday/20261221165344`.
- **Stage 1 (`v1.22.0`) — Automation, print action, CI speed, and demo adoption**:
  - **WP1.1**: marketplace `generator.version` auto-sync (`adr:modootoday/20261223091501`).
  - **WP1.2**: `page-actions` Print / Save as PDF button + `menu.js` button keyboard support (`adr:modootoday/20261223091502`).
  - **WP1.3**: CI `github-pages` + `jekyll39` sharding and Lighthouse budget sharding (`adr:modootoday/20261223091501`).
  - **WP1.4**: `v1.15`-`v1.20` opt-in feature adoption matrix across `docs/` and starters (`adr:modootoday/20261223091502`).
- **Stage 2 (`v1.23.0`) — Print automation and migration kit** (`adr:modootoday/20261223091503`):
  - Two-pass headless Chromium PDF build with outline bookmark page numbers for TOCs, optional table captions/numbering decision, 2nd/3rd-priority print extensions, and self-contained Guides migration checklist + fixture inside this theme repo (never touch external Guides repositories).
- **Stage 3 (`v1.24.0`) — Agent protocols, media, search, and core hygiene** (`adr:modootoday/20261223091504`, `adr:modootoday/20261223091505`):
  - SAM `0.2.0-draft` / Agent Skills Discovery `0.2.0`, Trusted Types enforcement QA, AIPREF `Content-Usage` edge recipe, WebMCP latest draft alignment, and C2PA manifest recipe.
  - Search v2 enhancements, OpenAPI static generator, build-time AVIF/WebP + OG social cards, backlinks, changelog feed, and core stylesheet cap hygiene.
- **Stage 4 (`v2.0.0`) — Major modernization and breaking cleanup** (`adr:modootoday/20261221165344`, `adr:modootoday/20261223091506`):
  - Pre-design verification pass confirming dual-stack compatibility, migration guides, and starter readiness before coding.
  - Colocated component authoring projection + content-hashed ESM, legacy Sass partial path removal, `strict-schema` default, DTCG `2025.10` default, code line marks / script-free tabs re-evaluation, `search.js` module split, and progressive `commandfor`/Popover/Anchor Positioning adoption.

## Automated Quality and Release Gates

All four releases (`v1.22.0` -> `v1.23.0` -> `v1.24.0` -> `v2.0.0`, including tags, RubyGems pushes, GitHub Releases, starter PRs, and starter syncs) are pre-approved subject to automated gates passing at every stage:

- **Gate 1 (`v1.22.0`)**: WP0 `specfold check` 0/0 + `specfold guard public-surface` 0/0; Stage 1 SoD verifier PASS; CI green on `github-pages`, `jekyll4`, `jekyll39`, `js`, `docs site QA`, `Lighthouse budget (median of 3)`; manual `workflow_dispatch` release checks (`ci.yml`, `lighthouse.yml`, `visual.yml`); starter sync + 15/15 live HTTP 200.
- **Gate 2 (`v1.23.0`)**: Stage 2 ADR promoted on landing; PDF semantic + bookmark mismatch checks pass; SoD verifier PASS; CI + 3 manual release checks green; starter sync + 15/15 live HTTP 200.
- **Gate 3 (`v1.24.0`)**: Stage 3 ADRs promoted; `standards.yml` <-> `sot:modootoday/technical-standards` parity passes (`spec_ids_test.rb`); Trusted Types + CSP + axe 0 violations; SoD verifier PASS; CI + 3 manual release checks green; starter sync + 15/15 live HTTP 200.
- **Gate 4 (`v2.0.0`)**: Stage 4 pre-design checklist verified against `adr:modootoday/20261221165344` and `adr:modootoday/20261223091506`; zero breaking regressions outside documented `v2.0.0` migration guide; SoD verifier PASS; CI + 3 manual release checks green; starter sync + 15/15 live HTTP 200.

## Stage 1 Disjoint File Ownership

| Owner | Exclusive Paths | Shared / Sequential Notes |
| --- | --- | --- |
| `core-author` | `script/starters/render.rb`, `script/starters/marketplace_sync.rb` (if split), `script/ci/test-parallel`, `.github/workflows/ci.yml`, `.github/workflows/lighthouse.yml`, `test/system/lighthouse/lighthouse.sh`, `test/starters/**` | Leaves `theme-update.yml.erb` untouched |
| `print-author` | `_includes/modootoday/doc/page-actions.html`, `assets/js/modootoday/print/print.js`, `assets/js/modootoday/chrome/menu.js`, `i18n/*.yml`, `_includes/modootoday/i18n/**`, `test/checker/page/print_test.rb`, `test/theme/print/**`, `test/js/print/**`, `test/js/exports.test.js` | Sole Stage 1 writer of `_includes/modootoday/assets/registry.html` (`print.js` row) |
| `platform-author` | `docs/_config.yml`, `docs/speculation-rules.json`, starter PR patch prep (`example/docs`, `example/marketplace`, `example/oss`, conditional `example/blog`) | Coordinates with `docs-author-2` before touching any prose docs |
| `docs-author-2` | `.spec/**`, `docs/**` prose/translations (EN/KO/JA), `README*.md`, `AGENTS.md`, `CHANGELOG.md` `[Unreleased]`, `docs/generated/**`, `docs/_data/source_revs.yml` | Sole writer of `.spec/` and `docs/` prose |

## Verification

- `specfold check` (0/0) and `specfold guard public-surface` (0/0)
- `script/hooks/pre-push`, `npm test`, `bundle exec rake test` across `github-pages`, `jekyll4`, and `jekyll39`
- `bundle exec rake starters:render starters:check` (0 drift)
- Zero internal paths, personal emails, tokens, or emojis in tracked files or commits
