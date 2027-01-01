---
id: plan:modootoday/20270101010000
title: "v2.22.0 — Structural consolidation, interactive contracts, CLI migrator walker, and Rust parity"
status: archived
created: 2027-01-01T01:00:00Z
updated: 2027-01-01T01:00:00Z
rel:
  governs: [assets/js/modootoday, _layouts, _includes/modootoday, lib/modootoday, lib/modootoday/stubs/migrate, script/edge, script/starters/templates, docs/assets/js/tools, docs/assets/css/tools, docs/guides/tools, docs/recipes/system, crates/jekyll-modootoday-core, crates/jekyll-modootoday-render, crates/jekyll-modootoday-cli]
  depends_on: [adr:modootoday/20261231050002, adr:modootoday/20261231050003, adr:modootoday/20261231050004, adr:modootoday/20261231050005, adr:modootoday/20261231050006, adr:modootoday/20270101010001, adr:modootoday/20270101010002, adr:modootoday/20270101010003, adr:modootoday/20270101010004, adr:modootoday/20270101010005, adr:modootoday/20270101010006, adr:modootoday/20270101010007]
---

# v2.22.0 Master Plan — Structural Consolidation & Rust Parity

Prepared on branch `feat/v2-22-0-structural-consolidation` from clean `main` (`44ccea14`, `v2.21.0`). Consolidates duplicated client/walker logic introduced across earlier releases, completes interactive OpenAPI and RAG palette contracts, hardens static hygiene (CodeQL `#50`, starter workflow pinning), and closes remaining Rust standalone shell parity and CSS hot-reload gaps.

## Verified Baseline & Governance Hotspots (`main` `44ccea14`)

- **Hard limits (`test/project/layout_test.rb`):** `<= 12` direct files per directory, `<= 150L` per code file, `<= 300L` per test file, `README*.md <= 150L`, `AGENTS.md <= 4096 B`.
- **Directory headroom:**
  - `lib/modootoday/stubs/`: **12/12** (FULL — new migrator code stays in `stubs/migrate/`).
  - `lib/modootoday/stubs/migrate/`: **6/12** (`walker.rb` -> **7/12**; `hugo.rb`, `starlight.rb`, `obsidian.rb` -> **10/12**).
  - `lib/modootoday/init/`: **4/12** (`profiles.rb` -> **5/12**).
  - `script/edge/`: **6/12** (`analytics.mjs`, `worker-analytics.mjs` -> **8/12**).
  - `docs/assets/js/tools/`: **4/12** (`edge-report{-model,}.js`, `section-builder{-model,}.js` -> **8/12**).
  - `docs/assets/css/tools/`: **1/12** (`edge-report.css`, `section-builder.css` -> **3/12**).
  - `crates/jekyll-modootoday-render/src/theme/layouts/`: **7/12** (`listing.rs`, `docs_extra.rs` -> **9/12**).
- **Tight file & gzip budgets:**
  - `assets/js/modootoday/ai/ask.js`: `150L` (0L headroom; `3,456 B` cap) — refactored into thin shell via `ai/client.js`.
  - `assets/js/modootoday/chrome/palette-ask.js`: `103L` (`2,176 B` cap; currently imports heavy `ai/ask.js`).
  - `assets/js/modootoday/content/openapi-try.js`: `116L` (`2,432 B` cap).
  - `assets/js/modootoday/api/http-client.js`: `116L`.
  - `lib/modootoday/figures.rb`: `149L` (1L headroom; CodeQL `#50` on line 12).
  - `lib/modootoday/stubs/cli.rb`: `140L`.
  - `crates/jekyll-modootoday-cli/src/watch.rs`: `146L` (`4L` headroom).

## Consolidation Workstreams & Ownership

| WS | Scope | ADR | Branch / Owner | Primary Files | Gate |
| --- | --- | --- | --- | --- | --- |
| **WS1** | Unified Ask-AI client (`ai/client.js`) & lazy palette RAG (`search-chunks.json`) | `20270101010001` | `v222/js` (`v222-js`) | `assets/js/modootoday/ai/{client,ask}.js`, `chrome/palette-ask.js`, `_layouts/default.html`, `_includes/modootoday/assets/registry.html` | `node --test`, `esm-manifest.test.js`, `sheet_caps_test.rb` |
| **WS2** | End-to-end OpenAPI `openapi-try` interactive contract (`servers[]`, `{param}`/query, Body/Headers toggle, cURL redaction) | `20270101010002` | `v222/js` (`v222-js`) | `lib/modootoday/stubs/openapi/samples.rb`, `_includes/modootoday/doc/openapi-try.html`, `assets/js/modootoday/api/http-client.js`, `content/openapi-try.js` | `node --test test/js/api/*.test.js test/js/content/openapi-try.test.js`, `openapi_test.rb` |
| **WS3** | Shared `Migrate::Walker` (`--check`, `--copy-assets`), `init/profiles.rb`, CodeQL `#50`, `doc-drift.yml.erb` version pin | `20270101010003` | `v222/ruby` (`v222-ruby`) | `lib/modootoday/stubs/migrate/{walker,mkdocs,jtd,chirpy,docusaurus,runner}.rb`, `stubs/cli{,/args}.rb`, `init/{profiles,templates}.rb`, `figures.rb`, `script/starters/templates/doc-drift.yml.erb` | `mkdocs_test.rb`, `platforms_test.rb`, `init_cli_test.rb`, `workflow_test.rb`, `stdlib_requires_test.rb`, `layout_test.rb` |
| **WS4** | Rust standalone `--theme-shell` parity (`directory`, `archive`, `changelog`, `roadmap`) & typed SSE CSS HMR | `20270101010004` | `v222/rust` (`v222-rust`) | `crates/jekyll-modootoday-core/src/layout.rs`, `render/src/theme/layouts/{mod,parse,listing,docs_extra}.rs`, `theme/actions.rs`, `liquid_detect.rs`, `cli/src/{serve,watch,http/mod,http/util}.rs` | `cargo fmt/clippy/test`, `layout_v222_parity_test.rs`, `serve_reload_test.rs`, `layout_parity_test.rb` |
| **WS5** | Edge AI/MCP/search-zero analytics (`modootoday.edge-analytics.v1`) & static report viewer (`<edge-analytics-report>`) | `20270101010005` | Option B (`v2.22.0`) | `script/edge/{analytics,worker-analytics}.mjs`, `docs/assets/js/tools/edge-report{-model,}.js`, `docs/assets/css/tools/edge-report.css`, `docs/recipes/system/edge-ai-analytics*.md`, `docs/guides/tools/edge-analytics*.md` | `node --test test/js/edge/analytics.test.js`, DOM-only/no-PII checks |
| **WS6** | Static browser section builder (`<section-builder>`, 12 `md-components v1` sections, presets, `#hash` share) | `20270101010006` | Option B (`v2.22.0`) | `docs/assets/js/tools/section-builder{-model,}.js`, `docs/assets/css/tools/section-builder.css`, `docs/guides/tools/section-builder*.md` | `node --test test/js/tools/section-builder.test.js`, raw-HTML-free GFM checks |
| **WS7** | Hugo, Starlight, and Obsidian migrator adapters on shared `Migrate::Walker` + extracted `convert_colon_admonitions` | `20270101010007` | Option B (`v2.22.0`) | `lib/modootoday/stubs/migrate/{report,docusaurus,hugo,starlight,obsidian}.rb` | `bundle exec ruby -Ilib:test test/stubs/migrate/extra_platforms_test.rb`, `stdlib_requires_test.rb`, `layout_test.rb` |

## Cross-Workstream Constraints

1. **Zero fragmentation:** Single `ai/client.js` for all Ask-AI entry points; single `Migrate::Walker` for all 4 migrator adapters; zero new Cargo dependencies; `ABI_VERSION = 1` preserved via `#[serde(default)]`.
2. **Security baseline:** Strict CSP (zero inline `<script>`/`style=`), DOM-only rendering (zero `innerHTML`/`outerHTML`/`insertAdjacentHTML`), zero `localStorage`, HTTPS-only endpoints without userinfo/control chars, traversal & symlink/`realpath` guards, linear trailing-newline strip (zero ReDoS), `YAML.safe_load(..., aliases: false)`.
3. **Hygiene:** Every code file `<= 150L` (post-`cargo fmt` for Rust), every test file `<= 300L`, `<= 12` direct files per directory, zero host home paths in committed files, plain `bundle exec ...` commands in specs/docs.

## Verification & Integration Sequence

1. Each implementation branch (`v222/js`, `v222/ruby`, `v222/rust`) develops and verifies in an isolated git worktree against base `44ccea14`.
2. Integrate onto `feat/v2-22-0-structural-consolidation` with zero conflicts across disjoint ownership boundaries.
3. Run independent read-only audit (`v222-verifier`) covering security, fragmentation, asset gzip caps, line/dir caps, `md-components v1`, `ABI_VERSION = 1`, and ADR fidelity (`VERDICT: PASS`, `P0: 0 | P1: 0 | P2: 0`).
4. Promote ADRs `20270101010001..20270101010007` to `active` upon verification before opening the integration PR.
