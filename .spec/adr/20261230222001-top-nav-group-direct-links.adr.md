---
id: adr:modootoday/20261230222001
title: "Top navigation entries with url render as direct 1-click links"
status: active
created: 2026-12-30T22:20:00Z
updated: 2026-12-30T22:26:00Z
rel:
  governs: [_includes/modootoday/nav.html, _includes/modootoday/chrome/nav-sheet.html, src/components/chrome/nav, test/theme/navigation_test.rb]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions]
---

# Top navigation entries with url render as direct 1-click links

## Context

In `_includes/modootoday/nav.html`, any item with `items:` renders as a `<details class="mt-menu">` dropdown even when it also defines its own `url:` (for example, `Guides` -> `/guides/`, `Components` -> `/components/`, `Course` -> `/course/`). Clicking the top-level label opens a dropdown menu instead of navigating to that section's landing page, forcing an extra click. In `_includes/modootoday/chrome/nav-sheet.html`, the same group label renders as a non-clickable `<span>`.

## Decision

1. In `_includes/modootoday/nav.html`, render `<li class="mt-nav-group"><details class="mt-menu">` only when `it.items and mt_nav_groups and it.url == nil` (preserving 100% backward compatibility for URL-less dropdown groups).
2. When `it.url` is present (with or without `it.items`), render a direct 1-click `<a href="...">` with `aria-current="page"` on `it.url`, or `aria-current="true"` on descendant paths or when any child `sub.url` or grandchild `_lf.url` matches `page.url` (supporting non-prefix children such as `/course/` -> `/lessons/install-ruby/`).
3. In `_includes/modootoday/chrome/nav-sheet.html`, when `it.items and mt_nav_groups` and `it.url` is present, render `<a class="mt-nav-sheet-label mt-nav-sheet-link" href="...">` with matching `aria-current`. Keep `<span>` only when `it.url` is nil.
4. Add minimal `.mt-nav-sheet-link` styling in `src/components/chrome/nav/style.scss` within the `nav.css` gzip budget, reusing `@include mt-focus-ring;` and projecting via `components-build --write`.

## Consequences

- Top-level section links in the docs site and `course` starter navigate directly in one click.
- Full child navigation remains accessible in the sidebar and section hub pages, and in the mobile menu sheet.
- URL-less header groups continue to open dropdown menus unchanged.
