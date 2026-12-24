---
nav_order: 30
title: Docs MCP bridge
description: Serve theme documentation to coding agents over local stdio JSON-RPC or a stateless Cloudflare Worker MCP endpoint using static llms.txt and search shards.
last_modified_at: 2026-12-24T13:59:07+00:00
---
# Docs MCP bridge

Static GitHub Pages sites have no long-running server process, yet coding agents expect a Model Context Protocol (MCP) endpoint. Reuse the built `llms.txt`, Markdown twins, and Search v2 JSON shards through either the zero-dependency stdio server or a stateless edge bridge.

## 1. Local stdio server

After building `_site`, run the zero-dependency Node server (`script/mcp/docs-mcp.mjs`):

```sh
node script/mcp/docs-mcp.mjs --site _site
```

The server speaks JSON-RPC 2.0 over stdio (`initialize`, `tools/list`, `tools/call`) with zero extra `package.json` dependencies and strict path containment inside `--site`:

- `search_docs`: keyword lookup over `/search.json` and `/<lang>/search.json`, returning matching URLs, titles, and snippets.
- `list_pages`: lists indexed pages with optional language or URL prefix filtering.
- `get_page`: reads the matching Markdown twin or bounded excerpt safely within a byte cap.

## 2. Deployable Cloudflare Worker `/mcp` bridge

For remote agents, copy and deploy the zero-dependency Worker template shipped at `script/mcp/worker-mcp.mjs` with `script/mcp/wrangler.toml.example`:

```sh
cp script/mcp/worker-mcp.mjs worker-mcp.mjs
cp script/mcp/wrangler.toml.example wrangler.toml
# Set SITE_ORIGIN (and optional ALLOWED_ORIGINS) in wrangler.toml
npx wrangler deploy
```

What `worker-mcp.mjs` provides out of the box:

- **Streamable HTTP MCP (`2025-03-26`) on `POST /mcp`**: JSON-RPC 2.0 `initialize`, `notifications/initialized`, `tools/list`, and `tools/call` (`search_docs`, `list_pages`, `get_page`) over published `llms.txt`, Search v2 JSON shards, and Markdown twins.
- **Request guards**: strict HTTP method filtering (`POST`/`OPTIONS` -> `405`), optional `ALLOWED_ORIGINS` allowlist on `POST` (`403`), `Content-Type: application/json` (`415`), `16 KiB` body cap (`413`), and same-origin path containment rejecting `..`, `%2e%2e`, `\`, `\0`, and `//`.
- **Markdown negotiation**: for non-`/mcp` `GET`/`HEAD` requests sending `Accept: text/markdown`, serves the matching `.md` twin with `Content-Type: text/markdown; charset=utf-8`, `Vary: Accept`, and RFC 8288 `Link` discovery headers (`rel="alternate"` and `rel="describedby"` to `/llms.txt`).
- **Fail-closed errors**: returns sanitized errors without leaking stack traces or upstream origin details.

## 3. Compatibility

- Works unchanged with both classic GitHub Pages (`remote_theme`) and Jekyll 4 (`actions`).
- Keeps strict CSP and zero runtime dependencies on the documentation site itself.

See [AI agents](../../guides/agents.md) and [Search](../search.md).
