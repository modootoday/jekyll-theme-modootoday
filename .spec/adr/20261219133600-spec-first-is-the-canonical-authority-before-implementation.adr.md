---
id: adr:modootoday/20261219133600
title: Spec-First is the canonical authority before implementation
status: active
created: 2026-12-19T13:36:00Z
updated: 2026-12-21T16:35:13Z
rel:
  governs: [.spec, AGENTS.md, CONTRIBUTING.md, test/project/spec_ids_test.rb]
  depends_on: [sot:modootoday/md-components]
---

# Spec-First is the canonical authority before implementation

## Context

This repository maintains a public gem API, strict CSP rules, 23 language catalogs (plus `languages.yml` and `glossary.yml`), 55 layouts, 93 checker rules, and 13 starter repositories. When implementation moves ahead of `.spec/`, decisions drift into commit messages or chat logs, public-surface rules erode, and automated checks lose their contract.

## Decision

- `.spec/` (`sot`, `adr`, `plan`, `research`, `audit`) is the highest-priority canonical source of truth in this repository.
- No public layout, structured-data contract, checker rule, asset byte cap, stub generator behavior, or config key changes before its governing ADR and plan are committed under `.spec/` and pass both `specfold check` and `specfold guard public-surface`.
- ADRs describing upcoming work start as `status: draft`. When implementation reveals a mismatch against a `draft` ADR, update the ADR first (in a preceding spec PR or as the first commit of the implementing PR) before changing code. Promote an ADR from `draft` to `active` when the implementing PR lands.
- `sot:modootoday/md-components` (`md-components v1`) stays unchanged throughout 1.x. Breaking markup or default-output changes wait for a major version and an explicit ADR.
- Every spec ID cited outside `.spec/` must resolve to a committed `.spec/` document (`test/project/spec_ids_test.rb`). Local-only scratch notes never substitute for committed specs.

## Consequences

Contributors and coding agents start every work package by reading its governing `.spec/` files. Small extra cost up front prevents silent contract drift across the gem, docs site, checker CLI, and starter repositories.
