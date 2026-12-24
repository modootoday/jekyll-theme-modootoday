---
id: adr:modootoday/20261224084502
title: OpenAPI multi-language samples, opt-in try-it facade, and Docs MCP bridge
status: active
created: 2026-12-24T08:45:02Z
updated: 2026-12-24T08:45:02Z
rel:
  governs: [lib/modootoday/stubs/openapi, assets/js/modootoday/content, _includes/modootoday/assets/registry.html, script, docs/recipes/standards, lib/modootoday/schema/standards.yml]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261223091505, adr:modootoday/20261219133603, sot:modootoday/technical-standards, sot:modootoday/md-components]
---

# OpenAPI multi-language samples, opt-in try-it facade, and Docs MCP bridge

## Context

`lib/modootoday/stubs/openapi/render.rb` (127/150 lines) emits clean `md-components v1` endpoint tables and request schemas, but lacks copyable multi-language request examples (`cURL`, `JavaScript`, `Python`) and an opt-in interactive tester. In parallel, coding agents increasingly connect to documentation through the Model Context Protocol (MCP), while static sites have no built-in MCP server process on GitHub Pages.

`script/` is at 12/12 files (`script/mcp/` avoids expanding it), and `assets/js/modootoday/content/` has 3/12 files (room for `openapi-try.js`).

## Decision

1. **Multi-language OpenAPI request samples (`lib/modootoday/stubs/openapi/samples.rb`, `<= 150` lines)**:
   - Keep `lib/modootoday/stubs/openapi/render.rb` within 150 lines by placing sample rendering in `samples.rb`.
   - Emit deterministic `c: tabs` blocks (`cURL`, `JavaScript`, `Python`) per operation using `md-components v1` syntax (zero raw HTML, zero inline scripts), gated behind an opt-in `--samples` flag or default-on only for newly generated OpenAPI stubs without altering existing non-OpenAPI docs.
   - Escape shell/JSON/Python string literals cleanly and preserve existing `--out` traversal checks (`\0`, `\`, `..`).
2. **Opt-in click-to-run `openapi-try` facade (`assets/js/modootoday/content/openapi-try.js`, `<= 150` lines)**:
   - Strict CSP Level 3 and Trusted Types clean (zero `innerHTML`, zero inline handlers/styles, `textContent` only).
   - Zero network requests on page load; sends a request only when the reader clicks Run.
   - HTTPS-only target URL enforcement (reject non-`https://`, embedded userinfo, or control characters; optional same-origin check via data attribute), explicit status/header/body size cap, and `AbortController` timeout.
   - Register a row and explicit gzip cap (`measured * 1.1`, rounded up to 128 B) in `_includes/modootoday/assets/registry.html`; load only on pages containing the facade hook.
3. **Zero-dependency stdio Docs MCP server (`script/mcp/docs-mcp.mjs`, `<= 150` lines)**:
   - Pure Node stdlib (`node:fs`, `node:path`, `node:readline`) JSON-RPC 2.0 over stdio (`initialize`, `tools/list`, `tools/call`), zero new `package.json` dependencies.
   - Reads built site `llms.txt` and Search v2 JSON shards (`/search.json` and `/<lang>/search.json`) strictly contained inside `--site` (rejecting path traversal, null bytes, and symlinks outside root).
   - Exposes three read-only tools: `search_docs` (keyword search returning URL, title, snippet), `list_pages` (optional language/prefix filter), and `get_page` (reads matching Markdown twin or text snippet safely within byte cap).
4. **Cloudflare Worker `/mcp` edge recipe and standards sync**:
   - Document a stateless remote `/mcp` bridge recipe under `docs/recipes/standards/mcp-bridge.{md,ko.md,ja.md}` (reusing static `llms.txt`, twins, and Search v2 shards published on GitHub Pages).
   - Register `mcp` (Model Context Protocol, `status: experimental`) in both `lib/modootoday/schema/standards.yml` and `sot:modootoday/technical-standards` when implementing Stage 1 (`test/project/spec_ids_test.rb`).

## Consequences

Upgrades OpenAPI static reference pages with multi-language examples and a safe interactive facade, and enables both local stdio and edge-hosted MCP access to any theme site without adding runtime dependencies or servers to GitHub Pages.
