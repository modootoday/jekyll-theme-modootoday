---
id: adr:modootoday/20261217052434
title: Search boxes sit in a search element instead of role=search
status: active
created: 2026-12-17T05:24:34Z
updated: 2026-12-17T05:24:34Z
rel:
  governs: [_layouts]
---

# Search boxes sit in a search element instead of role=search

## Context

The header search box was a `div` with `role="search"`, and the search page's no-script form carried `role="search"` itself. HTML has had a `<search>` element since 2023 that maps to the same landmark; it is Baseline widely available since 2023-10-13 (research 20261216220134, section 2.8). The research ranked it with the `light-dark()` token refactor as item 11.

## Decision

- The header box is `<search class="mt-search">` with no `role` attribute; its attributes, children and the scripts that find it by class stay the same.
- The search page wraps its form in `<search aria-labelledby="mt-search-q-label">`. The label moves from the form to the element, so the form is not named and exposes no second (form) landmark; the page keeps one unnamed and one named search landmark, as before.
- `search:not([hidden]) { display: block; }` in the base sheet keeps the layout in browsers that predate the element and render it as an unknown inline element. The `:not([hidden])` keeps the user agent's `[hidden] { display: none }` in force, so the header box, hidden until its script runs, stays hidden without JavaScript.
- Browsers older than Chrome 118 and Safari 17 render the element but expose no search landmark for it; the box and the form work the same, only that landmark is missing there.
- The `light-dark()` half of item 11 is not done: a token's value would follow the `color-scheme` of the element that uses it, a site's plain `:root` override would then also win in dark mode (the customize guide says such overrides must beat the dark selectors today), and the `@supports` fallback that browsers without `light-dark()` need repeats both blocks, so the core sheet grows (4299 to 4606 bytes gzip) instead of shrinking.

## Consequences

- A site stylesheet that selects `div.mt-search` or `[role=search]` must select `.mt-search` or `search` instead; the API reference names `search.mt-search`.
- The token blocks keep their light block and two dark blocks.
