---
id: plan:modootoday/20261231050000
title: "v2.21.0 (Draft) — Interactive customizer, OpenAPI v2, Ask AI streaming, doc-drift PR bot, Rust layout parity, and migrator/init CLI"
status: archived
created: 2026-12-31T05:00:00Z
updated: 2026-12-31T14:05:00Z
rel:
  governs: [assets/js/modootoday, lib/modootoday/stubs, lib/modootoday/check, crates/jekyll-modootoday-render, docs/guides/tools, script/ci, script/starters/templates, exe]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261225014501, adr:modootoday/20261231050001, adr:modootoday/20261231050002, adr:modootoday/20261231050003, adr:modootoday/20261231050004, adr:modootoday/20261231050005, adr:modootoday/20261231050006]
---

# v2.21.0 Master Implementation Plan (Draft — Proposals B & C)

Prepared from clean `main` (`89cf6a33`, `v2.20.0`) on branch `feat/v2-21-0-interactive-ai-migration`. All six ADRs are enriched with verified paths, governance limits, byte budgets, and verification gates. **Zero feature code is implemented until operator approves execution.**

## Verified Baseline & Governance Hotspots (`main` `89cf6a33`)

- **Hard limits (`test/project/layout_test.rb`):** `<= 12` direct files per directory, `<= 150L` per code file, `<= 300L` per test file, `README*.md <= 150L`, `AGENTS.md <= 4096 B`.
- **Directory headroom:**
  - `lib/modootoday/stubs/`: **12/12** (FULL — migrator **must** use `stubs/migrate/`).
  - `script/starters/templates/`: **10/12** (2 slots; `doc-drift.yml.erb` -> 11/12).
  - `lib/modootoday/stubs/openapi/`: **5/12** (`schema_tree.rb` -> 6/12).
  - `crates/jekyll-modootoday-render/src/theme/`: **5/12** (layouts go into `theme/layouts/`).
- **Tight file & gzip budgets:**
  - `docs/assets/js/tools/theme-customizer.js`: `144L` (split export/share modules).
  - `assets/js/modootoday/ai/ask.js`: `148L`, `3,096 / 3,456 B` gz (`360 B` headroom).
  - `assets/js/modootoday/chrome/palette.js`: `139L`, `2,534 / 2,944 B` gz (`410 B` headroom).
  - `assets/js/modootoday/content/openapi-try.js`: `108L`, `2,116 / 2,432 B` gz (`316 B` headroom; refactor to reuse `api/`).
  - `lib/modootoday/stubs/cli.rb`: `138L` (`openapi/parser.rb` `148L`, `render.rb` `144L`).

## Work Packages & Parallel Swarm Ownership

| WP | Scope | ADR | Owner | New / Modified Primary Paths | Key Gate |
| --- | --- | --- | --- | --- | --- |
| **WP1** | Theme Customizer v2 (DTCG `2025.10`, WCAG badge, `#hash` share, header/search preview) | `20261231050001` | `frontend-author` | `docs/assets/js/tools/customizer-{export,share}.js`, `theme-customizer.{js,css}`, `test/js/tools/customizer.test.js` | `node --test`, DTCG parity vs `script/tokens-json` |
| **WP2** | OpenAPI `openapi-try` v2 (reuse `api/`, memory-only auth, status/ms/bytes, recursive `$ref` `<details>`) | `20261231050002` | `frontend-author` + `ci-cli-author` | `assets/js/modootoday/content/openapi-try.js`, `registry.html`, `lib/modootoday/stubs/openapi/schema_tree.rb` | `node --test test/js/api/*.test.js`, `schema_tree_test.rb`, `esm-manifest --check` |
| **WP3** | Ask AI streaming inside `Cmd/Ctrl+K` (extend `modootoday.ai_search`, SSE/NDJSON, `connect-src` check) | `20261231050003` | `frontend-author` | `assets/js/modootoday/ai/stream.js`, `chrome/palette-ask.js`, `lib/modootoday/check/config/keys/pages/ai_search.rb` | `stream.test.js`, `palette-ask.test.js`, `0 B` when disabled |
| **WP4** | PR Doc-Drift Action (idempotent checklist comment, reusable workflow, starter template) | `20261231050004` | `ci-cli-author` | `script/ci/doc-drift-comment.mjs`, `.github/workflows/doc-drift-reusable.yml`, `script/starters/templates/doc-drift.yml.erb` | `doc-drift-comment.test.js`, `StarterWorkflowTest`, `yaml.safe_load` |
| **WP5** | Rust standalone `--theme-shell` parity (`home`, `hub`, `blog`, `news` + golden tests) | `20261231050005` | `rust-author` | `crates/jekyll-modootoday-render/src/theme/layouts/{mod,home,hub,blog,news}.rs`, `tests/layout_parity_test.rs` | `cargo fmt/clippy/test`, `layout_parity_test.rb` |
| **WP6** | Multi-platform migrator (`mkdocs`/`jtd`/`chirpy`/`docusaurus`) + offline `modootoday-init` CLI | `20261231050006` | `ci-cli-author` | `lib/modootoday/stubs/migrate/*.rb`, `exe/modootoday-init`, `lib/modootoday/init/*.rb`, `gemspec` | `mkdocs_test.rb`, `platforms_test.rb`, `init_cli_test.rb`, `layout_test.rb` |
| **WP7** | EN/KO/JA docs, `README*.md`, `cli`, `upgrade`, `roadmap`, independent audit & release | all 6 | `docs-author` + `verifier` | `docs/{guides,reference,recipes}/`, `README*.md`, `CHANGELOG.md` | `docs bloat: OK`, `verifier P0:0|P1:0|P2:0`, `fast-gate`, `specfold check` |

## Recommended Wave Order

- **Wave 1 (fast visible DX & adoption):** WP1 (`customizer v2`) + WP4 (`doc-drift` Action) + WP6 (`migrator` + `init`).
- **Wave 2 (API, AI & Rust parity):** WP2 (`openapi-try` v2) + WP3 (`Ask AI` streaming palette) + WP5 (Rust `home`/`hub`/`blog`/`news`).
- **Single Release (`v2.21.0`, SemVer MINOR):** Land Wave 1 + Wave 2 cleanly with zero stubs/leftovers before cutting `v2.21.0` (per SemVer discipline).

## Swarm & Verification Protocol

1. Parallelize independent read-only scouts and non-overlapping author worktrees (`workspace: share`); serialize heavy Ruby/Jekyll/Cargo/Playwright builds (30 GiB RAM, 0 swap).
2. Always use `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ...` locally for Ruby/Rake tasks.
3. Run `rake fix` (including `esm-manifest`, `css-manifest`, `readme-commands`, `docs-index`, `--last-modified`, `--source-revs`, `changelog`), `specfold check` (`0/0`), `specfold guard public-surface` (`0/0`), `fast-gate` (`24/24 ok`), `npm test`, and `cargo fmt/clippy/test`.
4. Require independent read-only `router-verifier` **`PASS (P0: 0 | P1: 0 | P2: 0)`** before opening PRs.
5. Promote ADRs `20261231050001..20261231050006` to `active` upon verification; keep PR-only rebase merges (no force-push, no `--no-verify`, `--label visual-ok` on reviewed visual changes).
6. Release gate: manual 3/3 (`ci.yml`, `lighthouse.yml`, `visual.yml -f base=v2.20.0`), `script/release-status HEAD --verify`, tag `v2.21.0`, RubyGems + GH Release 11/11, 14/14 starter sync, gitlinks PR, 15/15 live HTTP 200.

## Open Decision Before Coding

- Proceed with **full `v2.21.0` (Wave 1 + Wave 2)** together, or land **Wave 1 only** (`WP1 + WP4 + WP6`) first?
