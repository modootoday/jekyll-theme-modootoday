---
id: adr:modootoday/20261226032503
title: Offline hybrid search (BM25F + optional vector shard), sandboxed JS runner, and asset cap headroom
status: active
created: 2026-12-26T03:24:32Z
updated: 2026-12-26T03:35:30Z
rel:
  governs: [assets/js/modootoday/chrome/search, src/components/content/code-run, _includes/modootoday/assets/registry.html, lib/modootoday/check/config]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/technical-standards, sot:modootoday/modularity-and-extensibility]
---

# Offline hybrid search (BM25F + optional vector shard), sandboxed JS runner, and asset cap headroom

## Context

Modern documentation platforms differentiate with stronger relevance ranking for conceptual queries, interactive runnable code blocks, and comfortable asset budgets. Currently seven JS modules sit at `96-100%` of their gzip caps (`modootoday-mermaid.js`, `comments.js`, `offline.js`, `theme-init.js`, `openapi-try.js`, `search-keys.js`, `backlinks-graph.js`).

## Decision

1. **Opt-in offline hybrid search (`modootoday.search.hybrid: true`)**: add zero-dependency `assets/js/modootoday/chrome/search/hybrid.js` implementing BM25F (`k1=1.2`, `b=0.75`) over `title`, `parent`, `headings`, `tags`, and `text`, combined with optional cosine similarity over a precomputed Int8 quantized vector shard (`search-vec.json`, falling back cleanly to BM25F + bigram overlap when absent). Load lazily from `search.js` only when `data-search-hybrid="1"` is rendered.
2. **Opt-in sandboxed JS console runner (`modootoday.code_run: true`)**: colocate under `src/components/content/code-run/` (58 -> 59 components, projected via `components-build`). Zero iframe or execution until the reader clicks Run. Creates an `<iframe sandbox="allow-scripts" referrerpolicy="no-referrer">` (never `allow-same-origin`) via a Trusted Types `modootoday-code-run` policy that forwards `console.log`/`warn`/`error` via `postMessage` (`mtCodeRun` token scoped), enforces a `3000ms` timeout, and prints output with `textContent` only inside `role="status"`.
3. **Asset cap headroom hygiene**: measure and tighten/right-size the seven near-cap JS bundles using `capFor(measured)` (multiple of 128 B with `>= 10%` headroom and zero loose-cap warnings), updating `registry.html` and regenerating ESM/CSS manifests.

## Consequences

Closes the search relevance and interactive playground gap with zero external runtime dependencies, strict CSP, and Trusted Types compliance while restoring safe gzip headroom across core JS assets.
