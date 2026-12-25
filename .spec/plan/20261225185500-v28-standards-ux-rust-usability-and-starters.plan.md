---
id: plan:modootoday/20261225185500
title: v2.8.0 AI standards, reader UX, Rust engine usability, and starter dogfooding
status: archived
created: 2026-12-25T18:55:00Z
updated: 2026-12-25T21:24:15Z
rel:
  governs: [_layouts, _includes, assets/js/modootoday, lib/modootoday/check, crates, example]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/technical-standards, sot:modootoday/governance-and-conventions, sot:modootoday/md-components]
---

# v2.8.0 Execution Plan (Track A + Track B + Track C)

Non-breaking `2.x` minor milestone extending `v2.7.0` (`ef3cf845`).

## Work Packages

### WP0 — Spec-First Baseline
- Record master plan and draft ADRs (`20261225185501`, `20261225185502`, `20261225185503`).
- Register RSL 1.0 (`rsl`) and JSON Feed 1.1 (`json-feed`) in `sot:modootoday/technical-standards` and `lib/modootoday/schema/standards.yml`.

### WP1 — Parallel Implementation
- **Track A (`adr:modootoday/20261225185501`)**:
  - `layout: rsl` (`/rsl.xml`) + `robots.html` `license:` directive.
  - `layout: json-feed` (`/feed.json`, JSON Feed 1.1) + `layout: mcp-card` (`/.well-known/mcp.json`).
  - Opt-in `page_actions: { open_in: [claude, chatgpt, perplexity] }` deep links (zero JS, strict CSP).
  - Opt-in BYO HTTPS feedback widget (`modootoday.feedback.endpoint`, `assets/js/modootoday/doc/feedback.js`, Trusted Types clean, 30-locale i18n).
  - `doc` layout `series:` + `doc_reading_time` + Korean character-rate calibration in `reading-time.html`.
  - Checker validation + JSON Schema regeneration + EN/KO/JA docs.
- **Track B (`adr:modootoday/20261225185502`)**:
  - Pure-safe Rust Rouge highlighter expanded from 12 to 25 language families (`langs_extra.rs`).
  - Opt-in Tier-3 theme HTML shell (`BuildConfig.theme_shell`, `--theme-shell`, `theme_shell.rs`).
  - Zero-dependency loopback `jekyll-modootoday serve` with static MIME/CSP headers, traversal/symlink rejection, and `/__mt_reload` SSE live reload.

### WP2 — Integration, Verification & PR
- Linearly integrate parallel streams on `feat/v2-8-0`, regenerate projections/stamps/schemas.
- Run Rust (`fmt`, `clippy -D warnings`, `test`, `release`), `10k --theme-shell` benchmark, `npm test`, dual-stack Ruby tests, `modootoday-check --twins --rich-results`, `starters:render starters:check`, `specfold check`/`guard public-surface`, and `pre-push`.
- Independent `@verifier` audit -> fix all P0/P1/blocking P2 -> PR CI green -> rebase-merge to `main`.

### WP3 — Autonomous `v2.8.0` Release & Starter Sync
- `chore/release-2.8.0` PR (`script/release-prep 2.8.0`, `CHANGELOG.md`, stamps) -> CI green -> merge.
- Manual release checks (`ci.yml`, `lighthouse.yml`, `visual.yml -f base=v2.7.0`) -> `release-status HEAD --verify`.
- Tag `v2.8.0`, approve `rubygems` deployment, verify 6/6 jobs, RubyGems `2.8.0`, and 11/11 Release assets.
- Sync 14 starters via `theme-update.yml`, run `starter-gitlinks.yml`, verify `starters: no drift` and 15/15 live HTTP `200`.

### WP4 — Track C: Starter Dogfooding (`adr:modootoday/20261225185503`)
- Open and merge targeted adoption PRs on `docs`, `blog`, `newsroom`, `conference`, and `oss` starters (pinned `@v2.8.0`), each verified by starter CI.
- Sync `starter-gitlinks.yml`, verify `starters: no drift`, live HTTP `200` on sites and new endpoints (`/rsl.xml`, `/feed.json`, `/.well-known/mcp.json`).
