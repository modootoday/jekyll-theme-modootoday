---
id: plan:modootoday/20261226032500
title: v2.10.0 zero-Jekyll native standalone, Docs-as-Tests, SEP-1649 v1, offline hybrid search, and sandboxed JS runner
status: archived
created: 2026-12-26T03:24:32Z
updated: 2026-12-26T03:35:30Z
rel:
  governs: [crates, _layouts/mcp-card.html, lib/modootoday/check, assets/js/modootoday, src/components, _includes/modootoday/assets/registry.html]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/technical-standards, sot:modootoday/governance-and-conventions, sot:modootoday/md-components]
---

# v2.10.0 Execution Plan

Non-breaking `2.x` minor milestone extending `v2.9.0` (`ae998fa7`).

## Work Packages

### WP0 — Spec-First Baseline
- Record master plan and 3 draft ADRs (`20261226032501`, `20261226032502`, `20261226032503`).
- Update `mcp` entry in `lib/modootoday/schema/standards.yml` and `sot:modootoday/technical-standards` for opt-in SEP-1649 v1 `server-card.json` shape alongside flat `mcp.json`.

### WP1 — Parallel Swarm Implementation
- **Stream 1 (`@rust-io`, `adr:modootoday/20261226032501`)**:
  - `BuildConfig.theme_root` & `emit_feeds` (keep `ABI_VERSION = 1`, zero new Cargo deps, `render/src` stays `12/12`!).
  - Incremental non-symlink theme+site asset copying (`assets.rs`, `--theme-root=DIR`).
  - Pure-safe `feed.xml` (Atom 1.0), `feed.json` (JSON Feed 1.1), and `robots.txt` (`jekyll-modootoday-index/src/feeds.rs`).
- **Stream 2 (`@platform-author`, `adr:modootoday/20261226032502`)**:
  - Opt-in `format: sep-1649` on `layout: mcp-card` (`$schema`, nested `transport`, `authentication`, boolean `capabilities` map) + validator.
  - `modootoday-check --code-lint` (`json`/`yaml` fenced blocks) and `--doc-drift[=MANIFEST]` (`lib/modootoday/check/source/`).
- **Stream 3 (`@core-author`, `adr:modootoday/20261226032503`)**:
  - Opt-in `modootoday.search.hybrid: true` (`assets/js/modootoday/chrome/search/hybrid.js`: zero-dep BM25F + optional Int8 cosine vector shard).
  - Opt-in `modootoday.code_run: true` colocated component (`src/components/content/code-run/`, 58 -> 59, sandboxed `allow-scripts` iframe, zero `allow-same-origin`, Trusted Types clean).
  - Asset cap headroom audit & cleanup for near-cap JS bundles in `_includes/modootoday/assets/registry.html`.
- **Stream 4 (`@docs-author-2`)**:
  - EN/KO/JA docs (`configuration`, `upgrade` `2.9 -> 2.10`, `agents`, `cli`, `api`, `recipes/search` & standalone guide, `roadmap.md`).

### WP2 — Integration, Verification, Independent `@verifier` Audit & Feature PR
- Linearly cherry-pick all 4 streams onto `feat/v2-10-0`.
- Regenerate `components-build`, `esm-manifest.mjs`, `css-manifest.mjs`, `schemas/`, `docs-index`, `source_revs.yml`, `last_modified_at`, `CHANGELOG.md`.
- Promote ADRs `20261226032501..03` -> `active`, archive plan -> `archived`.
- Run Rust (`fmt`, `clippy -D warnings`, `test`, `10k --theme-shell`), `npm test`, Ruby tests, `specfold check`, `guard public-surface`, `starters:check`, `pre-push`.
- `@verifier` `[pass]` -> PR CI green -> rebase-merge to `main`.

### WP3 — Autonomous `v2.10.0` Release, 14-Starter Sync & Dogfooding
- `chore/release-2.10.0` PR -> CI green -> merge -> 3 manual checks -> `release-status HEAD --verify`.
- Tag `v2.10.0`, approve `rubygems`, verify 6/6 jobs, RubyGems `2.10.0`, 11/11 Release assets.
- Sync 14 starters via `theme-update.yml`, run `starter-gitlinks.yml`.
- Dogfood PRs on `docs-starter` (`link_preview`, `api-catalog`, `agent-card`, `mcp/server-card.json` `sep-1649`) and `help-center-starter` (`backlinks`, `backlinks_graph`, `link_preview`).
- Final `starter-gitlinks.yml`, `starters: no drift`, 15/15 live HTTP `200`, `marketplace` `2.10.0`, and valid JSON on all new `.well-known` endpoints.
