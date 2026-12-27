---
id: plan:modootoday/20261226220000
title: v2.12.0 theme hardening and 14-starter AAA promotion master plan
status: archived
created: 2026-12-26T22:00:00Z
updated: 2026-12-27T03:15:00Z
rel:
  governs: [_layouts, _includes, lib/modootoday, script/starters, script/release-prep, example/starters.yml, test/system, .github/workflows, docs]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/starter-aaa-standard, sot:modootoday/governance-and-conventions, sot:modootoday/docs-demo-to-starter-map, sot:modootoday/technical-standards, adr:modootoday/20261225014501, adr:modootoday/20261226220001, adr:modootoday/20261226220002, adr:modootoday/20261226220003, adr:modootoday/20261226220004]
---

# v2.12.0 Theme Hardening & 14-Starter AAA Promotion Plan

Promote `jekyll-theme-modootoday` to `v2.12.0` and elevate all 14 published starter repositories from uneven samples into production-grade AAA templates governed by `sot:modootoday/starter-aaa-standard`.

## Baseline & Empirical Gap Summary (`v2.11.2`, `main` `8cdbced9`)

| Dimension | Current (`v2.11.2`) | AAA Target | Delta |
| :--- | :---: | :---: | :---: |
| `modootoday.csp: strict` | 3 / 14 (`docs`, `marketplace`, `print`) | 14 / 14 | +11 |
| `modootoday.schema.strict: true` | 1 / 14 (`marketplace`) | 14 / 14 | +13 |
| Dedicated 1200x630 `og_image` | 6 / 14 | 14 / 14 | +8 |
| Branded `404.md` (`layout: error`) | 2 / 14 (`docs`, `help-center`) | 14 / 14 | +12 |
| `robots.txt` (`Content-Signal`) | 3 / 14 (`docs`, `blog`, `newsroom`) | 14 / 14 | +11 |
| `.well-known/` (`security.txt` / discovery) | 3 / 14 (`docs`, `marketplace`, `oss`) | 14 / 14 | +11 |
| Search (`palette` / `hybrid`) | 6 / 14 | 11 / 14 (`4` hybrid) | +5 |
| Machine feeds (`xml` / `json`) | 4 / 14 | All serial/release starters | +1–2 |
| Offline PWA (`pwa.enabled: true`) | 0 / 14 | 5 / 14 | +5 |
| Print / Track A PDF | 1 / 14 (`print`, PDF pending) | 5 / 14 (`1` PDF active) | +4 |
| Zero-image starters | 2 (`docs`, `landing`) | 0 | -2 |
| Open demo-migration waves | 1 (Wave 7 `orbit`) | 0 | -1 |
| Open `v2.11.2` theme follow-ups | 3 | 0 | -3 |

## Canonical Specifications

- `sot:modootoday/starter-aaa-standard` — 6-pillar, 100-point AAA scorecard and Hard Gates.
- `adr:modootoday/20261226220001` — `v2.12.0` fixes for `_layouts/doc.html` reading-time order, classic-Pages-safe `ThemeSkill` `.txt` stub + `release-prep` sync, and Track A `pages-pdf.yml.erb` ownership guard.
- `adr:modootoday/20261226220002` — `modootoday-check --aaa`, `rake starters:aaa`, `Starters::Site`/`Render` stub sync, AAA `README.md.erb`, strict `pages.yml.erb`, and universal `QA_TT=1` starter audits.
- `adr:modootoday/20261226220003` — 14-starter AAA upgrade matrix executed across Waves B1, B2, and B3.
- `adr:modootoday/20261226220004` — Wave 7 `orbit` migration into `landing-starter` and `docs/` demo-file cleanup.

## Hard Invariants

- Non-breaking `2.x` milestone; preserve full Track A (classic GitHub Pages) and Track B (GitHub Actions / Jekyll 4) parity.
- Keep `ABI_VERSION = 1` and zero new Cargo dependencies; no edits to `sot:modootoday/md-components` body syntax.
- Enforce repository caps: code `<= 150L`, tests `<= 300L`, directories `<= 12` files, `README*.md <= 150L`, `AGENTS.md <= 4096 B`.
- Never touch external Guides repositories; never force-push, squash, or run `--no-verify`.
- Zero-residual release completeness (`adr:modootoday/20261225014501`): complete all Phase A items and pass independent verifier audit before tagging `v2.12.0`.
- Zero internal paths, private emails, tokens, emojis, or `accel` in committed files, commits, PRs, or release notes.

## 3-Phase Execution Roadmap

### Phase A — Theme `v2.12.0` Release

- **WP1 — Resolve `v2.11.2` follow-ups (`adr:modootoday/20261226220001`)**
  - Move `doc_reading_time` injection in `_layouts/doc.html` after `sections.html` and after `mt-summary` when present; add `test/layouts/features/doc_reading_time_test.rb`.
  - Switch `ThemeSkill` to emit classic-Pages-safe `SKILL.md.txt` (`layout: null`, exact raw bytes matching `index.json` SHA-256), verify byte digest in `modootoday-check`, remove legacy `docs/.well-known/agent-skills/jekyll-theme-modootoday/SKILL.md`, and wire `script/release-prep` to refresh `--agent-skill`.
  - Ship PR #156's Track A `pages-pdf.yml.erb` `_site` ownership fix in `v2.12.0`.
- **WP2 — Automated AAA engine & starter templates (`adr:modootoday/20261226220002`)**
  - Add `lib/modootoday/check/aaa/` (`--aaa`, text/JSON/SARIF) and `rake starters:aaa`.
  - Extend `script/starters/{site,render}.rb` with `>= 2.12.0`-gated `pwa`, `search-vectors`, and `agent-skill` stub sync.
  - Upgrade `README.md.erb` (Feature Matrix, 5-Minute Launch Checklist, Customization Map, `<= 150L`) and `pages.yml.erb` (strict check flags + `search-vec.json --check`).
  - Enable `QA_TT=1` in `test/system/starters.mjs` for every starter marked `csp: true`.
- **WP3 — Docs, verification & `v2.12.0` release**
  - Update EN/KO/JA docs (`guides/upgrade`, `guides/configuration`, `reference/cli`, `reference/api`, `guides/agents`, `reference/roadmap`, `README*.md`, `AGENTS.md`), stamp `docs-index`, `--last-modified`, and `--source-revs`.
  - Promote `adr:modootoday/20261226220001` and `adr:modootoday/20261226220002` to `active`.
  - Pass independent verifier audit, full CI matrix, manual release checks (`ci.yml`, `lighthouse.yml`, `visual.yml`), publish `v2.12.0` to RubyGems + GitHub Release, and sync 14/14 starters via `theme-update.yml`.

### Phase B — 14-Starter AAA Promotion Waves (`adr:modootoday/20261226220003`)

- **Wave B1 — Knowledge & Developer Flagships**: `docs`, `oss`, `help-center`, `course`.
- **Wave B2 — Publishing, Print & Media**: `print` (enables Track A two-pass PDF), `blog`, `newsroom`, `podcast`, `conference`.
- **Wave B3 — Product, Commerce & Organization**: `landing` (closes Wave 7 `orbit` per `adr:modootoday/20261226220004`), `saas`, `marketplace`, `company`, `portfolio`.

Each starter PR passes its own GitHub Actions build + `modootoday-check` (and PDF build for `print`) before rebase merge and live HTTP `200` verification.

### Phase C — AAA Hard-Gate Lock-in & Wave 7 Closeout

- Run `starter-gitlinks.yml`, pull submodules, and verify `rake starters:render starters:check` (`starters: no drift`).
- Flip `test/system/audit/config.mjs` `STARTERS` to 14/14 `csp: true` with `QA_TT=1` and make `rake starters:aaa` hard-enforced (`>= 95/100`, `0` Hard Gate failures) in `.github/workflows/starters.yml`.
- Mark Wave 7 `done` in `sot:modootoday/docs-demo-to-starter-map`, delete obsolete `orbit` demo files from `docs/`, update `test/project/docs_moves_test.rb`, promote `sot:modootoday/starter-aaa-standard` and `adr:modootoday/20261226220003..04` to `active`, archive this plan, and verify 15/15 live sites + `SKILL.md` byte-exact SHA-256 over HTTP `200`.

## Swarm Role Partitioning & Verification Matrix

| Role | Ownership | Verification |
| :--- | :--- | :--- |
| `spec-architect` | SoT/ADR updates when design adjusts | `specfold check`, `spec_ids_test.rb` |
| `core-author` | `_layouts/doc.html`, `ThemeSkill`, `release-prep`, `check/aaa/`, `script/starters/` | Targeted Minitest + full CI matrix |
| `media-author` | Brand-coherent 1200x630 `og.webp`, domain diagrams, Wave 7 `orbit` assets | Dimensions/WebP/CSP/visual diff checks |
| `starter-author` | Wave B1/B2/B3 starter content, config, `.well-known/`, PRs | Starter CI + `modootoday-check --aaa` |
| `docs-author` | EN/KO/JA docs, `README.md.erb`, stamps, Wave 7 stubs | `docs-index`, `--doc-drift`, `--i18n-pages` |
| `verifier` | Independent read-only P0/P1/P2 audit at Phase A/B/C gates | `QA_TT=1`, Lighthouse, `starter-aaa-standard` |

Keep heavy Jekyll builds, full test suites, and Playwright runs serialized (one at a time) while running read-only audits, drafting, and media/starter edits in parallel.
