---
id: adr:modootoday/20261226032502
title: Docs-as-Tests (--code-lint, --doc-drift) and opt-in SEP-1649 v1 mcp-card format
status: active
created: 2026-12-26T03:24:32Z
updated: 2026-12-26T03:35:30Z
rel:
  governs: [_layouts/mcp-card.html, lib/modootoday/check/layouts/well_known/mcp_card.rb, lib/modootoday/check/source]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/technical-standards, adr:modootoday/20261225233501]
---

# Docs-as-Tests (--code-lint, --doc-drift) and opt-in SEP-1649 v1 mcp-card format

## Context

In `v2.9.0`, `/.well-known/mcp/server-card.json` is discoverable via `mcp_card.rb`, but `_layouts/mcp-card.html` only emits the flat `v2.8.0` shape (`server_name`, `endpoint`, array `capabilities`). Meanwhile, modern documentation pipelines increasingly verify fenced JSON/YAML snippets and documented paths/flags directly in CI ("Docs-as-Tests") to prevent silent documentation drift.

## Decision

1. **Opt-in `format: sep-1649` on `layout: mcp-card`**: preserve the default flat JSON shape for backward compatibility. When `format: sep-1649` is set in front matter, emit the SEP-1649 v1 schema (`$schema`, `name`, `description`, `version`, nested `transport: {type, endpoint}`, optional `authentication: {type, authorizationUrl}`, boolean `capabilities` map, `documentationUrl`), all escaped via `jsonify`. Extend `mcp_card.rb` to validate both shapes cleanly.
2. **Opt-in `modootoday-check --code-lint` (`lib/modootoday/check/source/code_lint.rb`)**: validate fenced `json`, `yaml`, and `yml` code blocks in site Markdown using stdlib `JSON.parse` / `YAML.safe_load`. Skip blocks tagged `invalid`/`example-error` or containing ellipsis/placeholder markers (`...`, `<...>`) or Liquid tags (`{{`, `{%`). Report `file:line` warnings on syntax errors.
3. **Opt-in `modootoday-check --doc-drift[=MANIFEST]` (`lib/modootoday/check/source/doc_drift.rb`)**: compare documented repo-relative paths and `--flags` against an optional JSON/YAML manifest (defaulting to `_data/doc_drift.yml` when present) and symlink-safe disk containment inside the site/repo root, emitting structured warnings and report metrics under `--report=json|md`.

## Consequences

Brings official SEP-1649 v1 server-card interoperability without breaking `2.8`/`2.9` consumers, and gives CI zero-dependency Docs-as-Tests checks for code snippet syntax and doc drift.
