---
id: adr:modootoday/20261217032314
title: Release prep fails without an Upgrade row for the new minor version
status: active
created: 2026-12-17T03:23:14Z
updated: 2026-12-17T03:23:14Z
rel:
  governs: [script/release/upgrade.rb, script/release-prep]
---

# Release prep fails without an Upgrade row for the new minor version

## Context

The Upgrade guide's table and its "What each one adds" list stopped at 1.7 while five more minor releases shipped and every install pin on the site said 1.12 (audit D1). Release prep rewrote the pins, the changelog and the docs release list, but nothing looked at the Upgrade guide.

## Decision

- `script/release-prep X.Y.Z` stops before it writes anything when `docs/guides/upgrade.md`, `upgrade.ko.md` or `upgrade.ja.md` has no table row whose "To" cell is the release's minor version `X.Y`.
- A patch release passes when its minor already has a row; the row is written by hand with the release's notes, so the check only asks that it exists.
- `script/release/upgrade.rb` holds the check; `test/release/release_prep_test.rb` covers it.

## Consequences

- A release that adds no row cannot be prepared; the fix is the row, in the three languages together.
- The row can land before the release (as the 1.13 row did, marked "once it is released"), so the check never blocks the release commit itself.
