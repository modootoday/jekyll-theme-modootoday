---
nav_order: 30
title: Docs MCP bridge
description: Serve theme documentation to coding agents over local stdio JSON-RPC or a stateless Cloudflare Worker MCP endpoint using static llms.txt and search shards.
last_modified_at: 2026-12-24T08:51:46+00:00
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

## 2. Stateless Cloudflare Worker `/mcp` bridge

For remote agents, deploy a thin Worker in front of your published GitHub Pages URL that handles `POST /mcp` by fetching static artifacts already published by the theme:

```js
export default {
  async fetch(request, env) {
    if (request.method !== "POST" || new URL(request.url).pathname !== "/mcp") {
      return new Response("Not Found", { status: 404 });
    }
    const { id, method, params } = await request.json();
    const base = env.DOCS_ORIGIN.replace(/\/$/, "");
    if (method === "initialize") {
      return Response.json({
        jsonrpc: "2.0", id,
        result: { protocolVersion: "2025-03-26", capabilities: { tools: {} }, serverInfo: { name: "docs-mcp", version: "1.0.0" } }
      });
    }
    if (method === "tools/list") {
      return Response.json({
        jsonrpc: "2.0", id,
        result: {
          tools: [
            { name: "search_docs", description: "Search docs shards", inputSchema: { type: "object", properties: { query: { type: "string" }, lang: { type: "string" } }, required: ["query"] } },
            { name: "get_page", description: "Fetch Markdown twin", inputSchema: { type: "object", properties: { path: { type: "string" } }, required: ["path"] } }
          ]
        }
      });
    }
    if (method === "tools/call" && params?.name === "search_docs") {
      const lang = /^[a-z]{2}(-[A-Z]{2})?$/.test(params.arguments?.lang || "") ? `${params.arguments.lang}/` : "";
      const shard = await (await fetch(`${base}/${lang}search.json`)).json();
      const q = String(params.arguments?.query || "").toLowerCase();
      const hits = shard.filter((e) => `${e.title} ${e.text || ""}`.toLowerCase().includes(q)).slice(0, 8);
      return Response.json({ jsonrpc: "2.0", id, result: { content: [{ type: "text", text: JSON.stringify(hits) }] } });
    }
    return Response.json({ jsonrpc: "2.0", id, error: { code: -32601, message: "Method not found" } }, { status: 400 });
  }
};
```

Validate `params.arguments.path` against allowed relative paths before fetching any Markdown twin, enforce byte caps, and cache `search.json` at the edge for fast responses.

## 3. Compatibility

- Works unchanged with both classic GitHub Pages (`remote_theme`) and Jekyll 4 (`actions`).
- Keeps strict CSP and zero runtime dependencies on the documentation site itself.

See [AI agents](../../guides/agents.md) and [Search](../search.md).
