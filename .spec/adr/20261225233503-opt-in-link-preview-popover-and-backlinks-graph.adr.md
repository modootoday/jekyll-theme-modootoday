---
id: adr:modootoday/20261225233503
title: Opt-in internal link preview popover and backlinks knowledge graph
status: active
created: 2026-12-25T23:36:41Z
updated: 2026-12-25T23:50:00Z
rel:
  governs: [src/components/doc, _includes/modootoday/doc, _includes/modootoday/assets/registry.html, lib/modootoday/check/config]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/technical-standards, sot:modootoday/modularity-and-extensibility]
---

# Opt-in internal link preview popover and backlinks knowledge graph

## Context

Modern digital gardens and documentation systems such as Quartz help readers navigate interconnected notes with internal link preview popovers and visual backlink graphs. The theme already provides build-time `modootoday.backlinks` (pure Liquid) and compact `search.json` / `search-<lang>.json` shards, so both capabilities can be offered opt-in with zero external libraries, zero extra JSON indices, strict CSP (`script-src 'self'; style-src 'self'`), and Trusted Types safety.

## Decision

1. **Config keys & checker validation**: add boolean keys `modootoday.link_preview` and `modootoday.backlinks_graph` (both default `false`) in `lib/modootoday/check/config/keys/pages/content.rb` and regenerate `schemas/config.schema.json`. Warn if `backlinks_graph: true` is configured without `backlinks: true`.
2. **Opt-in link preview popover (`modootoday.link_preview: true`)**: colocate under `src/components/doc/link-preview/` and project via `script/components-build`. Mark doc articles with `data-mt-link-preview` only when enabled. Lazily fetch and cache the existing `search.json` (or `search-<lang>.json`) index on first hover/focus on same-origin internal links inside the article. Render title, excerpt/description, and section label in a native `popover="manual"` preview card positioned purely with CSS (fixed safe corner or CSS Anchor Positioning—zero inline `style=` mutations or `innerHTML`). Support keyboard focus/blur, `Escape` dismissal, touch safety, and `prefers-reduced-motion`.
3. **Opt-in backlinks knowledge graph (`modootoday.backlinks_graph: true`)**: colocate under `src/components/doc/backlinks-graph/` and project via `script/components-build`. When enabled alongside `modootoday.backlinks: true`, emit a `<div class="mt-bl-graph" data-mt-bl-graph>` mount inside `_includes/modootoday/doc/backlinks.html`. Build a deterministic radial SVG (`createElementNS`, zero `innerHTML`, zero inline `style=`, theme CSS tokens) from the existing `<ul class="mt-backlinks-list">` anchor hrefs and titles (capped at 24 nodes with `+N more`), keeping the semantic HTML list intact for screen readers and keyboard navigation.

## Consequences

Delivers Quartz-class exploration UX strictly opt-in, preserving zero JS overhead when disabled, 100% component colocation parity, strict CSP, Trusted Types cleanliness, and gzip budget caps.
