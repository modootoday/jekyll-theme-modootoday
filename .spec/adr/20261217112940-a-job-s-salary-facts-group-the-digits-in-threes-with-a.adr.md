---
id: adr:modootoday/20261217112940
title: A job's salary facts group the digits in threes with a narrow no-break space
status: active
created: 2026-12-17T11:29:40Z
updated: 2026-12-17T11:51:26Z
rel:
  governs: [_includes/modootoday/detail/grouped.html, _includes/modootoday/detail/facts.html, _includes/modootoday/detail/jsonld.html, lib/modootoday/check/layouts/detail.rb]
---

# A job's salary facts group the digits in threes with a narrow no-break space

## Context

- The facts list of `layout: job` printed `salary: {min: 50000, max: 70000}` as "50000–70000", which is hard to read; the company starter's demo shows it.
- Liquid has no number formatting filter on Jekyll 3.10 or 4, and the comma and the point swap roles between languages, so a per-language separator would need a new string in every catalog.
- A map with only `max` printed the Ruby hash, a map without `currency` left a double space, and the text form and the currency were not escaped.

## Decision

- `_includes/modootoday/detail/grouped.html` groups a value only when its text is digits with at most one inner point (`50000`, `50000.5`). It groups the whole part in threes with U+202F NARROW NO-BREAK SPACE (`&#8239;`): "50 000". The SI brochure and ISO 80000-1 recommend that space, and both say grouping a four-digit number is optional and customarily left out, so a four-digit whole part stays as it is. The fraction is not grouped.
- Any other value prints exactly as given, HTML-escaped and not trimmed: a sign (`+50000`, `-50000`), a comma (`50,000`), leading or trailing spaces (`" 60000 "`), an exponent (`1e20`, `1.0e+20`), more than one point or a point at either end (`1.2.3`, `.5`, `50000.`). An empty value prints nothing.
- With `all=true` it also groups a four-digit whole part. The salary range passes it to both ends when either end would be grouped, so a range reads "9 500–12 000", never "9500–12 000".
- The facts show a salary as follows:
  - both bounds give a range, and equal bounds give one value
  - `min` alone is localized `layouts.salary_from` ("From 50 000 USD")
  - `max` alone is localized `layouts.salary_up_to` ("Up to 70 000 USD")
  - then the currency, when set, after one space
  - then the unit, lowercased, after "&nbsp;/&nbsp;", so "USD / year" never breaks at the slash
  - the text form prints escaped
  - a map with neither bound prints no salary row.
- The JobPosting JSON-LD keeps the plain numbers. It writes `minValue`, `maxValue` or both, as given. `modootoday-check` accepts a map with `min`, `max` or both, each a number, and a `currency`.

## Consequences

- The space is the same in every language and is never read as a decimal mark, and a line cannot break inside a number.
- Every language catalog has the two new strings, each with the `[n]` placeholder.
- Other prices (event tickets, plans) are unchanged. They can use the same include later.
