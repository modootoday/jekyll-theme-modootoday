---
id: adr:modootoday/20261227203502
title: "OpenAPI 3.2 QUERY method, itemSchema streaming, and hierarchical tags"
status: active
created: 2026-12-27T20:35:00Z
updated: 2026-12-27T20:45:00Z
rel:
  governs: [lib/modootoday/stubs/openapi, lib/modootoday/schema/standards.yml, .spec/sot/technical-standards.sot.md]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/technical-standards, sot:modootoday/md-components]
---

# OpenAPI 3.2 `QUERY` method, `itemSchema` streaming, and hierarchical tags

## Context

`lib/modootoday/stubs/openapi/parser.rb` (`148L`) and `render.rb` (`148L`) parse OpenAPI 3.0/3.1 specs with 8 HTTP methods and flat tags. OpenAPI 3.2 introduces the `QUERY` HTTP method, streaming media definitions via `itemSchema` (for `text/event-stream`, `application/x-ndjson`, `application/jsonl`, `application/json-seq`), and hierarchical `tags` metadata (`parent`, `kind`, `summary`).

## Decision

1. Add `lib/modootoday/stubs/openapi/v32.rb` (`<= 140L`) so `parser.rb` and `render.rb` stay within the `150L` cap.
2. Extend `METHODS` with `"query"` (parsed and rendered as `QUERY`).
3. Parse `itemSchema` on streaming media types in request bodies and responses and render a deterministic streaming schema block in generated `md-components v1` Markdown pages.
4. Parse optional top-level `tags` entries (`name`, `summary`, `parent`, `kind`, `description`) and render parent-to-child tag breadcrumbs in `index_md` and `group_md` (cycle-safe depth guard).
5. Preserve full backwards compatibility for existing OpenAPI 3.0 and 3.1 fixtures.

## Consequences

- Teams adopting OpenAPI 3.2 can generate static `md-components v1` API docs covering `QUERY`, SSE/NDJSON streams, and nested tag groups without external tools.
