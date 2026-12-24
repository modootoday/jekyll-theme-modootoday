---
id: adr:modootoday/20261224135001
title: Deployable zero-dependency Cloudflare Worker for Streamable HTTP MCP and Markdown negotiation
status: active
created: 2026-12-24T13:50:01Z
updated: 2026-12-24T13:50:01Z
rel:
  governs: [script/mcp, docs/recipes/standards]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261224084502, sot:modootoday/technical-standards]
---

# Deployable zero-dependency Cloudflare Worker for Streamable HTTP MCP and Markdown negotiation

## Context

`script/mcp/docs-mcp.mjs` (`adr:modootoday/20261224084502`) serves local stdio MCP over built site files, while `docs/recipes/standards/mcp-bridge.md` documents the edge concept without a ready-to-deploy Worker artifact. Sites wanting remote Streamable HTTP MCP access (`2025-03-26`), `Accept: text/markdown` twin negotiation, and RFC 8288 `Link` discovery headers on GitHub Pages need a single copyable, zero-dependency edge template.

`script/mcp/` currently holds 1/12 files (`docs-mcp.mjs`), leaving ample headroom for both the Worker template and its example Wrangler config.

## Decision

1. **Worker template (`script/mcp/worker-mcp.mjs`, `<= 150` lines)**:
   - Zero external dependencies; standard Web Fetch API only (`export default { fetch(request, env) }`).
   - Implements Streamable HTTP MCP JSON-RPC 2.0 (`2025-03-26`) on `/mcp` for `initialize`, `notifications/initialized`, `tools/list`, and `tools/call` (`search_docs`, `list_pages`, `get_page`) reading published static `llms.txt`, Search v2 JSON shards, and Markdown twins from `env.SITE_ORIGIN`.
   - Enforces strict request guards: allowed HTTP methods (`POST`, `OPTIONS`, `GET` for static proxy only), `Origin` allowlist check when `env.ALLOWED_ORIGINS` is configured (rejecting untrusted cross-origin `POST`), `Content-Type: application/json`, maximum request body byte cap, and strict same-origin path containment (rejecting `..`, `\`, `\0`, scheme-relative `//`, and encoded traversal).
   - For non-`/mcp` `GET`/`HEAD` requests with `Accept: text/markdown` (excluding static assets and existing `.md` paths), transparently fetches the corresponding `/<page>/index.md` twin, emits `Content-Type: text/markdown; charset=utf-8` and `Vary: Accept`, and attaches RFC 8288 `Link` discovery headers (`rel="alternate"; type="text/markdown"`, `rel="describedby"; type="text/plain"` to `/llms.txt`).
   - Fails closed on upstream errors without leaking stack traces or internal origin details.
2. **Wrangler config template (`script/mcp/wrangler.toml.example`)**:
   - Declares placeholder `name`, `main = "worker-mcp.mjs"`, `compatibility_date`, `[vars]` (`SITE_ORIGIN = "https://example.com"`, `ALLOWED_ORIGINS`), and zero real account IDs, emails, or secrets.
3. **Unit tests and docs**:
   - Test with Node's native `Request`/`Response` and mocked `fetch` covering JSON-RPC `2025-03-26` methods, Origin rejection, body-size cap, path traversal rejection, `Accept: text/markdown` rewrite, `Vary: Accept`, and `Link` headers.
   - Link the template from `docs/recipes/standards/mcp-bridge.{md,ko.md,ja.md}`.

## Consequences

Operators deploy a hardened remote MCP endpoint and Markdown content negotiation in front of any static GitHub Pages site without runtime servers, npm dependencies, or theme core bloat.
