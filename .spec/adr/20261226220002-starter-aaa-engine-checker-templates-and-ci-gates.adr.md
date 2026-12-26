---
id: adr:modootoday/20261226220002
title: Starter AAA scorecard engine, renderer stub sync, onboarding README, and universal QA_TT=1 gates
status: active
created: 2026-12-26T22:00:00Z
updated: 2026-12-26T22:00:00Z
rel:
  governs: [lib/modootoday/check, script/starters, test/system/starters.mjs, test/system/audit/config.mjs, .github/workflows/starters.yml, Rakefile]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/starter-aaa-standard, adr:modootoday/20261103152846, adr:modootoday/20261110021034, adr:modootoday/20261226080003]
---

# Starter AAA scorecard engine, renderer stub sync, onboarding README, and universal QA_TT=1 gates

## Context

`sot:modootoday/starter-aaa-standard` defines a measurable 6-pillar, 100-point rubric with Hard Gates. Without automated enforcement in the theme checker, renderer, starter templates, and CI, the 14 starters inevitably drift back toward sample quality whenever new features ship.

Specifically:

- `modootoday-check` has no unified `--aaa` scorecard mode aggregating security, discovery, media, content authenticity, UX, and DX signals.
- `Starters::Site#stub_kinds` only tracks `:twins`, `:records`, and `:aliases`; enabling `pwa.enabled: true`, `search.hybrid: true`, or `agent-skill` in a starter would drift on `theme-update.yml` unless the renderer knows them.
- `script/starters/templates/README.md.erb` gives minimal startup instructions without an auto-derived Feature Matrix or production launch checklist.
- `test/system/starters.mjs` only enables strict CSP on `3/14` starters and does not uniformly enforce `QA_TT=1` Trusted Types across starter demos.

## Decision

### 1. `modootoday-check --aaa` & `rake starters:aaa`

- Add a modular checker namespace under `lib/modootoday/check/aaa/` (each file `<= 150L`, one pillar per file plus `scorecard.rb` assembler):
  - Evaluates all Hard Gates and pillar weights from `sot:modootoday/starter-aaa-standard`.
  - Rejects placeholder prose patterns (`Lorem ipsum`, `Sample text`, `TODO`, `TBD`), missing `og_image`, missing `404`, missing `robots.txt` `Content-Signal`, missing/expiring `security.txt`, zero-image sites, missing strict flags, and missing `include: [.well-known]`.
  - Supports human text output, `--report=json`, and `--report=sarif`.
- Add `rake starters:aaa` to run `modootoday-check --aaa` across all 14 rendered starters and print a compact summary table. Keep advisory (non-blocking) during Phase B waves, then flip to hard-fail (`< 95` or any Hard Gate failure exits `1`) in Phase C.

### 2. Renderer & `theme-update.yml` stub synchronization (`>= 2.12.0`)

- Extend `Starters::Site` (`script/starters/site.rb`) and `Starters::Render` (`script/starters/render.rb`), gated to `Gem::Version.new(theme.version) >= Gem::Version.new("2.12.0")` so older pinned starters remain drift-free:
  - `pwa_enabled?`: include `:pwa` in `stub_kinds` when `mt["pwa"].is_a?(Hash) && mt["pwa"]["enabled"] == true`.
  - `hybrid_search?`: invoke `modootoday-stubs . --search-vectors --write` in `Render#one` and `Render#publish` when `mt["search"].is_a?(Hash) && mt["search"]["hybrid"] == true`.
  - `agent_skill?`: invoke `modootoday-stubs . --agent-skill --write` when `.well-known/agent-skills/index.json` is declared or `mt["agent_skill"] == true`.
- Update `script/starters/templates/pages.yml.erb` (gated to `>= 2.12.0`):
  - Run `search-vectors --check` when `hybrid_search?` is true.
  - Honor `example/starters.yml` `check:` flags including `--strict-schema`, `--rich-results`, `--links`, and `--llms-budget` on both Track A (verified CLI tarball) and Track B (`bundle exec`).

### 3. AAA onboarding `README.md.erb` (`>= 2.12.0`)

- Preserve `adr:modootoday/20261110021034`: link the theme's Command line page rather than duplicating CLI option tables.
- Gate template enhancements to `>= 2.12.0` and keep every rendered starter `README.md` at `<= 150` lines:
  - **Included features**: compact auto-derived table from `_config.yml` (`preset`, `csp`, `schema.strict`, `search`, `pwa`, `print`, `feeds`, `.well-known`, languages).
  - **5-minute launch checklist**: custom URL/`CNAME`, brand logo/favicon/OG card replacement, `security.txt` contact and expiry rotation, optional edge CSP/Markdown-negotiation headers.
  - **Customization map**: key paths (`_config.yml`, `_data/nav/`, `_data/i18n/`, `assets/images/`, `.well-known/`).
  - **Local verification**: exact `modootoday-stubs` and `modootoday-check` commands matching `stub_kinds` and `check_flags`.

### 4. Universal strict CSP & Trusted Types (`QA_TT=1`) in starter QA

- Update `test/system/starters.mjs` so every starter with `csp: true` in `test/system/audit/config.mjs` `STARTERS` is tested under both the strict CSP header and `require-trusted-types-for 'script'` (`QA_TT=1`).
- Keep `STARTERS` at existing `csp: true` entries (`docs`, `marketplace`, `print`) during `v2.12.0`, then expand to `14/14` in Phase C as Waves B1–B3 complete.
- Configure Lighthouse starter assertions to require Performance `>= 95`, Accessibility `100`, Best Practices `100`, and SEO `100`.

## Consequences

- Starters gain deterministic, zero-drift onboarding and strict automated quality gates across Track A and Track B.
- Upgrading existing starters via `theme-update.yml` stays completely automated with zero manual PRs once Wave B1–B3 configs land.
- Gating all template/stub changes to `>= 2.12.0` prevents `starters:check` breakage against currently pinned `v2.11.2` submodules.
