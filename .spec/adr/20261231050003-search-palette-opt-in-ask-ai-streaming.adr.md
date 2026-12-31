---
id: adr:modootoday/20261231050003
title: Search palette opt-in Ask AI streaming panel (BYO MCP or Worker endpoint)
status: draft
created: 2026-12-31T05:00:03Z
updated: 2026-12-31T05:00:03Z
rel:
  governs: [assets/js/modootoday/chrome/search.js, assets/js/modootoday/ai/ask.js, lib/modootoday/check/config]
  depends_on: [adr:modootoday/20261219133600]
---

# Search palette opt-in Ask AI streaming panel (BYO MCP or Worker)

## Context

Modern docs platforms (Mintlify Assistant, GitBook AI, Fumadocs + Inkeep) expose conversational Q&A directly inside `Cmd/Ctrl+K`. Keeping strict CSP and zero vendor lock-in requires an opt-in, bring-your-own-endpoint design.

## Proposed Decision (Draft — Deferred to v2.21.0+)

1. Add an opt-in `Ask AI` tab inside the `Cmd/Ctrl+K` palette when `modootoday.search.ask_ai.endpoint` (HTTPS only) is configured.
2. Stream SSE/NDJSON answers from the site owner's Cloudflare Worker or `/mcp` endpoint using `textContent` rendering only (zero `innerHTML`), displaying clickable cited source URLs restricted to same-origin or allowlisted domains.
3. Enforce explicit `connect-src` validation in `modootoday-check` when enabled; default disabled with zero extra bytes on sites that do not opt in.

## Status

Draft only. No implementation code in `v2.20.0`.
