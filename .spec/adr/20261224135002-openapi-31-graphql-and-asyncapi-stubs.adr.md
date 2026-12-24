---
id: adr:modootoday/20261224135002
title: OpenAPI 3.1 schema expansion, GraphQL SDL, and AsyncAPI static Markdown generators
status: active
created: 2026-12-24T13:50:02Z
updated: 2026-12-24T13:50:02Z
rel:
  governs: [lib/modootoday/stubs/openapi, lib/modootoday/stubs, exe/modootoday-stubs]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261223091505, adr:modootoday/20261224084502, sot:modootoday/md-components]
---

# OpenAPI 3.1 schema expansion, GraphQL SDL, and AsyncAPI static Markdown generators

## Context

`lib/modootoday/stubs/openapi/` generates `md-components v1` pages with parameters, request bodies, responses, and multi-language `c: tabs` samples, yet omits OpenAPI 3.1 `webhooks`, local `$ref` schema resolution, and response examples. Teams publishing multi-protocol APIs also need deterministic static Markdown reference pages for GraphQL SDL schemas and AsyncAPI documents without adding third-party gems or runtime plugins.

`lib/modootoday/stubs/` is at 12/12 files, so new protocol generators belong in `lib/modootoday/stubs/specs/`.

## Decision

1. **OpenAPI 3.1 enhancements (`lib/modootoday/stubs/openapi/schema.rb`, `<= 150` lines)**:
   - Resolve local JSON Pointer `$ref` (`#/components/...`) with strict cycle detection and bounded expansion depth/node count (never fetch external HTTP/file `$ref` URLs).
   - Render `webhooks:` alongside `paths:` and include response `examples` / `example` blocks as fenced JSON blocks.
   - Preserve existing `--out` traversal checks (`\0`, `\`, `..`) and keep `render.rb` and `parser.rb` within 150 lines each.
2. **GraphQL SDL and AsyncAPI generators (`lib/modootoday/stubs/specs/{graphql,asyncapi}.rb`, `<= 150` lines each)**:
   - **Stdlib-only Ruby**: parse GraphQL SDL (`type`, `input`, `enum`, `interface`, `union`, `scalar`, `Query`/`Mutation`/`Subscription`, descriptions) with a bounded linear scanner (zero backtracking ReDoS), and load AsyncAPI JSON/YAML safely via `JSON.parse` / `YAML.safe_load_file` (channels, operations, message payloads, bindings summary).
   - Expose via `exe/modootoday-stubs SRC --spec=graphql:PATH|asyncapi:PATH [--out=DIR] [--write|--check]` (preview by default; reject unknown spec kinds and unsafe `--out` paths).
   - Output clean, deterministic `md-components v1` Markdown pages (zero raw HTML, front matter with `layout: doc`, `title`, `description`, `permalink`, passing `modootoday-check`).
3. **Compatibility and hygiene**:
   - Zero changes to existing `--twins`, `--aliases`, `--records`, `--openapi`, or `--cms` CLI flags.
   - Track A and Track B compatible (pure static `.md` files generated before Jekyll build).

## Consequences

Completes multi-protocol static API reference generation (OpenAPI 3.1, GraphQL SDL, AsyncAPI) inside the stdlib-only `modootoday-stubs` CLI with safe bounds against circular references and external `$ref` SSRF.
