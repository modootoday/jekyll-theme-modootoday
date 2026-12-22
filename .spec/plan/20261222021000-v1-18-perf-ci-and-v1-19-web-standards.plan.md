---
id: plan:modootoday/20261222021000
title: Stage 1 (v1.18.0) performance and CI acceleration and Stage 2 (v1.19.0) web standards plan
status: archived
created: 2026-12-22T02:10:00Z
updated: 2026-12-22T07:15:25Z
rel:
  governs: [.spec, .github/workflows, script/starters/templates/pages.yml.erb, _layouts, _includes/modootoday, _sass/modootoday, assets/js/modootoday, lib/modootoday, test/system/audit]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions, sot:modootoday/modularity-and-extensibility, sot:modootoday/technical-standards, adr:modootoday/20261221163516, adr:modootoday/20261221171129]
---

# Stage 1 (v1.18.0) performance and CI acceleration and Stage 2 (v1.19.0) web standards plan

## Work packages and gates

### Gate 1 — Stage 1 (`v1.18.0`): Performance and CI acceleration

- **WP0 (Spec-First baseline)**: update draft `adr:modootoday/20261221165343`, add draft ADRs `20261222021001`–`20261222021005`, and publish this master plan.
- **WP1 (`adr:modootoday/20261221165343`)**: deterministic zero-dep `modootoday-cli` release tarball with complete `__dir__` runtime manifest, `SHA256SUMS`, Sigstore attestation, Track A fail-closed fetch/verify (`>= 1.18.0`), and Track B strict-key `.jekyll-cache` (never `--incremental`).
- **WP2 (`adr:modootoday/20261222021001`)**: shard `docs-qa` into parallel `docs-build`, `docs-audit` matrix, `docs-webkit`, and aggregate `docs site QA` check; fix the 320 px table reflow subpixel rounding flake at the root cause.
- **WP3 (`adr:modootoday/20261222021002`)**: safe `1.x`-compatible stylesheet link/CSS slimming, hero `fetchpriority="high"` duplicate/lazy-conflict guard tests, and zero-JS `reading_progress` regression tests.
- **Gate 1 closeout**: independent verification, promote Stage 1 ADRs to `active`, add `slsa-sigstore` to `lib/modootoday/schema/standards.yml` and `sot:modootoday/technical-standards`, update EN/KO/JA docs (`upgrade`, `roadmap`, `CHANGELOG.md`).

### Gate 2 — Stage 2 (`v1.19.0`): Web standards and agent protocol expansion

- **WP4 (`adr:modootoday/20261222021003`)**: opt-in `layout: security-txt` (RFC 9116), opt-in `layout: speculation-rules` (WICG JSON), `lib/modootoday/check/layouts/well_known/` validators, sitemap exclusion, TDMRep confirmed out-of-core, and docs-only edge `Accept: text/markdown` + `Link` / `Speculation-Rules` header recipes.
- **WP5 (`adr:modootoday/20261222021004`)**: keep `rel="expect"` default-on, add progressive `view-transition-class: mt-chrome`, add `test/system/audit/a11y/target-size.mjs` (WCAG 2.2 SC 2.5.8), and remove raw HTML/DOM-parser sinks for Trusted Types compatibility (plus `csp.md` `TrustedScriptURL` note).
- **WP6 (`adr:modootoday/20261222021005`)**: opt-in `modootoday.search.palette: true` native `<dialog>` command palette (`assets/js/modootoday/chrome/palette.js`) reusing search shards and heading anchors; register gzip cap in `registry.html` after Gate 1 merges; versioned docs deferred to a future ADR.
- **Gate 2 closeout**: independent verification, promote Stage 2 ADRs to `active`, add `rfc-9116`, `speculation-rules`, and `trusted-types` to `lib/modootoday/schema/standards.yml` and `sot:modootoday/technical-standards`, update EN/KO/JA docs (`upgrade`, `roadmap`, `csp`, `api`, `CHANGELOG.md`), and archive this plan.

## Planned `standards.yml` and `sot:modootoday/technical-standards` sync

Keep the registry aligned with shipped code only:

| Standard ID | Status | Gate | Spec | URL |
| --- | --- | --- | --- | --- |
| `slsa-sigstore` | `active` | Gate 1 | `adr:modootoday/20261221165343` | `https://slsa.dev/` |
| `rfc-9116` | `active` | Gate 2 | `adr:modootoday/20261222021003` | `https://www.rfc-editor.org/rfc/rfc9116` |
| `speculation-rules` | `experimental` | Gate 2 | `adr:modootoday/20261222021003` | `https://wicg.github.io/nav-speculation/speculation-rules.html` |
| `trusted-types` | `experimental` | Gate 2 | `adr:modootoday/20261222021004` | `https://www.w3.org/TR/trusted-types/` |

`tdmrep` remains excluded per `adr:modootoday/20261219144502`.

## Disjoint file ownership

| Owner | Exclusive paths | Shared-file sequencing |
| --- | --- | --- |
| `docs-author` | `.spec/**`, `lib/modootoday/schema/standards.yml`, `docs/**` (EN/KO/JA, edge recipes, `csp.md` Trusted Types note), `i18n/*.yml`, `README*.md`, `AGENTS.md`, `CHANGELOG.md` | Sole owner of `.spec/` and `docs/`; edits `docs/guides/configuration.md` only if WP2 requests |
| `perf-author` | `.github/workflows/{release,ci}.yml`, `script/starters/templates/pages.yml.erb`, `test/system/audit.mjs`, `test/system/audit/layout/table-reflow.mjs`, `assets/js/modootoday/data/table-stack.js`, `_includes/modootoday/assets/sheets.html`, `_includes/modootoday/pages/hero*`, `_sass/modootoday/base/_reading.scss`, Stage 1 tests | Edits `_includes/modootoday/assets/registry.html` in Gate 1 only |
| `standards-author` | `_layouts/{security-txt,speculation-rules}.html`, `_layouts/sitemap.html`, `_layouts/default.html`, `lib/modootoday/check/layouts/well_known/**`, `lib/modootoday/check/cli.rb`, `lib/modootoday/check/config/keys/pages/search.rb`, `_sass/modootoday/base/_transitions.scss`, `test/system/audit/a11y/target-size.mjs`, `test/system/audit/pages.mjs`, `assets/js/modootoday-mermaid.js`, `assets/js/modootoday/{chrome/search*,chrome/palette.js,content/code-copy.js,pwa/offline.js,blog/comments.js}`, Stage 2 tests | Edits `_includes/modootoday/assets/registry.html` in Gate 2 only (after Gate 1 merges) |

## Verification

- `specfold check` (0 errors / 0 warnings) and `specfold guard public-surface` (0 errors / 0 warnings)
- `ruby test/project/spec_ids_test.rb`
- Stage 1: docs build benchmark + byte parity, `npm test`, dual-stack Ruby tests, `modootoday-check docs <site> --twins --rich-results --strict-schema`
- Stage 2: RFC 9116 / Speculation Rules checker tests, WCAG 2.2 SC 2.5.8 audit, Trusted Types sink assertion test, command palette CSP/ARIA/gzip checks, dual-stack Ruby tests
- Hard constraints preserved: `sot:modootoday/md-components` v1 untouched, Jekyll `>= 3.9, < 5.0`, file/directory caps, public-surface hygiene
