---
nav_order: 90
title: AI search and API playground
description: Configure the opt-in BYO Ask-AI facade with build-time search chunks and explore OpenAPI or GraphQL endpoints with the session-only API playground v2.
last_modified_at: 2026-12-25T02:19:16+00:00
---
# AI search and API playground

Both capabilities stay off by default with zero runtime bytes, zero cookies, zero tracking scripts, and zero outbound network calls until the reader submits a query or request.

## 1. Opt-in BYO Ask-AI facade

Connect a reader-initiated Q&A interface to your own HTTPS backend without bundling paid AI services or vendor keys:

```yaml
modootoday:
  ai_search:
    endpoint: "https://ai.example.org/ask"
    max_chunks: 6
    model: "your-model-name"
```

- `modootoday-check` validates `modootoday.ai_search` (disabled by default; requires an `https://` `endpoint` with valid host and no embedded userinfo or control chars; validates `max_chunks` and `model`).
- `_layouts/search-chunks.html` emits a deterministic build-time JSON chunk index (`title`, `url`, `heading`, `snippet`, `lang`) using safe Liquid escaping and zero JavaScript.
- `assets/js/modootoday/ai/ask.js` loads only on click/submit, validates citation URLs (same-origin or `https://` only), renders strictly via DOM text nodes (zero `innerHTML`), and stays strict CSP and Trusted Types clean. Add only your `endpoint` origin to `connect-src`.

## 2. API playground v2

Enhanced interactive API modules under `assets/js/modootoday/api/` extend generated OpenAPI and GraphQL reference pages:

- **Collapsible JSON tree viewer**: DOM-only rendering (zero `innerHTML`) showing response status, headers, and request duration under strict HTTPS and streaming byte-cap guards.
- **Session-only auth**: optional Bearer or API-Key credentials stay strictly in memory or `sessionStorage` and clear on toggle or unload (never written to `localStorage`).
- **Expanded request samples**: `lib/modootoday/stubs/openapi/` generates **Go**, **Ruby**, and **HTTPie** `c: tabs` samples alongside cURL, JavaScript, and Python.
- **GraphQL query try-it**: `assets/js/modootoday/api/graphql-try.js` sends HTTPS-only `POST` JSON (`query` and `variables`) with streaming byte caps and reuses the DOM-only JSON tree viewer.

See [CSP](../csp.md), [Configuration](../../guides/configuration.md), and [Multi-protocol API specs](api-specs.md).
