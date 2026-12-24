---
nav_order: 70
title: Multi-protocol API specs
description: Generate static md-components v1 reference docs for OpenAPI 3.1 webhooks and schemas, GraphQL SDL, and AsyncAPI documents using stdlib-only Ruby.
last_modified_at: 2026-12-24T13:55:26+00:00
---
# Multi-protocol API specs

`modootoday-stubs` converts OpenAPI 3.1, GraphQL SDL, and AsyncAPI definitions into deterministic, plugin-free `md-components v1` Markdown pages ready for both Track A (classic GitHub Pages) and Track B (GitHub Pages Actions).

## 1. OpenAPI 3.1 enhancements

OpenAPI generation (`modootoday-stubs . --openapi=SPEC`) supports:

- **Local `$ref` expansion**: resolves `#/components/...` pointers with cycle detection and bounded depth/node limits (external HTTP or file `$ref` URLs are never fetched).
- **Webhooks**: renders `webhooks:` operations alongside `paths:`.
- **Response examples**: outputs `example` / `examples` entries as fenced JSON blocks.

## 2. GraphQL SDL and AsyncAPI

Preview first, then write or check for drift in CI:

```sh
modootoday-stubs . --spec=graphql:schema.graphql --out=docs/api/graphql
modootoday-stubs . --spec=graphql:schema.graphql --out=docs/api/graphql --write
modootoday-stubs . --spec=asyncapi:asyncapi.yaml --out=docs/api/events --write
modootoday-stubs . --spec=asyncapi:asyncapi.yaml --out=docs/api/events --check
```

| Spec kind | Accepted input | Rendered output |
| --- | --- | --- |
| `graphql` | `.graphql` / `.gql` SDL | `Query`, `Mutation`, `Subscription`, object/input/enum/interface/union/scalar types and descriptions |
| `asyncapi` | AsyncAPI 2.x/3.x JSON or YAML | Channels, operations, message payloads, and bindings summary |

Both generators use stdlib-only Ruby (`JSON.parse`, `YAML.safe_load_file`, linear scanning), reject unknown spec kinds and unsafe `--out` paths (`\0`, `\`, leading `/`, `..`), and emit clean `layout: doc` front matter with zero raw HTML.

See [OpenAPI & MCP](mcp-bridge.md) and [CLI reference](../../reference/cli.md).
