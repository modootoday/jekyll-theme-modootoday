---
id: adr:modootoday/20261225014505
title: JSON Schema 2020-12 contracts, local dev overlay, docs federation, and snapshots
status: active
created: 2026-12-25T01:45:05Z
updated: 2026-12-25T01:45:05Z
rel:
  governs: [lib/modootoday/schema, script/dev, script/docs, docs/recipes/media, lib/modootoday/check]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261224135004, sot:modootoday/technical-standards, sot:modootoday/governance-and-conventions]
---

# JSON Schema 2020-12 contracts, local dev overlay, docs federation, and snapshots

## Context

Editors and IDE tooling benefit from machine-readable JSON Schema `2020-12` definitions alongside `modootoday-check`, local authors benefit from an opt-in diagnostic overlay during `script/dev/serve.rb` sessions, multi-repository organizations need a deterministic federation manifest unifying separate docs sites, and CI benefits from lightweight snapshot verification helpers beyond raw visual diffs.

## Decision

1. **JSON Schema `2020-12` contracts (`lib/modootoday/schema/`)**:
   - Ship generated/versioned JSON Schema `2020-12` files (`$schema: https://json-schema.org/draft/2020-12/schema`) covering `modootoday` `_config.yml` keys, common page front matter, and `_data/components.yml` (kept in parity with `lib/modootoday/check/` and tested for valid JSON + drift guard).
   - Register `json-schema` (`2020-12`, `experimental`) in `lib/modootoday/schema/standards.yml` and `sot:modootoday/technical-standards`.
2. **Opt-in local dev diagnostic overlay**:
   - Enable only under explicit local flag in `script/dev/serve.rb` (never emitted in `JEKYLL_ENV=production` builds or shipped to consumer sites).
   - Surfaces checker warnings, missing `source_revs`, and asset-budget status cleanly without mutating site markup under production builds or violating strict CSP.
3. **Multi-repo docs federation**:
   - Provide a deterministic federation index manifest format + helper (`docs/recipes/media/multi-repo.*` companion) merging external site `llms.txt` / Search v2 shard metadata into a unified navigation/search recipe (HTTPS-only URLs, strict host allowlist, zero build-time SSRF).
4. **Snapshot verification helpers**:
   - Add deterministic CLI helpers for normalized HTML/manifest/schema output snapshots (stripping volatile timestamps/paths) to catch unintended structural drift in Ruby/JS tests.

## Consequences

Improves IDE autocompletion, local authoring feedback, multi-repo docs discoverability, and regression detection with zero production runtime cost.
