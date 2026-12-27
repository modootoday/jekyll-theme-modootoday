---
nav_order: 30
title: Docs MCP bridge
description: Serve theme documentation to coding agents over local stdio JSON-RPC or a stateless Cloudflare Worker MCP endpoint using static llms.txt and search shards.
last_modified_at: 2026-12-27T09:26:18+00:00
---
# Docs MCP bridge

Static GitHub Pages sites have no long-running server process, yet coding agents expect a Model Context Protocol (MCP) endpoint. Reuse the built `llms.txt`, Markdown twins, and Search v2 JSON shards through either the zero-dependency stdio server or a stateless edge bridge.

## 1. Local stdio server

After building `_site`, run the zero-dependency Node server (`script/mcp/docs-mcp.mjs`):

```sh
node script/mcp/docs-mcp.mjs --site _site
```

The server speaks JSON-RPC 2.0 over stdio (`initialize`, `tools/list`, `tools/call`, `resources/list`, `resources/read`, `prompts/list`, `prompts/get`) with zero extra `package.json` dependencies, UTF-8 byte-boundary truncation, and strict path containment inside `--site`:

- Tools: `search_docs` (keyword lookup over `/search.json` and `/<lang>/search.json`), `list_pages` (indexed pages with optional language or prefix filter), `get_page` (Markdown twin or bounded excerpt), `get_outline` (heading outline), `search_by_tag` (tag-filtered lookup), and `get_api_endpoint` (API reference lookup).
- Resources and prompts: read-only `resources/*` (`llms.txt`, `llms-full.txt`, and Markdown twins with same-origin containment and byte caps), Skills over MCP (`skills/list` and `skill://<name>` via `script/mcp/lib/skills.mjs`, reading `.well-known/agent-skills/index.json` and optional `SKILL.md` with strict path containment and UTF-8 byte caps), and deterministic `prompts/*` templates with validated string arguments.

## 2. Deployable edge `/mcp` bridge and adapters

Copy and deploy the zero-dependency Cloudflare Worker template shipped at `script/mcp/worker-mcp.mjs` with `script/mcp/wrangler.toml.example` (shared protocol helpers live in `script/mcp/lib/`):

```sh
cp script/mcp/worker-mcp.mjs worker-mcp.mjs
cp script/mcp/wrangler.toml.example wrangler.toml
# Set SITE_ORIGIN (and optional ALLOWED_ORIGINS) in wrangler.toml
npx wrangler deploy
```

Thin adapters reusing the same Streamable HTTP handler and request guards are also provided for Deno Deploy (`script/mcp/deno-mcp.mjs`) and Vercel Edge (`script/mcp/vercel-mcp.mjs`).

What the shared edge handler provides out of the box:

- **Streamable HTTP MCP (`2026-07-28`, fallback `2025-03-26`) on `POST /mcp`**: stateless core with `server/discover` capability discovery, `MCP-Protocol-Version` header negotiation (no prior `initialize` required for stateless requests), JSON-RPC 2.0 `initialize`, `notifications/initialized`, `tools/list`, `tools/call` (`search_docs`, `list_pages`, `get_page`, `get_outline`, `search_by_tag`, `get_api_endpoint`), `resources/list`, `resources/read` (including `skill://<name>`), SEP-2640 `skills/list` and `skills/get` (`params: { name }`, validated by `isValidSkillName`), `prompts/list`, and `prompts/get` over published `llms.txt`, Search v2 JSON shards, Markdown twins, and `.well-known/agent-skills/index.json`.
- **UTF-8 safe truncation**: decodes payloads with UTF-8 `TextDecoder` and truncates strictly on UTF-8 byte boundaries (`<= MAX_PAGE_BYTES`) without splitting multi-byte CJK, Hangul, or emoji characters.
- **Request guards**: strict HTTP method filtering (`POST`/`OPTIONS` -> `405`), optional `ALLOWED_ORIGINS` allowlist on `POST` (`403`, never reflecting disallowed origins), `Content-Type: application/json` (`415`), `16 KiB` body cap (`413`), and same-origin path containment rejecting `..`, `%2e%2e`, `\`, `\0`, and `//`.
- **Markdown negotiation**: for non-`/mcp` `GET`/`HEAD` requests sending `Accept: text/markdown`, serves the matching `.md` twin with `Content-Type: text/markdown; charset=utf-8`, `Vary: Accept`, and RFC 8288 `Link` discovery headers (`rel="alternate"` and `rel="describedby"` to `/llms.txt`).
- **Fail-closed errors**: returns sanitized errors without leaking stack traces or upstream origin details.

## 3. Declarative WebMCP forms

When `modootoday.webmcp: true` is set, the theme registers `search_site` using dual-binding (`document.modelContext ?? navigator.modelContext`, plus optional `waitForToolsUntil`; `search.js` lazy-import guard widened) and adds opt-in declarative `toolname` and `tooldescription` attributes beyond header search (`search_site`):

- List filter (`src/components/data/filter/template.html`): `filter_items`.
- Subscribe form (`src/components/showcase/subscribe/template.html`): `subscribe_updates`.
- API playground form: `api_request`.

When `modootoday.webmcp` is unset or `false`, none of these attributes are emitted.

## 4. Compatibility

- Works unchanged with both classic GitHub Pages (`remote_theme`) and Jekyll 4 (`actions`).
- Keeps strict CSP and zero runtime dependencies on the documentation site itself.

See [AI agents](../../guides/agents.md) and [Search](../search.md).
