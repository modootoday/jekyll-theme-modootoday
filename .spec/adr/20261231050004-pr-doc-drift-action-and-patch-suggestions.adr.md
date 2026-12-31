---
id: adr:modootoday/20261231050004
title: PR doc-drift GitHub Action and automated review checklist
status: active
created: 2026-12-31T05:00:04Z
updated: 2026-12-31T13:15:00Z
rel:
  governs: [lib/modootoday/check/source/doc_drift.rb, script/ci, script/starters/templates, .github/workflows]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261226032502]
---

# PR doc-drift GitHub Action and automated review checklist

## Context

Verified baseline (`main` `89cf6a33`, `v2.20.0`):
- `lib/modootoday/check/source/doc_drift.rb` (`127L`) already emits deterministic `--doc-drift[=MANIFEST]` checks (`{enabled, manifest, missing_paths, unknown_flags, missing_symbols, total_drifts}`), paired with `--freshness` (`lib/modootoday/check/report/freshness.rb`, `115L`) and `--report=json|md|sarif` (`sarif.rb`, `77L`).
- `script/starters/templates/` currently holds **10/12 files** (2 slots left under the `12`-file directory cap).
- `test/starters/workflow_test.rb` (`StarterWorkflowTest`) strictly enforces that Action major versions in starter templates match the theme's `.github/workflows/` pins (e.g., `actions/checkout@v7`, `actions/cache@v5`).

Gap: No turnkey reusable PR workflow exists to post an idempotent, human-reviewable doc-drift checklist comment on pull requests when source code changes.

## Proposed Decision (Draft — v2.21.0 WP4)

1. **Zero-dep PR checklist formatter (`script/ci/doc-drift-comment.mjs`, new, `<= 130L`):**
   - Reads JSON output from `modootoday-check SRC --doc-drift --freshness --report=json` plus an optional newline-delimited list of changed files (`--changed-files`).
   - Emits deterministic Markdown wrapped in a single idempotent HTML marker `<!-- modootoday-doc-drift -->` containing:
     - Missing paths, unknown CLI `--flags`, missing manifest symbols, stale `last_modified_at` pages.
     - Changed source files mapped to candidate docs requiring human review (read-only checklist; **never** auto-commits prose).
   - Properly escapes untrusted file paths/strings for Markdown rendering and rejects symlink/traversal input paths.
2. **Reusable workflow (`.github/workflows/doc-drift-reusable.yml`, new, `<= 110L`):**
   - `on: workflow_call` with inputs (`src`, `manifest`, `freshness_days`, `comment_pr: false`, `upload_sarif: false`).
   - Default least-privilege permissions: `contents: read` (callers explicitly grant `pull-requests: write` only when `comment_pr: true`, and `security-events: write` only when `upload_sarif: true`).
   - Uses pinned Action major versions matching theme CI (`actions/checkout@v7`, `actions/setup-node`, `ruby/setup-ruby@v1`).
   - Updates the single comment matching `<!-- modootoday-doc-drift -->` via GitHub API (never duplicates comments across pushes); skips commenting on forked PRs safely.
3. **Starter template (`script/starters/templates/doc-drift.yml.erb`, new, `<= 70L`, dir `11/12`):**
   - Opt-in template rendered only when configured, leaving `script/starters/templates/` at `11/12` tracked files.
   - Passes `StarterWorkflowTest` Action-version parity checks automatically.
4. **Tests:** Add `test/js/ci/doc-drift-comment.test.js` (`<= 220L`) covering empty/clean drift (exit 0), populated checklist, idempotent marker, Markdown escaping of malicious paths, and symlink rejection.

## Security & Governance Constraints

- Never use `pull_request_target` with untrusted checkout.
- Least-privilege `permissions:` (`contents: read` default); zero auto-commits; zero secret leakage.
- Action versions verified against `test/starters/workflow_test.rb`.

## Verification Plan

- `node --test test/js/ci/doc-drift-comment.test.js`
- `python3 -c "import yaml; yaml.safe_load(open('.github/workflows/doc-drift-reusable.yml'))"`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/starters/workflow_test.rb`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile sh script/ci/fast-gate`

## Status

Draft only. Ready for implementation in `v2.21.0` upon operator approval.
