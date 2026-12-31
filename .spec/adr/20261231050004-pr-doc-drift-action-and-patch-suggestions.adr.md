---
id: adr:modootoday/20261231050004
title: PR doc-drift GitHub Action and automated review checklist
status: draft
created: 2026-12-31T05:00:04Z
updated: 2026-12-31T05:00:04Z
rel:
  governs: [script/starters/templates, lib/modootoday/check]
  depends_on: [adr:modootoday/20261219133600]
---

# PR doc-drift GitHub Action and automated review checklist

## Context

Mintlify Autopilot automatically flags stale documentation whenever code changes. This theme already provides `--doc-drift` and `--freshness` checks locally, but lacks a turnkey PR workflow template that surfaces actionable checklists directly on pull requests.

## Proposed Decision (Draft — Deferred to v2.21.0+)

1. Ship an opt-in reusable workflow template (`.github/workflows/doc-drift.yml` / starter template) running `modootoday-check --doc-drift --json` on PR diffs.
2. Post or update a single idempotent PR comment listing changed source files, linked doc pages needing review, and missing translation/stamp updates (read-only permissions by default; opt-in `pull-requests: write`).
3. Never auto-commit prose without human review; emit machine-readable SARIF/JSON annotations for CI dashboards.

## Status

Draft only. No implementation code in `v2.20.0`.
