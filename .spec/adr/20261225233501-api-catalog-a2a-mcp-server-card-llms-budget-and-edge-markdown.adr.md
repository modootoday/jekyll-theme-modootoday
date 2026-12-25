---
id: adr:modootoday/20261225233501
title: RFC 9727 api-catalog, A2A agent-card, MCP server-card, llms budget, Pages hidden-files guard, and edge markdown negotiation
status: active
created: 2026-12-25T23:36:41Z
updated: 2026-12-25T23:50:00Z
rel:
  governs: [_layouts/api-catalog.html, _layouts/agent-card.html, lib/modootoday/check, script/edge]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/technical-standards, adr:modootoday/20261225185501]
---

# RFC 9727 api-catalog, A2A agent-card, MCP server-card, llms budget, Pages hidden-files guard, and edge markdown negotiation

## Context

In `v2.8.1`, the theme publishes `/.well-known/mcp.json` (`layout: mcp-card`) alongside `security.txt`, `speculation-rules`, `rsl.xml`, and `feed.json`. Industry discovery is converging on three `.well-known` entry points—RFC 9727 `/.well-known/api-catalog` (`application/linkset+json`), A2A `/.well-known/agent-card.json`, and MCP SEP-1649 `/.well-known/mcp/server-card.json`—plus automated token budgeting for `llms*.txt` and deployable `Accept: text/markdown` edge adapters. In addition, `v2.8.0` exposed a silent GitHub Pages 404 when a site enables `include: [.well-known]` without `include-hidden-files: true` in `.github/workflows/pages.yml`.

## Decision

1. **RFC 9727 `layout: api-catalog`**: emits `application/linkset+json` (`{"linkset": [...]}`) from front matter `anchor:` and `apis:`, escaping every value with `jsonify`. Allowlist `api-catalog` in `ALLOWED_WK` and validate `include: [.well-known]`, valid JSON shape, and safe URLs/paths in `lib/modootoday/check/layouts/well_known/api_catalog.rb`.
2. **A2A `layout: agent-card`**: emits `/.well-known/agent-card.json` from front matter (`name`, `description`, `url`, `version`, `protocolVersion`, `capabilities`, `defaultInputModes`, `defaultOutputModes`, `skills`, `documentationUrl`). Allowlist `agent-card.json` in `ALLOWED_WK` and validate required fields and `include: [.well-known]` in `agent_card.rb`.
3. **MCP SEP-1649 `/.well-known/mcp/server-card.json`**: allowlist `mcp` in `ALLOWED_WK` and extend `mcp_card.rb` to discover both `.well-known/mcp.json` and `.well-known/mcp/server-card.json` (plus any `**/*.json` with `layout: mcp-card`), preserving full backward compatibility.
4. **`.well-known` ↔ `pages.yml` static guard (`pages_hidden.rb`)**: warn when a site declares dot-prefixed `include:` entries or `.well-known/` layout stubs and `.github/workflows/pages.yml` uses `actions/upload-pages-artifact@` without `include-hidden-files: true`. Leave starter workflow templates untouched to avoid unnecessary starter drift.
5. **`modootoday-check --llms-budget[=TOKENS]`**: opt-in deterministic UTF-8 token estimator (`ceil(ascii/4 + non_ascii/1.5)`) across built `llms.txt`, `llms-*.txt`, and `llms-full.txt` (default budget `100000` tokens), emitting warnings on overrun and recording metrics in `--report=json|md`.
6. **Deployable edge Markdown negotiation (`script/edge/`)**: zero-dependency core `markdown-negotiate.mjs` with thin Cloudflare Worker, Vercel Edge, and Deno Deploy adapters serving `.md` twins when `Accept` prefers `text/markdown`, returning `Content-Type: text/markdown; charset=utf-8`, `Vary: Accept`, `x-markdown-tokens`, optional `Content-Usage`, and RFC 8288 `Link` header with strict traversal and method rejection.

## Consequences

Completes the 2026 agent discovery triangle cleanly on both classic GitHub Pages and edge-fronted deployments, prevents silent `.well-known/` 404 regressions, and gives CI a zero-dependency LLM token budget check.
