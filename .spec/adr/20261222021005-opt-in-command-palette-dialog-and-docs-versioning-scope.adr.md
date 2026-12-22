---
id: adr:modootoday/20261222021005
title: Opt-in command palette dialog and deferral of versioned docs
status: active
created: 2026-12-22T02:10:05Z
updated: 2026-12-22T07:15:24Z
rel:
  governs: [assets/js/modootoday/chrome, assets/js/modootoday/chrome/search-keys.js, lib/modootoday/check/config/keys/pages/search.rb, _includes/modootoday/assets/registry.html]
  depends_on: [adr:modootoday/20261219133603, adr:modootoday/20261219144501, adr:modootoday/20261222021004]
---

# Opt-in command palette dialog and deferral of versioned docs

## Context

`assets/js/modootoday/chrome/search-keys.js` already binds `Cmd/Ctrl+K` and `/` to focus `.mt-search input`. Both a command palette and versioned docs appear as future items on the roadmap, so `v1.19.0` needs a clear, non-breaking scope decision for each.

`assets/js/modootoday/chrome/` currently holds 7 of 12 allowed files, providing room for a lazily loaded module without splitting directories.

## Decision

1. **Command palette (`Cmd/Ctrl+K`) is in scope as an opt-in `1.x` addition**:
   - Controlled by `modootoday.search.palette: true` (default `false`). When disabled, `search-keys.js` preserves its exact existing input-focus behavior.
   - Implement in `assets/js/modootoday/chrome/palette.js`, lazily imported by `search-keys.js` only when `data-palette` is present on the search container.
   - Use a native `<dialog>` opened with `showModal()`, WAI-ARIA 1.2 combobox/listbox semantics, Escape/Arrow/Enter keyboard navigation, strict CSP compliance, and zero unsafe DOM sinks (Trusted Types clean per `adr:modootoday/20261222021004`).
   - Reuse existing `search.js` matching, `/<lang>/search.json` language shards, and heading anchors (`adr:modootoday/20261219133603`), while keeping `data-webmcp` and `agentInvoked` behavior intact (`adr:modootoday/20261219144501`).
   - Register the gzip cap entry for `palette.js` in `_includes/modootoday/assets/registry.html` during Gate 2 (after Stage 1 merges) and validate the config key in `lib/modootoday/check/config/keys/pages/search.rb`.
2. **Versioned docs remain deferred out of `v1.19.0` core**:
   - Full versioned documentation requires cross-version navigation, `hreflang`, `baseurl`, `llms.txt`, and search shard scoping that risks `1.x` invariants. Defer versioned docs to a dedicated future ADR.

## Consequences

Gives sites that opt in a keyboard-first, accessible modal search experience reusing existing search shards with zero cost when disabled, while keeping versioned docs scoped safely outside `v1.19.0`.
