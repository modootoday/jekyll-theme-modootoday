---
nav_order: 70
title: Documents
description: Legal pages with dates, a version and a contents list, an accessibility statement and a print-first resume, three layouts for pages that people keep or print.
last_modified_at: 2026-12-17T05:42:25+00:00
---
# Documents

Three layouts for pages people print or keep. All hide the site header, footer and banners on paper.

| Layout | Front matter | Bundle | Structured data | Demo |
|---|---|---|---|---|
| `legal` | `effective` (required), `updated`, `version`, `toc: false` | pages | WebPage with dates | [Legal](legal.md) |
| `accessibility` | `conformance` (`standard`, `level`, `status`), `date` (required), `assessment`, `technologies`, `report`, `limitations`, `contact`, `response_time`, `complaints` | pages | WebPage with dates | [Accessibility statement](accessibility.md) |
| `resume` | `display_name`, `headline`, `email`, `phone`, `location`, `links`, `experience`, `education`, `skills` | resume | ProfilePage + Person | [Resume](resume.md) |

## Legal

```yaml
---
layout: legal
effective: 2026-01-01
updated: 2026-10-30
---
```

The contents list is built from the `##` and `###` headings in the body; `toc: false` hides it. The dates become `datePublished` and `dateModified`.

## Accessibility statement

An accessibility statement says which standard a site aims for, how far it meets it, what is known not to work and how to report a barrier. The `accessibility` layout prints one from front matter, with the fields of the [W3C WAI statement generator](https://www.w3.org/WAI/planning/statements/generator/):

```yaml
---
layout: accessibility
title: Accessibility statement
date: 2026-12-01
organization: Example Agency   # default: the site title
conformance: {standard: WCAG 2.2, level: AA, status: partial}
assessment: [self, external]
technologies: [HTML, CSS, WAI-ARIA, JavaScript]
compatible: [recent Firefox, Chrome and Safari, NVDA, VoiceOver]
incompatible: [browsers older than five years]
report: /accessibility/report/
limitations:
  - {content: Conference videos before 2024, reason: no captions, alternative: transcripts on each talk page, plan: captions by June 2027}
  - The PDF archive is not tagged.
contact: {email: access@example.org, phone: "+1 555 0100", url: /contact/}
response_time: 5 business days
complaints: If our answer does not satisfy you, you can contact the national enforcement body.
---
```

`conformance.status` is `full` (fully conformant: the content meets the standard with no exceptions), `partial` (some parts do not), `non` (most do not) or `not-assessed`; `standard` defaults to WCAG 2.2 and `level` to AA. `date` is when the statement was made. `organization` names who makes the statement and defaults to the site title; `compatible` and `incompatible` list the browsers and assistive technologies the site was tested with and known not to work with. The facts come first as a list, then the body (your commitment and the measures you take, in plain Markdown), then Known limitations (text, or `{content, reason, alternative, plan}`, where `plan` says what you are doing about it), Feedback from `contact` and `response_time`, and Formal complaints. Every value is printed as text. The date becomes `datePublished`, and `last_modified_at` the date of the last update. `modootoday-check` reports a missing status or date, values outside these lists, malformed contacts and a `report` or `contact.url` that is neither an http(s) URL nor a site path (it prints as text, not as a link), and warns when there is no `contact`. Neither the theme nor the checker can judge conformance: the statement is only as accurate as the testing behind it.

## Resume

```yaml
display_name: Ada Example
experience:
  - {role: Lead engineer, org: Example Docs, start: 2024-03-01}
education:
  - {degree: BSc, school: Example University, end: 2019-02-01}
skills:
  - {group: Languages, items: [Ruby, JavaScript]}
```

`display_name` is the heading and the Person's `name`; without it the title is used. Do not use `name:`: Jekyll replaces it with the page's file name, and `modootoday-check` warns about it.

An entry with no `end` shows "Present" and becomes the Person's `worksFor`. Schools become `alumniOf` and skills `knowsAbout`. The markup also carries h-card classes. The page is laid out for A4 and Letter paper first and reflows on screens.
