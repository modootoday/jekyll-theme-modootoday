---
id: adr:modootoday/20261219133601
title: Author profile pages emit Person mainEntity and link articles
status: active
created: 2026-12-19T13:36:01Z
updated: 2026-12-19T14:32:00Z
rel:
  governs: [_includes/modootoday/jsonld, lib/modootoday/check/build/structured_data, docs/_config.yml]
  evidence: [audit:modootoday/20261216215241, research:modootoday/20261216220134]
---

# Author profile pages emit Person mainEntity and link articles

## Context

`_includes/modootoday/jsonld/type.html` maps `author`, `profile`, `resume`, and `links` to `ProfilePage`. However, `_includes/modootoday/jsonld/webpage.html` only includes `modootoday/jsonld/profile.html` when `page.layout` is `links` or `resume`.

As a result, `layout: author` pages (such as newsroom author pages) emit a `ProfilePage` node without `mainEntity`, which triggers `modootoday-check --rich-results` warnings (`ProfilePage lacks mainEntity with a name`). Articles also emit inline `author` objects instead of binding cleanly to the on-site `Person` entity `@id`. In addition, `docs/_config.yml` omits `publisher.same_as`, even though `_includes/modootoday/jsonld/publisher.html` already supports it.

## Decision

- Extend `_includes/modootoday/jsonld/webpage.html` so `layout: author` and `layout: profile` emit `mainEntity` (`Person`, `@id: <page-url>#main`) unless `page.schema.mainEntity` overrides it.
- Resolve `Person` fields (`name`, `url`, optional `description`, `image`, `jobTitle`, `sameAs`) from `_data/authors.yml` and page front matter, preserving existing behavior for `links` and `resume`.
- When an article's author resolves to an on-site author page, link the article's `author` entry to that page's `<author-url>#main` `@id` (or keep full inline fallback when no author page exists).
- Populate canonical `publisher.same_as` entries (GitHub repository and RubyGems package URLs) in `docs/_config.yml`.
- Verify zero `ProfilePage` warnings under `modootoday-check --rich-results` across the docs site and starter demos.

## Consequences

Every `ProfilePage` layout satisfies Google's `ProfilePage` rich-result requirements and connects articles to a single verifiable `Person` graph node. Changes remain additive and work on both `github-pages` (Jekyll 3.10) and Jekyll 4 with no plugins.
