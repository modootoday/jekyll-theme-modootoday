---
id: adr:modootoday/20261221171129
title: Dual-audience documentation contract for human and agent docs
status: active
created: 2026-12-21T17:11:29Z
updated: 2026-12-21T17:27:25Z
rel:
  governs: [AGENTS.md, CONTRIBUTING.md, CHANGELOG.md, README.md, cliff.toml, script/docs/releases.rb]
  depends_on: [sot:modootoday/governance-and-conventions, adr:modootoday/20261109225758, adr:modootoday/20261109204422]
---

# Dual-audience documentation contract for human and agent docs

## Context

Long run-on paragraphs in `CONTRIBUTING.md`, a 3,700-character `SRC SITE` table cell in `README*.md`, 90-character mid-phrase cuts in `docs/reference/changelog.md`, dense release summaries in `CHANGELOG.md`, a flat 80-item `llms.txt` index, and stale references in `AGENTS.md` hurt both human scannability and agent token efficiency. Tagged `CHANGELOG.md` entries remain immutable (`test/project/changelog_test.rb`), so improvements apply forward in `cliff.toml`, in generators, and across living docs.

## Decision

1. **Human layer** (`README*.md`, `CHANGELOG.md`, `CONTRIBUTING.md`, `docs/guides/*`, `docs/recipes/*`, `docs/reference/changelog.md`):
   - Keep prose paragraphs short (3 to 4 lines max) and lead with user impact rather than internal CI or commit mechanics.
   - Keep table cells scannable: `lib/modootoday/check/cli.rb` summarizes `SRC SITE` by category and points to `reference/cli/` for the full rule catalog.
   - Group dense link lists by theme (e.g., `README*.md` `## Guides`) while keeping `README*.md` within 150 lines across English, Korean, and Japanese.
   - Structure `CHANGELOG.md` release summaries (for future releases starting with `1.17.0`) as 2 to 3 crisp user-facing sentences without internal ADR noise, and format `Visual:` notes as short semicolon-separated clauses. Tagged historical entries are never rewritten.
   - Render each release's cleaned one-sentence summary lead in `docs/reference/changelog.md` via `script/docs/releases.rb` alongside the section counts and leads.
2. **Agent layer** (`AGENTS.md`, `CLAUDE.md`, `.spec/sot/*`, `.spec/adr/*`, `lib/modootoday/schema/standards.yml`, `llms*.txt`, Markdown twins, `tokens.json`, SAM catalogs):
   - Provide an explicit read order in `AGENTS.md` (`AGENTS.md` -> `.spec/sot/` -> `lib/modootoday/schema/standards.yml` -> `RULES.md`), keep it within 4,096 bytes, and keep every command and path verified by `test/project/governance_test.rb`.
   - Keep `AGENTS.md` free of nonexistent tool names (use the `specfold` CLI / `spec`, `.spec/sot/`, and `modootoday-marketplace`).
   - Enable `modootoday.llms.group_by: nav` (with `optional:` links) on `docs/` so `llms.txt` groups pages by navigation section rather than emitting one flat 80-item list.
3. **Preserved invariants**: `md-components v1` (`sot:modootoday/md-components`) grammar, tagged `CHANGELOG.md` immutability, `README*.md` section parity and 150-line cap, `AGENTS.md` 4,096-byte cap, and public-surface hygiene remain unchanged.

## Consequences

Human readers scan README, CONTRIBUTING, and changelog pages faster without losing reference detail, while coding agents load compact, accurate entry points and grouped `llms.txt` indexes with less context waste.
