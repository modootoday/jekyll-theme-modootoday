---
id: adr:modootoday/20261217112940
title: A job's salary facts group the digits in threes with a narrow no-break space
status: active
created: 2026-12-17T11:29:40Z
updated: 2026-12-17T11:29:40Z
rel:
  governs: [_includes/modootoday/detail/grouped.html, _includes/modootoday/detail/facts.html]
---

# A job's salary facts group the digits in threes with a narrow no-break space

## Context

- The facts list of `layout: job` printed `salary: {min: 50000, max: 70000}` as "50000–70000", which is hard to read; the company starter's demo shows it.
- Liquid has no number formatting filter on Jekyll 3.10 or 4, and the comma and the point swap roles between languages, so a per-language separator would need a new string in every catalog.

## Decision

- The facts list writes a salary bound with a whole part of five or more digits in groups of three, split by U+202F NARROW NO-BREAK SPACE (`&#8239;`), as the SI brochure and ISO 80000-1 advise: "50 000–70 000 USD / year". A four-digit number stays ungrouped, as both advise.
- `_includes/modootoday/detail/grouped.html` does the grouping. A value that is not plain digits with at most one point, such as text or a negative number, prints as given.
- The JobPosting JSON-LD keeps the plain numbers.

## Consequences

- The space is the same in every language and is never read as a decimal mark. The line cannot break inside a number.
- Other prices (event tickets, plans) are unchanged; they can use the same include later.
