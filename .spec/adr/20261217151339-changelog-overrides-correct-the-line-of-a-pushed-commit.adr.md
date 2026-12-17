---
id: adr:modootoday/20261217151339
title: Changelog overrides correct the line of a pushed commit
status: active
created: 2026-12-17T15:13:39Z
updated: 2026-12-17T17:00:00Z
rel:
  governs: [script/release/overrides.rb, .changelog-overrides.yml, script/release-prep]
---

# Changelog overrides correct the line of a pushed commit

## Context

The [Unreleased] section is rendered from commit messages (adr:modootoday/20261109225758), and a pushed commit cannot be amended without a force push. A line that turns out wrong, or a fix to a change that was never released, stayed in the CHANGELOG for good: users would read about bugs they never saw and about intermediate states that later commits replaced.

## Decision

- A committed file at the repository root, `.changelog-overrides.yml`, lists entries. Each names one commit by `subject:` (its subject line, exact) and `date:` (its ISO author date, `git log --format=%aI`, compared as an instant), and has `why:` (required, one sentence) and `line:`: `none` drops the commit's line and its `Visual:` footers, any other text replaces the line as a `Changelog:` footer would. Optional `refs:` (a spec id or a list) replaces the `Refs:` footers and `visual:` (text or `none`) the `Visual:` footers.
- Subject and author date, not the sha: pull requests land with `gh pr merge --rebase`, which writes every commit again with a new committer and parent, so a branch's shas never reach `main`, and keys written on a branch would point at nothing there. A rebase keeps the author, the author date and the message. `git patch-id --stable` was the other candidate: it also survives a rebase, but it changes when a conflict is resolved on the way, is the same for two commits with the same diff, does not exist for an empty commit, and cannot be read in the file or checked by eye. Neither the subject nor the date alone is unique (several commits share a second, and some subjects repeat), the pair is unique in practice, and the check fails when it is not.
- An entry matches among the commits since the last release tag (git-cliff's `previous` release to `HEAD`). No match, more than one match, two entries for one commit, a commit `cliff.toml` skips, an entry without `why:` or `line:`, a date that is not ISO 8601 with its offset (a local time would match differently on each machine), an empty or null `refs:` or `visual:`, or an unknown key fails the render, and so `--check`, with the entry's subject and date in the message: a typo never passes silently.
- `script/release/changelog.rb` asks git-cliff for its JSON context, applies the file (`script/release/overrides.rb`) and renders from that context, so `script/changelog`, `--check` and `script/release-prep` read the same text. No other release tool reads commit shas from a committed file: `script/commit-check` and `script/release-prep` take shas from git at run time only.
- Use it for the release in progress: a fix to a change made since the last release is `none`, and the final behaviour goes into the original change's line. Once released, the entries match nothing, so `script/release-prep` empties the list (keeping the comments) in the release commit.

## Consequences

The CHANGELOG reads as the release's story rather than its commit history. The commit messages stay as they are; the file says why each line differs from its message. Rewording a pushed commit's subject (by force push or a squash) makes its entry fail until the entry follows.
