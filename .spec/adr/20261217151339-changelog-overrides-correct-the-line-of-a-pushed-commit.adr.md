---
id: adr:modootoday/20261217151339
title: Changelog overrides correct the line of a pushed commit
status: active
created: 2026-12-17T15:13:39Z
updated: 2026-12-17T15:13:39Z
rel:
  governs: [script/release/overrides.rb, .changelog-overrides.yml]
---

# Changelog overrides correct the line of a pushed commit

## Context

The [Unreleased] section is rendered from commit messages (adr:modootoday/20261109225758), and a pushed commit cannot be amended without a force push. A line that turns out wrong, or a fix to a change that was never released, stayed in the CHANGELOG for good: users would read about bugs they never saw and about intermediate states that later commits replaced.

## Decision

- A committed file at the repository root, `.changelog-overrides.yml`, maps a commit sha (7 to 40 hex digits) to `why:` (required, one sentence) and `line:`: `none` drops the commit's line and its `Visual:` footers, any other text replaces the line as a `Changelog:` footer would. Optional `refs:` (a spec id or a list) replaces the `Refs:` footers and `visual:` (text or `none`) the `Visual:` footers.
- `script/release/changelog.rb` asks git-cliff for its JSON context, applies the file (`script/release/overrides.rb`) and renders from that context, so `script/changelog`, `--check` and `script/release-prep` read the same text.
- A key that is not a commit in the clone, an entry without `why:` or `line:`, or an unknown key fails the render, and so `--check`: a typo never passes silently.
- Use it for the release in progress: a fix to a change made since the last release is `none`, and the final behaviour goes into the original change's line. A released entry is never regenerated, so entries for released commits have no effect and are removed at release time.

## Consequences

The CHANGELOG reads as the release's story rather than its commit history. The commit messages stay as they are; the file says why each line differs from its message.
