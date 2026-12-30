---
id: adr:modootoday/20261230105003
title: "MCP 2026-07-28 cacheable list hints, HTTP ETag/304, and CSS reading-flow / target-text"
status: active
created: 2026-12-30T10:50:00Z
updated: 2026-12-30T10:58:00Z
rel:
  governs: [script/mcp/lib, script/mcp/docs-mcp.mjs, src/components/structure/split/style.scss, _sass/modootoday/base]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/technical-standards, adr:modootoday/20261229104504]
---

# MCP `2026-07-28` cacheable list hints, HTTP `ETag`/`304`, and CSS `reading-flow` / `::target-text`

## Context

1. The MCP `2026-07-28` stateless core adds cacheable list/resource hints (`ttlMs`, `cacheScope`) so remote agents avoid redundant polling. Static documentation servers are naturally `"public"` and cache-friendly, yet `script/mcp/lib/` emits neither cache hints nor HTTP `ETag`/`304` handling.
2. Visually reordered `c: split` (`side: start`) sections lack `reading-flow` alignment for keyboard/screen-reader focus order, and URL Text Fragment entries (`#:~:text=...`) lack theme-consistent `::target-text` styling.

## Decision

1. Create runtime-agnostic `script/mcp/lib/cache.mjs` (`<= 120L`, zero Node-only imports so Node, Cloudflare Workers, Deno, and Vercel all share it) providing `DEFAULT_CACHE_TTL_MS = 300000`, `cacheMeta(ttlMs)`, deterministic weak `computeWeakEtag(body)`, and `ifNoneMatchHit(req, etag)`.
2. Attach `{ ttlMs, cacheScope: "public" }` cache hints on `server/discover`, `tools/list`, `prompts/list`, `resources/list`, `resources/read`, `skills/list`, and `skills/get` for `protocolVersion >= "2026-07-28"` (leaving `2025-03-26` responses clean).
3. Emit `ETag`, `Cache-Control: public, max-age=300`, and `Vary: Origin, MCP-Protocol-Version` on cacheable read-only MCP HTTP responses in `script/mcp/lib/http.mjs`, returning `304 Not Modified` with empty body when `If-None-Match` matches.
4. Add progressive `reading-flow: grid-rows;` on `.mt-split-start > .mt-section-in` in `src/components/structure/split/style.scss`, and semantic `::target-text` styling with `@media (forced-colors: active)` fallback in `_sass/modootoday/base/_reset.scss` (zero `@supports selector(`).

## Consequences

- Remote MCP clients gain standards-aligned cache hints and `304` bandwidth savings across all four runtimes.
- Keyboard reading order matches visual layout on flipped split sections, and Text Fragments respect theme contrast and forced-colors mode.
