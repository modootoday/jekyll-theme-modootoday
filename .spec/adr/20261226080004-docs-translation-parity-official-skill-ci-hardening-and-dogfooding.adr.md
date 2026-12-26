---
id: adr:modootoday/20261226080004
title: Docs translation parity, official agent SKILL.md publication, CI hardening, and starter dogfooding wave
status: active
created: 2026-12-26T08:00:00Z
updated: 2026-12-26T08:35:00Z
rel:
  governs: [docs, .github/workflows, test/system/audit/config.mjs, .spec/sot]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261226080002, adr:modootoday/20261226080003]
---

# Docs translation parity, official agent SKILL.md publication, CI hardening, and starter dogfooding wave

## Context

The Domain 4 exhaustive audit (25 items) found:
- 6 placeholder `source_rev: sha256:000000000000` lines, 36 lagging KO/JA pages, and 20 stale `docs/home/index.*.md` pages.
- 4 unique broken repo paths flagged by `--doc-drift` and zero `docs/_data/doc_drift.yml` manifest.
- No published `docs/.well-known/agent-skills/` `SKILL.md` for AI coding agents authoring sites with the theme.
- `ci.yml` never runs `QA_TT=1`, `--code-lint`, `--doc-drift`, `--llms-budget`, or `--freshness`; `lighthouse.yml` starter jobs omit `LH_BIN` (14x uncached npm installs); workflows lack `timeout-minutes`; `release.yml` runs zero non-Linux `cargo test`.
- 14 features have zero live dogfooding across `docs/` and all 14 starters, and `standards.yml`/`docs-demo-to-starter-map.sot.md` carry minor drift.

## Decision

1. **Docs & translation parity**: replace all 6 placeholder `source_rev` values, refresh all 36 KO/JA pages and 20 stale home locales (`--translation-lag --check` clean), fix all 4 `--doc-drift` broken paths across EN/KO/JA, add `docs/_data/doc_drift.yml`, drop the stale `docs/_config.yml:7-8` comment, add `guides/tools/` to `CSP_PAGES`, and update EN/KO/JA guides/reference/recipes/roadmap for `v2.11.0`.
2. **Official agent skill publication**: enable `include: [.well-known]` in `docs/_config.yml` and publish `docs/.well-known/agent-skills/index.json` + `docs/.well-known/agent-skills/jekyll-theme-modootoday/SKILL.md` generated via `modootoday-stubs --agent-skill`.
3. **CI/CD hardening**: enable `QA_TT: "1"` in `docs-audit`, run `--code-lint --doc-drift --llms-budget --freshness` in `docs-build`, pass `LH_BIN` in `lighthouse.yml` starter matrix, run `cargo test --workspace --offline` across all 4 targets in `release.yml` (`adr:modootoday/20261226080001`), and add `timeout-minutes` across all workflows.
4. **Spec sync & starter dogfooding wave**: align `lib/modootoday/schema/standards.yml` <-> `sot:modootoday/technical-standards` and clean stale rows in `sot:modootoday/docs-demo-to-starter-map`. After publishing `v2.11.0`, open CI-verified dogfooding PRs on `docs-starter`, `oss-starter`, `blog-starter`, and `print-starter` to close zero-dogfooding gaps (`search.hybrid` + `search-vec.json`, `code_run`, `doc_reading_time`, `security.txt`, `tdmrep.json`, `content_signal`, `print.pdf`).

## Consequences

Docs stay translation-synced and drift-checked in CI, enforcing Trusted Types runs on every PR, Lighthouse starter jobs stop wasting time on uncached npm installs, AI coding agents can fetch the theme's canonical `SKILL.md`, and live starters exercise the theme's modern feature set.
