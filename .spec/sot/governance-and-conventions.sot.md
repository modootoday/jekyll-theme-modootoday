---
id: sot:modootoday/governance-and-conventions
title: Governance and authoring conventions
status: active
created: 2026-12-21T16:35:13Z
updated: 2026-12-25T05:20:00Z
verify: [sh script/hooks/pre-push]
rel:
  governs: [.spec, AGENTS.md, CONTRIBUTING.md, test/project]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261029224006, adr:modootoday/20261109225836]
---

# Governance and authoring conventions

## Rule

Canonical summary of repository governance and authoring conventions (details in `CONTRIBUTING.md`, short form in `AGENTS.md`):

1. **Spec-First authority** (`adr:modootoday/20261219133600`): `.spec/` (`sot`, `adr`, `plan`, `research`, `audit`) precedes implementation. Every ID cited outside `.spec/` resolves to a committed document (`test/project/spec_ids_test.rb`).
2. **Spec lifecycle**: upcoming decisions start `status: draft`, promote to `active` when implemented, and move to `superseded` (or `archived` for plans) when replaced or finished. Reconcile mismatches in the ADR before changing code.
3. **Layout and size limits** (`test/project/layout_test.rb`, `adr:modootoday/20261029224006`):
   - At most `12` tracked files per directory (exceptions justified in `FLAT_OK`).
   - Code files (`lib/`, `exe/`, `script/`, `assets/js/`, `test/` helpers): at most `150` lines.
   - Test files (`*_test.rb`, `*.test.js`): at most `300` lines.
   - Native workspace (`crates/`): at most `12` tracked files per directory, `150` lines for `crates/*/src/**/*.rs`, and `300` lines for `crates/*/tests/**/*.rs` (`adr:modootoday/20261225052002`).
   - `AGENTS.md` at most `4096` bytes (`test/project/governance_test.rb`); `README*.md` at most `150` lines (`test/project/readme_test.rb`).
   - One responsibility per file; assembling files sit beside their parts directory.
4. **Generators fix, checks verify** (`adr:modootoday/20261109225836`): `bundle exec rake fix` runs generators (`docs-index`, `readme-commands`, `i18n-build`, `version-include`, `changelog`). Never edit generated output by hand.
5. **Commits and changelog**: Conventional Commits (`script/commit-check`), `git-cliff` generated `CHANGELOG.md` (`cliff.toml`), corrections for pushed commits via `.changelog-overrides.yml`, stamp commits carry `Changelog: none`. PRs land via rebase merge (never force-push or squash, preserving `last_modified_at` commit dates).
6. **Documentation and localization**: English (`README.md`, `RULES.md`, `docs/`) is canonical; Korean and Japanese translations update together, stamped via `ruby script/docs-index --stamp`, then `modootoday-stubs docs --last-modified --write` and `--source-revs --write`. Relative links name the Markdown file (`adr:modootoday/20261114115001`). Interface strings live in `i18n/<lang>.yml` (30 locale catalogs + `languages.yml` + `glossary.yml`).
7. **Public-surface hygiene**: zero local paths, box names, private emails, tokens, internal draft paths, or unapproved emojis in committed files, commits, PRs, or releases (`specfold guard public-surface`, `test/project/governance_test.rb`).
8. **Release gates** (`adr:modootoday/20261225014501`): SemVer 2.0.0 tag releases only through protected RubyGems environment (`RELEASING.md`, `adr:modootoday/20261029201115`) with manual `ci.yml`, `lighthouse.yml`, and `visual.yml` verification and starter synchronization:
   - **Version bump mapping**: `PATCH` for fixes and security patches only; `MINOR` for a single cohesive non-breaking milestone release; `MAJOR` for breaking changes accompanied by a migration bridge and upgrade guide.
   - **Zero-residual release completeness rule**: do not cut fragmented or mid-wave releases; 100% of planned milestone items and in-flight migrations (for example `56/56` component colocation) must finish with zero residuals and pass independent verifier audit before tagging.
9. **Dual-audience documentation** (`adr:modootoday/20261221171129`): separate human-facing docs (`README*.md`, `CHANGELOG.md`, `CONTRIBUTING.md`, `docs/guides/*`, `docs/recipes/*`, `docs/reference/changelog.md`: short paragraphs, user-impact leads, compact tables, grouped links; immutable tagged changelog entries) from agent-facing surfaces (`AGENTS.md`, `CLAUDE.md`, `.spec/`, `lib/modootoday/schema/standards.yml`, `llms*.txt`, twins, `tokens.json`, SAM catalogs: explicit read order, deterministic structure, strict caps).

## Why

Centralizes rules that were previously split across `CONTRIBUTING.md`, `AGENTS.md`, `test/project/*.rb`, and multiple ADRs so contributors and agents share one verifiable authority.

## Verification

`script/hooks/pre-push` (20 checks), `bundle exec rake test` on `github-pages` and `jekyll4`, `specfold check`, and `specfold guard public-surface`.
