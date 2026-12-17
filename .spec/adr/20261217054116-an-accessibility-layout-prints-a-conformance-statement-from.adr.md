---
id: adr:modootoday/20261217054116
title: An accessibility layout prints a conformance statement from front matter
status: active
created: 2026-12-17T05:41:16Z
updated: 2026-12-17T05:41:16Z
rel:
  governs: [_layouts]
---

# An accessibility layout prints a conformance statement from front matter

## Context

Research 20261216220134 ranked an accessibility statement layout as item 20: sites made with the theme publish WCAG claims, test methods and a contact by hand, if at all. The W3C WAI statement generator (https://www.w3.org/WAI/planning/statements/generator/) names the fields a statement carries: the standard and level aimed for (WCAG 2.0, 2.1 or 2.2; A, AA or AAA), the conformance status (fully, partially or non conformant, or not assessed), the organization's efforts, feedback channels and the expected response time, technical compatibility and the technologies relied upon, known limitations with their reasons and alternatives, the assessment approach (self-evaluation, external evaluation), formal complaints, and the date of the statement with an optional evaluation report.

## Decision

- `_layouts/accessibility.html` (bundle `pages`, the legal page's frame) prints, under the title and the statement date: a definition list of the standard and level (`conformance.standard`, default WCAG 2.2; `conformance.level`, default AA), the status (`conformance.status`: `full`, `partial`, `non` or `not-assessed`), `assessment` (`self`, `external`), `technologies` and `report`; then the page body, for the commitment and measures in plain Markdown; then Known limitations (`limitations`: text or `{content, reason, alternative}`), Feedback (`contact`: `email`, `phone`, `url`, `address`; `response_time`) and Formal complaints (`complaints`). Every value is escaped.
- The list also names the organization (`organization:`, default: the site title) and the environments the site is compatible and not compatible with (`compatible:`, `incompatible:`), and each limitation may say what is being done about it (`plan:`), so every field of the generator has a place. A limitation's reason, alternative and plan print as a labelled nested list under its content; an empty `technologies`, `compatible` or `incompatible` prints nothing and the checker reports it. Every label and value pair goes through `a11y.pair` (`[label]: [text]`, with the full-width colon in Chinese, as the Chinese catalogs already write it; Japanese keeps the ASCII colon its catalog uses).
- `report:` and `contact.url` become links only when `_includes/modootoday/links/href.html` accepts them (an http(s) URL or a site path that does not start with `//`), the rule the front matter sources use; anything else prints as text, and the checker reports it.
- The labels are interface strings: 24 keys under `a11y.` in all 23 catalogs, plus the existing `layouts.email` and `layouts.contact`.
- The page node is a WebPage with `datePublished` from `date` and `dateModified` from `last_modified_at`.
- `modootoday-check` requires `conformance.status` and `date`, checks the listed values, the limitations' shape and the contact fields, and warns when no `contact` says how to report a barrier, and when a standard is not one of the three WCAG versions (printed as written).
- The docs site carries its own statement as the layout's demo, with a partial, self-evaluated claim.

## Consequences

- A site states what it claims and how to reach it in one front matter block, in its language.
- The pages bundle grows by the facts list (cap raised to 1792 B gzip).
- A statement is only as true as what the site measures; the docs say the theme cannot judge conformance.
