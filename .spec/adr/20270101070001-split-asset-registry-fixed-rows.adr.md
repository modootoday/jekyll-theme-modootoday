---
id: adr:modootoday/20270101070001
title: Split layout-linked _mta_fixed rows out of assets/registry.html
status: active
created: 2027-01-01T07:00:01Z
updated: 2027-01-01T07:00:01Z
rel:
  governs: [_includes/modootoday/assets/registry.html, _includes/modootoday/assets/registry/fixed.html, test/support/asset_registry.rb, test/system/audit/budgets/registry.mjs, script/assets/esm-manifest.mjs]
  depends_on: [adr:modootoday/20261221165344]
---

# Split `_mta_fixed` rows out of `assets/registry.html`

## Context

`_includes/modootoday/assets/registry.html` sits at `145/145L` despite the 50-row `_mta_fixed` capture block never being read by Liquid at runtime (only `_mta_rows` is parsed into `mt_asset_rows`). Every page render parses those unused rows, and adding any new component or sheet risks hitting the `150L` file cap while `_includes/modootoday/assets/` sits at `11/12` direct files.

## Decision

1. Move the `_mta_fixed` capture block into `_includes/modootoday/assets/registry/fixed.html`. Placing it in the `registry/` subdirectory keeps `_includes/modootoday/assets/` at `11/12` direct files and shrinks `registry.html` to ~`93L`.
2. Update `test/support/asset_registry.rb` and `test/system/audit/budgets/registry.mjs` to read `_mta_fixed` from `registry/fixed.html` (keeping `parseRegistry(text)` pure for existing unit tests).
3. Update `script/assets/esm-manifest.mjs` to verify `REG_JS` entries in both `registry.html` and `registry/fixed.html`.
4. Update `test/theme/content/page_features_test.rb` to query `AssetRegistry.rows` instead of scanning `registry.html` directly, and tighten the cap check in `test/check/v217/code_start_and_tabs_test.rb`.

## Verification Plan

- `bundle exec ruby -Itest test/theme/assets/registry_test.rb`
- `bundle exec ruby -Itest test/project/component_names_test.rb`
- `bundle exec ruby -Itest test/check/v217/code_start_and_tabs_test.rb`
- `bundle exec ruby -Itest test/theme/content/page_features_test.rb`
- `node script/assets/esm-manifest.mjs --check && node script/assets/css-manifest.mjs --check`
- `node --test test/js/budgets/modules.test.js test/js/assets/esm-manifest.test.js test/js/assets/css-manifest.test.js`

## Status

Active. Verified in v2.23.0 Option A.
