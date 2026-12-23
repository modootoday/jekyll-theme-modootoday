---
id: adr:modootoday/20261223091501
title: Marketplace generator sync on starter publish and CI/Lighthouse sharding
status: active
created: 2026-12-23T09:15:01Z
updated: 2026-12-23T09:15:01Z
rel:
  governs: [script/starters/render.rb, script/ci/test-parallel, .github/workflows/ci.yml, .github/workflows/lighthouse.yml, test/system/lighthouse/lighthouse.sh, test/starters]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261109225836, adr:modootoday/20261219135600, adr:modootoday/20261222021001]
---

# Marketplace generator sync on starter publish and CI/Lighthouse sharding

## Context

Two Stage 1 friction points slow every release and PR:

1. When `theme-update.yml` bumps `example/marketplace` to a new release, `Starters::Render#publish` does not run `modootoday-marketplace . --write`. Because `lib/modootoday/marketplace/cli.rb` stamps `generator.version` from `Modootoday.version`, `.agent-marketplace/catalog.json` and `_data/agent_marketplace.json` drift and fail `pages.yml` (`modootoday-marketplace . --check`), requiring manual fix PRs on every release.
2. Measured baselines show `github-pages (ruby 3.3.4)` taking 759 s (`Ruby tests` 736 s across 4 static workers / 192 files), `jekyll39 (ruby 3.3)` taking 357 s, and `Lighthouse budget (median of 3)` taking 740 s (140 s build + 584 s running 66 sequential `npx -y lighthouse@13` invocations). Branch protection on `main` is currently unprotected (`rulesets: []`), while `docs site QA` is asserted in `test/starters/workflow_test.rb`.

## Decision

1. **Marketplace auto-sync inside `Starters::Render#publish` (WP1.1)**:
   - Keep `script/starters/templates/theme-update.yml.erb` unchanged (avoids `GITHUB_TOKEN` workflow-write restrictions and keeps all 14 starter workflows byte-identical).
   - In `script/starters/render.rb` (keeping code files at or under 150 lines; extract a small helper under `script/starters/` if needed), gate strictly on `Gem::Version.new(theme.version) >= Gem::Version.new("1.22.0")` so pre-`1.22.0` renders and `rake starters:check` stay byte-identical.
   - When `starter.dir/_config.yml` defines `modootoday.marketplace` as a Hash, run stdlib-only `exe/modootoday-marketplace <starter.dir> --write` after `mirror` (zero `bundle install` required in `theme-update.yml`), raise `ManifestError` on non-zero exit, and diff before/after so `publish` returns updated marketplace paths in `changed`.
   - Leave the 13 non-marketplace starters untouched. Add unit tests under `test/starters/` covering pre-`1.22.0` skip, `>= 1.22.0` sync updating `catalog.json` and `_data/agent_marketplace.json`, non-marketplace no-op, and `modootoday-marketplace --check` passing post-publish.
2. **CI Ruby matrix sharding (WP1.3)**:
   - Add optional `--shard=I/N` (and `MT_TEST_SHARD=I/N`) to `script/ci/test-parallel` using deterministic modulo distribution over size-sorted test files (every file runs in exactly one shard) plus per-worker elapsed timing output.
   - In `.github/workflows/ci.yml`, shard `github-pages (ruby 3.3.4)` into 3 matrix shards (`1/3`, `2/3`, `3/3`) and `jekyll39 (ruby 3.3)` into 2 shards (`1/2`, `2/2`, running `starters:build` and `gem build` on shard 1 only).
   - Add an aggregate job named `github-pages (ruby 3.3.4)` (`needs:`, `if: always()`) so canonical check naming stays intact alongside `docs site QA`.
3. **Lighthouse budget sharding and binary reuse (WP1.3)**:
   - In `test/system/lighthouse/lighthouse.sh`, resolve the `lighthouse@13` binary once per invocation (`LH_BIN` or a single temporary install) instead of 66 `npx -y lighthouse@13` calls, keeping the `PAGES` override intact.
   - In `.github/workflows/lighthouse.yml`, split into a single `lighthouse-build` job uploading `docs/_site` as a short-retention artifact, 3 parallel `lighthouse-shard` matrix jobs splitting the 11 docs pages (4/4/3), and an aggregate job named `Lighthouse budget (median of 3)` verifying all shards pass and summarizing results.
   - Assert workflow structure and canonical aggregate names in `test/starters/workflow_test.rb`.

## Consequences

Eliminates manual post-release marketplace drift PRs without touching starter workflows, cuts `github-pages` CI wall time from ~12m39s to ~4-5m, and cuts Lighthouse budget wall time from ~12m20s to under 6m while preserving single-Chrome-per-runner fidelity and pre-`1.22.0` compatibility.
