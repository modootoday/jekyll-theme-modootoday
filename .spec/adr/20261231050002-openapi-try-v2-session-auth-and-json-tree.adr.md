---
id: adr:modootoday/20261231050002
title: OpenAPI openapi-try v2 with session-only auth and collapsible JSON tree
status: draft
created: 2026-12-31T05:00:02Z
updated: 2026-12-31T05:00:02Z
rel:
  governs: [assets/js/modootoday/content/openapi-try.js, assets/js/modootoday/api/json-tree.js, lib/modootoday/stubs/openapi]
  depends_on: [adr:modootoday/20261219133600]
---

# OpenAPI `openapi-try` v2 with session-only auth and collapsible JSON tree

## Context

`fumadocs-openapi` and Mintlify deliver live API request testing with auth selectors, response latency, and recursive schema explorers. Our theme already generates static OpenAPI 3.x/3.2 pages and an opt-in `openapi-try` click-to-run facade.

## Proposed Decision (Draft — Deferred to v2.21.0+)

1. Add ephemeral, in-memory-only auth headers (`Bearer`, `API Key` header/query) that are never persisted to `localStorage`, `sessionStorage`, or URL history.
2. Render responses using the existing strict-CSP `json-tree.js` module with status pill, elapsed ms, response size, and safe copy button.
3. Support collapsible recursive JSON Schema definitions (`$ref` cycle guard, bounded depth) emitted statically at build time by `modootoday-stubs --openapi`.

## Status

Draft only. No implementation code in `v2.20.0`.
