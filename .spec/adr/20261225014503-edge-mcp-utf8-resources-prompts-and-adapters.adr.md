---
id: adr:modootoday/20261225014503
title: Edge MCP UTF-8 hardening, resources, prompts, and multi-runtime adapters
status: active
created: 2026-12-25T01:45:03Z
updated: 2026-12-25T01:45:03Z
rel:
  governs: [script/mcp, docs/recipes/standards]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261224084502, adr:modootoday/20261224135001, sot:modootoday/technical-standards]
---

# Edge MCP UTF-8 hardening, resources, prompts, and multi-runtime adapters

## Context

`script/mcp/worker-mcp.mjs` (`adr:modootoday/20261224135001`) delivered a zero-dependency Cloudflare Worker implementing Streamable HTTP MCP `tools/*` and `Accept: text/markdown` negotiation. Multilingual docs (`ko`, `ja`, `zh-CN`, `zh-TW`, `ar`, etc.) need guaranteed UTF-8 byte-boundary handling when reading/truncating bodies, richer MCP `resources/*` and `prompts/*` capabilities, and portable entry adapters for other edge runtimes without duplicating core protocol logic.

## Decision

1. **UTF-8 safe handling**: decode response bodies with `TextDecoder("utf-8", { fatal: false })` and truncate payloads on Unicode code-point / UTF-8 byte boundaries (never splitting multi-byte sequences or emitting replacement characters) in both `script/mcp/docs-mcp.mjs` and `script/mcp/worker-mcp.mjs`.
2. **MCP `resources` and `prompts` capabilities**:
   - Advertise `resources` (`resources/list`, `resources/read`) exposing `llms.txt`, `llms-full.txt`, and Markdown twin URIs with strict same-origin containment and byte caps.
   - Advertise `prompts` (`prompts/list`, `prompts/get`) providing deterministic read-only templates (for example summarize-page, cite-sources, explain-api-endpoint) with validated string arguments and zero arbitrary execution.
3. **Portable edge adapters (`script/mcp/`)**:
   - Keep protocol logic inside shared zero-dep ESM helpers (`<= 150` lines/file, `script/mcp/` well under `12` files).
   - Provide thin adapters/examples for Netlify Edge Functions, Vercel Edge Middleware, and Deno Deploy (preserving strict method, `Origin`, `Content-Type`, body-size, and path-traversal guards across every runtime).
4. **Verification**: Node unit tests covering multi-byte CJK/RTL truncation, `resources/list` + `resources/read` traversal rejection, `prompts/list` + `prompts/get`, and adapter request/response normalization.

## Consequences

Makes MCP docs serving reliably multilingual, exposes standard MCP resources and prompts, and runs identically across Cloudflare Workers, Netlify Edge, Vercel Edge, and Deno Deploy with zero runtime dependencies.
