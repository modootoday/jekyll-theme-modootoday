---
id: adr:modootoday/20261217123956
title: A split section goes to two columns by its own width
status: active
created: 2026-12-17T12:39:56Z
updated: 2026-12-18T12:00:00Z
rel:
  governs: [_sass/modootoday/components/section/structure]
---

# A split section goes to two columns by its own width

## Context

A `c: split` section switched to two columns on a 48rem viewport query, so beside a sidebar and a table of contents its text column was about 290px wide with clipped code, the visual was centred against 900px of text, and a split hero kept the full hero title size in half a column ("Kitchen / sink" on two lines; audit L31).

## Decision

- The section is a size container; its two columns start once the section itself is 56rem wide. At 40rem the 45rem docs text column (beside a sidebar or a table of contents) still split, leaving the text about 290px with clipped code and wrapped hero buttons (re-audit L31); 56rem keeps that column stacked and still splits a section in a page without a TOC (about 63rem) or a full-width page.
- Both columns align to the top (`align-items: start`).
- `.mt-split-5-7` sets its column variables on the section itself, outside the query: a container never matches its own `@container` rule.
- A split hero's title is `clamp(min(2rem, <hook>), 1rem + 3cqi, <hook>)`, where `<hook>` is the `hero-title-size` hook: relative to the section width, and never larger than the hook, so a site's hook value caps it, even one below the 2rem floor (clamp lets its minimum win over its maximum). The hook appears twice with the same single fallback, its default.
- Fallback: a browser without size containers (`@supports not (container-type: inline-size)`) gets the same two columns from a 48rem viewport, the rule before 1.13.

## Consequences

Split sections stay stacked in narrow doc columns and go side by side on wide pages. Sites that relied on the 48rem viewport switch see the stack in narrow columns. `container-type: inline-size` on the section means its width never depends on its content, which a full-width section never did.
