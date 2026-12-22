---
id: adr:modootoday/20261222021001
title: CI docs site QA parallel sharding and table reflow rounding fix
status: active
created: 2026-12-22T02:10:01Z
updated: 2026-12-22T02:25:31Z
rel:
  governs: [.github/workflows/ci.yml, test/system/audit.mjs, test/system/audit/layout/table-reflow.mjs, assets/js/modootoday/data/table-stack.js]
  depends_on: [adr:modootoday/20261029210930, adr:modootoday/20261029211906, adr:modootoday/20261217122705, adr:modootoday/20261221163516]
---

# CI docs site QA parallel sharding and table reflow rounding fix

## Context

The `docs-qa` job in `.github/workflows/ci.yml` currently runs every build, static check, PWA build, full Chromium page audit across light/dark schemes and three languages, and WebKit offline smoke test serially inside a single runner job.

Separately, the 320 px light audit occasionally flags table 2 in `docs/guides/configuration.md` at 143 px column width. `test/system/audit/layout/table-reflow.mjs` checks `shown >= Math.min(c.width, 9 * rem) - 1` (143 px at a 16 px root) using subpixel `getBoundingClientRect()` measurements, while `assets/js/modootoday/data/table-stack.js` decides whether to stack using integer `scrollWidth > clientWidth + 1` against a `min-inline-size: 9rem` CSS rule. That 1 px / subpixel boundary mismatch allows a table to skip stacking and still trip the reflow floor.

## Decision

1. **Split `docs-qa` into parallel jobs while keeping the branch-protection check name**:
   - `docs-build`: checks out with `fetch-depth: 0`, runs `last-modified --check`, `source-revs --check`, `build-docs.sh`, `modootoday-check --twins`, `links.rb`, `coverage.rb`, `examples.rb`, and `build-pwa.sh`; uploads `docs-site` and `pwa-sites` artifacts with 1-day retention.
   - `docs-audit` matrix (`QA_SHARD=pages-light`, `pages-dark`, `suite`): runs Chromium audits in parallel against the downloaded artifact and uploads per-shard `qa-out`. When `QA_SHARD` is unset, `test/system/audit.mjs` runs the complete audit so local `npm run qa` behavior stays unchanged.
   - `docs-webkit`: installs WebKit only and runs `pwa.mjs pkg/pwa --browser=webkit --only=offline --smoke`.
   - Aggregate `docs-qa` job (`needs: [docs-build, docs-audit, docs-webkit]`, `if: always()`): preserves the exact required check name `docs site QA` for branch protection and fails if any upstream job did not succeed.
2. **Root-cause fix for the 320 px table reflow boundary flake**:
   - Reproduce the failure first before changing code.
   - Wait for `document.fonts.ready` and `settle(page, w)` in `test/system/audit/layout/table-reflow.mjs` so measurements occur on settled layout and webfont metrics.
   - Align `assets/js/modootoday/data/table-stack.js` stacking detection with real overflow (`scrollWidth > clientWidth`) rather than weakening the `9rem` column floor in the audit. Measured reproduction at 320 px light on `guides/configuration/` table 2: `clientWidth=272`, `scrollWidth=273`, table rect `273.266px` (`1.266px` real overflow), last column `144px` (`shown=142.734px < 143px`); removing `+ 1` stacks it cleanly with zero layout overflow.
   - Leave `docs/guides/configuration.md` untouched unless reproduction proves the table content geometry itself requires editing (coordinated with docs ownership).

## Consequences

Cuts docs site QA wall time via parallel Chromium and WebKit runners without changing local `npm run qa` invocation or branch-protection check names, and eliminates the 320 px subpixel reflow flake at its source instead of relaxing the layout assertion.
