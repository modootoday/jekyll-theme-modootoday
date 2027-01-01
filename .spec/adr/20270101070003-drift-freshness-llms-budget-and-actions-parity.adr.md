---
id: adr:modootoday/20270101070003
title: Fix doc-drift and freshness detection, add declarative llms.budget, and align Actions pins
status: active
created: 2027-01-01T07:00:03Z
updated: 2027-01-01T07:00:03Z
rel:
  governs: [lib/modootoday/check/source/drift_helpers.rb, lib/modootoday/check/source/doc_drift.rb, lib/modootoday/check/report/freshness.rb, lib/modootoday/check/build/stubs/llms_budget.rb, lib/modootoday/check/config/keys/pages/llms.rb, docs/_config.yml, .github/workflows, script/starters/templates/pages.yml.erb]
  depends_on: [adr:modootoday/20261225163503, adr:modootoday/20261225233501, adr:modootoday/20261226032502]
---

# Fix `doc-drift` / `freshness`, add declarative `llms.budget`, and align Actions pins

## Context

1. `Freshness#detect_repo_root` checks bare `assets/` so nested `docs/` sites falsely treat `docs/` as the repository root instead of the Git root.
2. `DriftHelpers.safe_repo_path` rejects valid directory paths ending in `/` (`assets/css/`).
3. `DocDrift` matches CSS custom properties (`--mt-*`, `var(--...)`, `--foo:`) as unknown CLI flags, and `DriftHelpers.auto_cli_flags` only inspects `Modootoday::Check::CLI::OPTIONS` (ignoring `Stubs::CLI`, `Marketplace::CLI`, `Init::CLI`, and native CLI flags).
4. `docs/generated/{ko,ja}/llms-full.txt` exceed the hardcoded `100_000` token default under the non-ASCII `/1.5` heuristic even though `docs/llms/*.txt` section shards stay small.
5. Dependabot PR `#192` fails `StarterWorkflowTest` because `.github/workflows/*.yml` bumped `actions/cache@v6` while `script/starters/templates/pages.yml.erb` and `test/starters/workflow_test.rb` still pin `@v5`, and `release.yml` still pins `upload-artifact@v4`/`download-artifact@v4`.

## Decision

1. In `DriftHelpers.repo_root`, search upward for `.git` first, falling back to `lib`/`script`/`crates` (never bare `assets/`). Remove `Freshness#detect_repo_root` and reuse `Source::DriftHelpers.repo_root` and `PATH_TOKEN`.
2. In `DriftHelpers.safe_repo_path`, strip a single trailing `/` before splitting segments while preserving symlink, traversal, backslash, and root-containment checks.
3. In `DriftHelpers.auto_cli_flags`, union flags from `Check::CLI`, `Stubs::CLI`, `Marketplace::CLI`, `Init::CLI`, and verified native CLI flags. In `DocDrift`, exclude CSS custom property syntax rather than disabling flag checking.
4. Register `modootoday.llms.budget` (positive integer) in config schema; in `LlmsBudget.parse_budget(argv, site_cfg)`, keep explicit `--llms-budget=N` precedence over `modootoday.llms.budget` over `DEFAULT_BUDGET`. Set `docs/_config.yml` `modootoday.llms.budget: 200000`.
5. Align `actions/cache@v6` across `.github/workflows/{ci,figures,starters,visual}.yml`, `script/starters/templates/pages.yml.erb`, and `test/starters/workflow_test.rb`, and bump `actions/upload-artifact@v7` and `actions/download-artifact@v8` in `.github/workflows/release.yml`.

## Verification Plan

- `bundle exec ruby -Itest test/starters/workflow_test.rb`
- `bundle exec ruby exe/modootoday-check docs docs/_site --twins --code-lint --doc-drift --llms-budget --freshness`
- Regression tests covering `DriftHelpers`, `DocDrift`, `Freshness`, and `LlmsBudget`.

## Status

Active. Verified in v2.23.0 Option A.
