---
id: adr:modootoday/20261219144503
title: Opt-in NLWeb Schema Feeds and Schema.org v30 alignment
status: active
created: 2026-12-19T14:45:00Z
updated: 2026-12-20T00:05:00Z
rel:
  governs: [_layouts, _includes/modootoday/jsonld, lib/modootoday/check, docs/guides]
  depends_on: [adr:modootoday/20261217005009, adr:modootoday/20261219133600, adr:modootoday/20261219133601]
  evidence: [research:modootoday/20261219144500]
---

# Opt-in NLWeb Schema Feeds and Schema.org v30 alignment

## Context

NLWeb's dynamic query endpoints (`/ask`, `/mcp`) require a server or Worker runtime and cannot run on raw GitHub Pages. However, the NLWeb Schema Feeds specification (`SCHEMA_SPEC.md` v0.1, Jan 2026) defines a pure static discovery format: a `Schemamap:` line in `robots.txt`, a `/schemamap.xml` index, and JSON Lines (`.jsonl`) feeds holding one Schema.org JSON-LD object per line.

Separately, Schema.org v30.0 (2026-03-19) and v30.1 (2026-09-16) reclassified `Quantity` from `Intangible -> Thing` to `DataType`, dropping inherited `Thing` properties on `Distance`, `Duration`, `Energy`, and `Mass`. Google also retired `FAQPage` rich results across May-August 2026.

## Decision

- **Opt-in NLWeb Schema Feeds (Liquid-only, zero Ruby plugins)**:
  - Add `layout: schemamap` (`/schemamap.xml`) emitting the sitemap namespace with `xmlns:sf="http://schema.org/schemas/schemafeed/"` and `<sf:contentType>structuredData/schema.org</sf:contentType>`.
  - Add `layout: schema-feed` (`/feeds/<name>.jsonl`) emitting one valid Schema.org JSON-LD object per line with `@context`, `@type`, `@id`, and `url` (skipping `noindex` and status pages).
  - Add optional `schemamap:` key in `layout: robots` emitting `Schemamap: <absolute-url>`.
  - Validate `schemamap` and `schema-feed` outputs in `modootoday-check` (valid JSON per line, required keys, absolute `https` URLs). Document GitHub Pages `.jsonl` `Content-Type` behavior once observed and document dynamic NLWeb `/ask` and `/mcp` endpoints strictly as external Worker/AutoRAG sidecars.
- **Schema.org v30.0/v30.1 and Google 2025-2026 alignment**:
  - Ensure theme JSON-LD includes and `modootoday-check` never emit or expect deprecated `Thing` properties (`name`, `description`, `url`, `identifier`) on `Quantity` DataType subclasses (`Distance`, `Duration`, `Energy`, `Mass`).
  - Update structured-data guides (`en`, `ko`, `ja`) to state clearly that Google retired `FAQPage` rich results in 2026 (while keeping opt-in `FAQPage` JSON-LD valid for non-Google consumers) and that 7 types retired in June 2025 no longer produce Google rich results.

## Consequences

Static sites can opt into machine-readable Schema.org bulk feeds compatible with NLWeb crawlers without adding a backend, and theme JSON-LD stays accurate against Schema.org v30.1 and current Google Search guidance. Sites that do not add `schemamap` or `schema-feed` stubs see no output change.
