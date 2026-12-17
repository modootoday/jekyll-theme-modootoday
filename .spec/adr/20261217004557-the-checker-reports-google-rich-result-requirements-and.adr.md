---
id: adr:modootoday/20261217004557
title: The checker reports Google rich-result requirements and retired results with --rich-results
status: active
created: 2026-12-17T00:45:57Z
updated: 2026-12-17T00:45:57Z
rel:
  governs: [lib/modootoday/check/build/structured_data]
---

# The checker reports Google rich-result requirements and retired results with --rich-results

## Context

The checker already holds JSON-LD to schema.org: vocabulary, required properties per type, absolute URLs and ISO 8601 dates, as errors. Google Search asks more of a node before it shows a rich result, and has retired several rich results the theme can emit (research 20261216220134, sections 3.1 and 3.2): FAQ (no longer shown, 2026), HowTo (2023), Course info (2025) and the sitelinks search box (2024). A page that misses a rich result is still valid markup, so these findings are advice, not faults.

## Decision

- `modootoday-check --rich-results` adds a rule set on the built JSON-LD, all warnings: JobPosting needs `title`, `description`, `datePosted`, `hiringOrganization` with a name, and a `jobLocation` whose `address` has `addressCountry` (or `jobLocationType` including `TELECOMMUTE` with `applicantLocationRequirements`); Event needs `name`, `startDate` and a `location` that is a Place with a PostalAddress or a VirtualLocation with a `url`; every BreadcrumbList item needs `position`, a name and an `item` (except the last); SoftwareApplication and its subtypes need `name`, `offers.price` and `aggregateRating` or `review`; Product needs `name` and a review, rating or offer; ProfilePage needs a named `mainEntity`.
- FAQPage (limited to government and health sites since 2023, no longer shown in 2026), HowTo and Course nodes, a WebSite with a SearchAction, and the June 2025 phase-outs (ClaimReview, SpecialAnnouncement, an Occupation with `estimatedSalary`, a VideoObject with learning properties, a Book with `potentialAction`) get a warning that names the retirement; the vehicle listing is not named, because a Car with `offers` is also a valid product snippet; the markup stays as semantics and the theme keeps emitting it where configured.
- Article and its subtypes, Organization, Person and PodcastEpisode add nothing: Google lists no required properties for them, and podcasts have no rich result.
- The set is opt-in, so `--strict` runs that pass today keep passing.

## Consequences

- A site sees why a page earns no rich result before it ships, offline and without the Rich Results Test.
- The rule set follows Google's documentation; when Google changes a requirement or retires a result, this file and `structured_data/google.rb` change together.
