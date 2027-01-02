---
nav_order: 70
title: Multi-protocol API specs
description: Generate static md-components v1 reference docs for OpenAPI 3.1 webhooks and schemas, GraphQL SDL, and AsyncAPI documents using stdlib-only Ruby.
last_modified_at: 2027-01-02T03:19:45+00:00
---
# Multi-protocol API specs

`modootoday-stubs` converts OpenAPI 3.1, GraphQL SDL, and AsyncAPI definitions into deterministic, plugin-free `md-components v1` Markdown pages ready for both Track A (classic GitHub Pages) and Track B (GitHub Pages Actions).

## 1. OpenAPI 3.1/3.2 enhancements

OpenAPI generation (`modootoday-stubs . --openapi=SPEC`) supports:

- **Local `$ref` expansion**: resolves `#/components/...` pointers with cycle detection and bounded depth/node limits (external HTTP or file `$ref` URLs are never fetched).
- **Webhooks**: renders `webhooks:` operations (including OpenAPI 3.2 `QUERY`), parameters, payload schema trees, explicit or generated sample payloads, and streaming `itemSchema` entries. Webhooks-only specs omit the empty `## Endpoints` table.
- **Response examples**: outputs `example` / `examples` entries as fenced JSON blocks.
- **SDK snippets & `openapi_try`**: `--samples` synthesizes URL/query/header/auth placeholders, native Python literals (`True`/`False`/`None`), Ruby `Net::HTTPGenericRequest` for `QUERY`, and realistic request bodies. `--try-it` adds safe header params, `summary`, and auth descriptors (zero secrets) rendered via DOM-only controls with editable write bodies, copy response, and redacted cURL previews.

## 2. OpenAPI breaking-change diff

Compare two OpenAPI 3.x/3.2 specs deterministically in CI:

```sh
modootoday-stubs . --openapi-diff=v1.yml:v2.yml
modootoday-stubs . --openapi-diff=v1.yml:v2.yml --json --check
modootoday-stubs . --openapi-diff=v1.yml:v2.yml --out=api-diff --write
```

Contravariant request rules and covariant response rules (with webhook payloads treated as responses) flag removed operations, new required parameters, incompatible type/format/enum/nullable changes, and newly required auth. `--check` exits `1` when breaking changes or file drift are found.

## 3. GraphQL SDL and AsyncAPI

Preview first, then write or check for drift in CI:

```sh
modootoday-stubs . --spec=graphql:schema.graphql --out=docs/api/graphql
modootoday-stubs . --spec=graphql:schema.graphql --out=docs/api/graphql --write
modootoday-stubs . --spec=asyncapi:asyncapi.yaml --out=docs/api/events --write
modootoday-stubs . --spec=asyncapi:asyncapi.yaml --out=docs/api/events --check
```

| Spec kind | Accepted input | Rendered output |
| --- | --- | --- |
| `graphql` | `.graphql` / `.gql` SDL | `index.md`, `operations.md`, `types.md` (default `graphql-reference`) |
| `asyncapi` | AsyncAPI 2.x/3.x JSON or YAML | `index.md`, `channels.md` (default `asyncapi-reference`) |

Both generators use stdlib-only Ruby (`JSON.parse`, `YAML.safe_load_file`, linear scanning), reject unknown spec kinds and unsafe `--out` paths (`\0`, `\`, leading `/`, `..`), and emit clean `layout: doc` front matter with zero raw HTML.

See [OpenAPI & MCP](mcp-bridge.md) and [CLI reference](../../reference/cli.md).
