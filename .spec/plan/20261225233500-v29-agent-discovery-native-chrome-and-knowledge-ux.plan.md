---
id: plan:modootoday/20261225233500
title: v2.9.0 agent discovery triangle, Rust full theme shell, knowledge UX, and edge markdown negotiation
status: archived
created: 2026-12-25T23:36:41Z
updated: 2026-12-25T23:50:00Z
rel:
  governs: [_layouts, _includes, assets/js/modootoday, src/components, lib/modootoday/check, script/edge, crates]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/technical-standards, sot:modootoday/governance-and-conventions, sot:modootoday/md-components]
---

# v2.9.0 Execution Plan (Integrated Track A + Track B + Track C)

Non-breaking `2.x` minor milestone extending `v2.8.1` (`351d3f4d`).

## Work Packages

### WP0 — Spec-First Baseline
- Record master plan and 3 draft ADRs (`20261225233501`, `20261225233502`, `20261225233503`).
- Register RFC 9727 (`rfc-9727`) and A2A (`a2a`), and extend `mcp` note for SEP-1649 `/.well-known/mcp/server-card.json` in `sot:modootoday/technical-standards` and `lib/modootoday/schema/standards.yml`.

### WP1 — Parallel Swarm Implementation
- **Stream A (`@platform-author`, `adr:modootoday/20261225233501`)**:
  - `layout: api-catalog` (RFC 9727 `/.well-known/api-catalog`, `application/linkset+json`) + checker validator.
  - `layout: agent-card` (A2A `/.well-known/agent-card.json`) + checker validator.
  - MCP SEP-1649 `/.well-known/mcp/server-card.json` support alongside `/.well-known/mcp.json`.
  - `.well-known` ↔ `.github/workflows/pages.yml` `include-hidden-files: true` static checker warning.
  - `modootoday-check --llms-budget[=TOKENS]` deterministic UTF-8 token budget audit.
  - Deployable edge Markdown negotiation adapter (`script/edge/markdown-negotiate.mjs` + Cloudflare/Vercel/Deno wrappers).
- **Stream B (`@rust-io`, `adr:modootoday/20261225233502`)**:
  - Zero-new-dep `_config.yml` reader (`title`, `lang`, `baseurl`, `modootoday.preset`) + CLI flags on `build`/`watch`/`serve`.
  - Full strict-CSP `--theme-shell` chrome (left sidebar, right TOC from 1-pass headings, breadcrumb, prev/next pagination, footer, allowlisted preset stylesheet, external `theme-init.js`/`theme-toggle.js`/`search-keys.js`).
  - Loopback-only auto-reload client (`/__mt_reload.js` + live HTML injection in `http.rs`, never written to `_site/`).
- **Stream C (`@core-author`, `adr:modootoday/20261225233503`)**:
  - Opt-in `modootoday.link_preview: true` colocated component (`src/components/doc/link-preview/`, native `popover="manual"`, lazy `search.json` reuse, zero `innerHTML`/inline styles, strict CSP & Trusted Types clean).
  - Opt-in `modootoday.backlinks_graph: true` colocated component (`src/components/doc/backlinks-graph/`, pure radial SVG using existing backlinks list, zero extra JSON/inline styles/deps).
- **Stream D (`@docs-author-2`)**:
  - 30-locale i18n keys for `link_preview` and `backlinks_graph`.
  - EN/KO/JA docs (`configuration`, `upgrade` `2.8 -> 2.9`, `agents`, `api`, `cli`, `recipes/standards/edge-headers`), `roadmap.md`, `README*.md`, `AGENTS.md`.

### WP2 — Linear Integration, Verification & PR
- Linearly integrate worker commits onto `feat/v2-9-0`.
- Regenerate projections (`components-build`, `schema/generate.rb`, `readme-commands`, `docs-index`, `changelog`, `last-modified`, `source-revs`).
- Run Rust (`fmt`, `clippy -D warnings`, `test`, `release`), `10k --theme-shell` full-chrome benchmark, `npm test`, Ruby tests, `starters:render starters:check`, `specfold check`/`guard public-surface`, `pre-push`.
- Promote ADRs `20261225233501..20261225233503` -> `active`, archive this plan -> `archived`.
- Independent `@verifier` audit -> fix all P0/P1/blocking P2 -> PR CI green -> rebase-merge to `main`.

### WP3 — Autonomous `v2.9.0` Release & 14-Starter Sync
- `chore/release-2.9.0` PR -> CI green -> merge -> 3 manual checks -> `release-status HEAD --verify`.
- Tag `v2.9.0`, approve `rubygems` deployment, verify 6/6 jobs, RubyGems `2.9.0`, 11/11 Release assets.
- Sync 14 starters via `theme-update.yml`, run `starter-gitlinks.yml`, verify `starters: no drift`, 15/15 live HTTP `200`, `marketplace` `"generator.version": "2.9.0"`, 7/7 Track C endpoints HTTP `200`.
