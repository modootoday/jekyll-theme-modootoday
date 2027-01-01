---
id: plan:modootoday/20270101070000
title: "v2.23.0 — Option A: structural hygiene, clean diagnostics, Actions parity, and search zero-query bridge"
status: archived
created: 2027-01-01T07:00:00Z
updated: 2027-01-01T07:00:00Z
rel:
  governs: [_includes/modootoday/assets, _layouts/default.html, assets/js/modootoday/chrome/search.js, lib/modootoday/stubs, lib/modootoday/check, crates/jekyll-modootoday-render/tests, .github/workflows, script/starters/templates, docs]
  depends_on: [adr:modootoday/20270101070001, adr:modootoday/20270101070002, adr:modootoday/20270101070003, adr:modootoday/20270101070004]
---

# v2.23.0 Master Plan — Structural Hygiene & Search Zero-Query Bridge

Prepared on branch `feat/v2-23-0-structural-hygiene` from clean `main` (`eaf5282c`, after `v2.22.0`). Addresses Option A at the root cause without band-aids, while staging Option B (`v2.24.0`) and Option C (`v2.25.0`) as `status: draft` plans.

Note: `fediverse:creator` already ships in `_includes/modootoday/head/indieweb.html:6` under `modootoday.indieweb.fediverse_creator` and is not duplicated.

## Workstreams

| WS | Scope | ADR | Primary Files | Gate |
| --- | --- | --- | --- | --- |
| **WS1** | Extract non-Liquid `_mta_fixed` rows from `registry.html` into `registry/fixed.html` | `20270101070001` | `_includes/modootoday/assets/registry.html`, `_includes/modootoday/assets/registry/fixed.html`, `test/support/asset_registry.rb`, `test/system/audit/budgets/registry.mjs`, `script/assets/esm-manifest.mjs`, `test/theme/content/page_features_test.rb` | `registry_test.rb`, `component_names_test.rb`, `esm-manifest --check`, `css-manifest --check`, `modules.test.js` |
| **WS2** | De-saturate all four `12/12` code directories via cohesive subdirectories | `20270101070002` | `lib/modootoday/stubs/core/`, `lib/modootoday/check/build/output/`, `lib/modootoday/check/layouts/pages/`, `crates/jekyll-modootoday-render/tests/parity/` | `layout_test.rb`, Ruby tests, `cargo test --workspace --offline` |
| **WS3** | Fix `--doc-drift`/`--freshness` root detection, trailing `/`, CSS custom properties, multi-CLI flags, declarative `modootoday.llms.budget`, and Dependabot `#192` Action pins | `20270101070003` | `lib/modootoday/check/source/{drift_helpers,doc_drift}.rb`, `lib/modootoday/check/report/freshness.rb`, `lib/modootoday/check/build/stubs/llms_budget.rb`, `lib/modootoday/check/config/keys/pages/llms.rb`, `docs/_config.yml`, `.github/workflows/*.yml`, `script/starters/templates/pages.yml.erb`, `test/starters/workflow_test.rb` | `modootoday-check --doc-drift --llms-budget --freshness`, `workflow_test.rb` |
| **WS4** | Opt-in cookieless `modootoday.search.zero_endpoint` client bridge in `search.js` (covers header, search page, command palette) | `20270101070004` | `lib/modootoday/check/config/keys/pages/search.rb`, `_layouts/default.html`, `assets/js/modootoday/chrome/search.js`, `schemas/` | `search.test.js`, search config tests, `esm-manifest --check`, gzip cap `<= 2560 B` |
| **WS5** | Multilingual EN/KO/JA docs and full sequential verification | `20270101070001..04` | `docs/guides/{configuration,upgrade}*.md`, `docs/recipes/{search,system/edge-ai-analytics}*.md`, `docs/reference/roadmap*.md` | `rake fix`, `rake test`, `npm test`, `cargo test`, docs build + checks |

## Constraints

- Hard caps: `<= 150L` code files, `<= 300L` test files, `<= 12` direct files per directory, `README*.md <= 150L`, `#![forbid(unsafe_code)]`, `ABI_VERSION = 1`, zero new runtime/Cargo deps, zero host home paths.
- External `guides` repositories untouched; PR-only rebase merges; one heavy build/test at a time.
