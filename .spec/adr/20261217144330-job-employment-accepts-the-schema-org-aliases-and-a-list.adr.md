---
id: adr:modootoday/20261217144330
title: Job employment accepts the schema.org aliases and a list
status: active
created: 2026-12-17T14:43:30Z
updated: 2026-12-17T17:00:00Z
rel:
  governs: [_includes/modootoday/lookup/employment.html]
---

# Job employment accepts the schema.org aliases and a list

## Context

The job layout printed `employment:` as a localized label for the schema.org employmentType values and took `contract` and `internship` as aliases, but the JSON-LD upcased the raw value (`CONTRACT`, not Google's `CONTRACTOR`) and the checker rejected the aliases and lists, which Google accepts.

## Decision

- One lookup, `modootoday/lookup/employment.html`, normalizes a value (trimmed, case, spaces and `_` ignored; `contract` → contractor, `internship` → intern) for the facts row and the JSON-LD.
- The JSON-LD writes the schema.org value (`CONTRACTOR`, `INTERN`); a list becomes an array, one value a string. An unknown value is upcased as before.
- The facts row prints each label, joined with ", "; an unknown value prints as written, escaped.
- `modootoday-check` accepts the same forms: one value or a list of the eight values and the two aliases.
- An empty list prints no facts row and no `employmentType`; the checker reports it.

## Consequences

Job pages with `contract` or `internship` now send Google's values. Lists work everywhere.
