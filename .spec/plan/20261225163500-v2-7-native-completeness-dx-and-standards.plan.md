---
id: plan:modootoday/20261225163500
title: v2.7.0 Native Completeness, Modern DX, and Agent Standards Plan
status: archived
created: 2026-12-25T16:35:00Z
updated: 2026-12-25T16:35:00Z
rel:
  governs: [crates, exe, lib/jekyll_theme_modootoday, lib/modootoday, script, assets, src/components, .github/workflows/release.yml, docs]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions, sot:modootoday/technical-standards, adr:modootoday/20261225093500]
---

# v2.7.0 Native Completeness, Modern DX, and Agent Standards Plan

## Scope (Option A + B Combined, Non-Breaking `2.x` Minor)

1. **Pure-safe Rust syntax highlighter (`adr:modootoday/20261225163501`)**: Rouge-compatible token spans (`.k`, `.s`, `.c`, `.mi`, `.nb`, `.nf`, `.na`, `.nt`, `.gd`, `.gi`, `.o`, `.p`) in `crates/jekyll-modootoday-markdown/src/highlight/` with zero inline styles and `#![forbid(unsafe_code)]`.
2. **Tier-3 `100k+` completeness (`adr:modootoday/20261225163501`)**: opt-in `--shard-depth=0..2` flat-URL hex-prefix sharding (eliminating single-dir ext4 `audit` contention), per-language `search.json`/`search-<lang>.json` shard emission, and zero-dep `jekyll-modootoday watch` polling incremental builder.
3. **Native manager CLI, 4-target matrix, fast release, `serve --native` (`adr:modootoday/20261225163502`)**: `exe/jekyll-modootoday-native` (`install` / `doctor` / `path` with SHA-256 + Sigstore verification), `windows-x86_64` release target, parallel `release.yml` `push` tests (`bundle exec ruby script/ci/test-parallel` + `rake starters:build`), and `script/dev/serve.rb --native`.
4. **Code block UX & syntax contrast (`adr:modootoday/20261225163503`)**: shell `$ ` prompt-stripping copy, opt-in wrap toggle and terminal frame styling (strict CSP, Trusted Types clean), and automated WCAG syntax token contrast test.
5. **Deterministic freshness & drift audit (`adr:modootoday/20261225163503`)**: opt-in `modootoday-check --freshness[=DAYS]` checking stale `last_modified_at` timestamps and broken backticked repo paths with zero network or LLM calls.
6. **Skills over MCP & declarative WebMCP (`adr:modootoday/20261225163503`)**: `skills/list` and `skill://<name>` resource bridge in `script/mcp/` reading `.well-known/agent-skills/index.json`, plus opt-in `toolname`/`tooldescription` on `c: filter`, `c: subscribe`, and API playground forms.
7. **Command palette, component eject CLI, and roadmap sync (`adr:modootoday/20261225163503`)**: DOM-only `<mark>` snippet highlighting and quick actions in `palette.js`, `modootoday-stubs --eject=<ns>/<id>|list`, and `docs/reference/roadmap.{md,ko.md,ja.md}` moving `2.6.0` build engine to Supported now and documenting `2.7.0`.

## Non-Goals

- MDX, React/Vue islands, Twoslash, or any runtime third-party framework.
- External live citation badges or cloud-hosted CMS backends.
- Breaking `ABI_VERSION = 1`, `md-components v1`, or classic GitHub Pages Track A zero-plugin compatibility.

## Work Packages

- **WP0**: Spec-First baseline (`specfold check` 0/0, `guard public-surface` 0/0), branch `feat/v2-7-0`, draft plan and ADRs `20261225163501..03`.
- **WP1**: Parallel swarm implementation across non-overlapping slices (`rust-io`, `rust-audit`, `core-author`, `platform-author`, `docs-author-2`).
- **WP2**: Integration, projections (`components-build`, `esm-manifest`, `css-manifest`, `schema/generate`, `readme-commands`, `docs-index`, stamps), empirical `100k` sharded & `docs/` benchmarks, independent `@verifier` P0/P1/P2 audit, promote ADRs `active`, archive plan.
- **WP3**: Feature PR -> `chore/release-2.7.0` PR -> 3 manual release checks -> tag `v2.7.0` -> RubyGems + 11 Release assets -> 14/14 starter sync + `starter-gitlinks` -> 15/15 live HTTP `200`.
