---
id: adr:modootoday/20261219133603
title: Search v2 shards the index by language with heading anchors
status: active
created: 2026-12-19T13:36:03Z
updated: 2026-12-19T16:18:00Z
rel:
  governs: [_layouts/search.html, _includes/modootoday, assets/js/modootoday/chrome, lib/modootoday/check/config/keys/pages/search.rb]
  evidence: [research:modootoday/20261216220134, research:modootoday/20261219144500]
---

# Search v2 shards the index by language with heading anchors

## Context

The theme currently emits a single monolithic `search.json` containing page-level records across every language. On large multilingual sites, every reader downloads unrelated languages, and results link only to page roots instead of the matching section heading. This is the largest remaining feature gap compared with modern static documentation themes.

## Decision

- Support per-language search index shards when `modootoday.languages` lists multiple languages (for example `/<lang>/search.json` or configured shard paths), while preserving `/search.json` fallback for single-language sites and existing consumers.
- Extract `h2` and `h3` heading entries (`url#id`, heading text, parent page title, language) in Liquid with zero Ruby plugins, keeping full compatibility with classic GitHub Pages (`github-pages` 232) and Jekyll 4.
- Update the client-side search module to fetch only the active page's language shard (falling back to the default index when no shard exists) and link directly to heading anchors. Keep the shard loader reusable for optional WebMCP tool registration (`adr:modootoday/20261219144501`).
- Enforce strict CSP (no `eval`, no inline script/style) and explicit gzip byte caps in `_includes/modootoday/assets/registry.html` in the same diff as any JS/CSS change.
- Validate shard wiring and URL integrity in `modootoday-check`.

## Consequences

Readers download smaller, language-relevant search payloads and jump straight to the matching heading. Build-time Liquid indexing adds modest build duration on large sites, so benchmark against the docs site before promoting this ADR to `active`.
