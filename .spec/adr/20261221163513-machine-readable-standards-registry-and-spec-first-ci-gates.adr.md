---
id: adr:modootoday/20261221163513
title: Machine-readable standards registry and Spec-First CI gates
status: active
created: 2026-12-21T16:35:13Z
updated: 2026-12-21T16:55:43Z
rel:
  governs: [lib/modootoday/schema, script/release, test/project]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/technical-standards, sot:modootoday/governance-and-conventions]
---

# Machine-readable standards registry and Spec-First CI gates

## Context

`sot:modootoday/technical-standards` documents adopted standards in prose, while CI does not run the external `specfold` CLI (not an npm devDependency), `script/schema-vocab` writes `vocab.txt` without a version/SHA header, `script/release/commit_check.rb` omits `plan:`/`change:` spec IDs and top-level shipped files (`RULES.md`, `README*.md`, `LICENSE`), and several docs still say `Jekyll 3.10` instead of `Jekyll 3.9+`.

## Decision

1. Add `lib/modootoday/schema/standards.yml` as the machine-readable SSOT for pinned standard versions, drafts, and canonical URLs matching `sot:modootoday/technical-standards`.
2. Extend `test/project/spec_ids_test.rb` (runs in both `pre-push` and CI) to verify `standards.yml` parses cleanly and references committed `.spec/` IDs.
3. Update `script/schema-vocab` to emit a `#` version/date/SHA-256 header comment in `lib/modootoday/schema/vocab.txt` (ignored by the vocabulary loader).
4. Widen `script/release/commit_check.rb` `REF` regex to include `plan:` and `change:` and include top-level shipped files (`RULES.md`, `README.md`, `README.ko.md`, `README.ja.md`, `LICENSE`).
5. Align runtime-floor wording in `AGENTS.md`, `RULES.md`, and `docs/reference/rules*.md` to `Jekyll 3.9+`, and fix the spacing typo around `modootoday.search` in `lib/modootoday/check/cli.rb`.

## Consequences

Every standard version pin is testable in CI without adding runtime dependencies or relying on an external binary in GitHub Actions.
