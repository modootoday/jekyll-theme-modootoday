---
id: adr:modootoday/20261219144501
title: Opt-in WebMCP declarative search and document.modelContext tool registration
status: active
created: 2026-12-19T14:45:00Z
updated: 2026-12-19T16:18:00Z
rel:
  governs: [_includes/modootoday, assets/js/modootoday/chrome, lib/modootoday/check/config/keys/pages]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261219133603]
  evidence: [research:modootoday/20261219144500]
---

# Opt-in WebMCP declarative search and document.modelContext tool registration

## Context

WebMCP (`https://webmachinelearning.github.io/webmcp/`, W3C WebML Community Group Draft, Chrome 149+ Origin Trial) exposes site actions directly to browser-based AI agents through declarative HTML `<form>` attributes and an imperative DOM API (`document.modelContext`, shifted from early `navigator.modelContext` drafts).

Unlike dynamic server protocols, read-only site search fits plugin-free static Jekyll sites on GitHub Pages under strict CSP (`script-src 'self'; connect-src 'self'; form-action 'self'`). Because WebMCP is still an experimental draft with uneven browser support, it must remain opt-in and degrade harmlessly in browsers without WebMCP.

## Decision

- Add an opt-in site setting `modootoday.webmcp` (default `false` in 1.x). Validate it in `modootoday-check`.
- When enabled, add declarative WebMCP attributes to the idempotent GET `<search class="mt-search">` form:
  - `toolname="site_search"` (or a configured stable name), `tooldescription`, and `toolautosubmit` (permitted only on idempotent GET search forms).
  - `toolparamdescription` on the query `<input>` element.
  - Zero inline JavaScript and zero inline event handlers; non-supporting browsers ignore unknown attributes cleanly.
- In the external Search v2 module, when `modootoday.webmcp` is enabled:
  - Feature-detect `document.modelContext` only (no legacy `navigator.modelContext` fallback or deprecated `provideContext` batch API) and register a read-only `search_site` tool (`annotations: { readOnlyHint: true }`) backed by the active language Search v2 shard (`adr:modootoday/20261219133603`).
  - Handle `SubmitEvent.agentInvoked` with `e.respondWith(...)` to return structured JSON hits without forced navigation.
  - Keep strict CSP compatibility (`script-src 'self'; connect-src 'self'`; no `eval`, no inline script/style) and update gzip byte caps in `_includes/modootoday/assets/registry.html` in the same diff.
- Document Chrome Origin Trial / Community Group draft status clearly and note that `Permissions-Policy: tools=()` requires HTTP response headers via an edge proxy outside raw GitHub Pages.

## Consequences

Sites that opt in expose structured, read-only search to WebMCP-capable browser agents with zero backend and zero strict-CSP compromises. Sites that keep `modootoday.webmcp` unset see identical markup and zero extra JS bytes.
