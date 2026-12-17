---
id: adr:modootoday/20261217012934
title: "Record pages take a call to action and fact links from their record, detail pages show the breadcrumb and facet chips start with All"
status: active
created: 2026-12-17T01:29:34Z
updated: 2026-12-17T01:29:34Z
rel:
  governs: [_includes, _layouts, assets]
---

# Record pages take a call to action and fact links from their record, detail pages show the breadcrumb and facet chips start with All

## Context

Record pages (`modootoday.records`, adr:modootoday/20261103072041) showed the record's facts and body but had no call
to action, a fact such as the publisher could not link anywhere, and the detail layout had no breadcrumb while doc and
blog pages do. On the marketplace starter the table facet chips had no way back to every row but pressing the chosen
chip again (audit S8).

## Decision

- Without a page `cta:`, a record page's call to action comes from its record: `cta: {label, url}`, else `source:`
  (a URL) labelled Source. A fact `<field>` becomes a link when the record has `<field>_url`. Record data can come
  from anywhere, so these URLs are used only when they are a site path (one `/`, not `//`) or a well-formed
  `http(s)` URL: whitespace, control characters, quotes, angle brackets and brackets outside an IPv6 host are refused,
  and an absolute URL is printed as written, not through `relative_url`. Anything else prints nothing.
- The `detail` layout, and so `project`, `case-study`, `job`, `event` and `episode`, prints the breadcrumb above the
  article, as `doc` and `blog` do.
- Facet chips (`filter: {facet: n}`) start with an "All" chip (the `layouts.all` string, written as `data-all` on the
  filter controls). It is pressed when no value is chosen; pressing it shows every row.

## Consequences

Detail pages gain a breadcrumb (and link the breadcrumb sheet). A site that shadowed `filter/controls.html` without
`data-all` keeps chips without the All chip.
