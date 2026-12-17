---
id: adr:modootoday/20261217124001
title: The checker warns on a repeated title h1 and on a public site with no sitemap
status: active
created: 2026-12-17T12:40:01Z
updated: 2026-12-17T12:40:01Z
rel:
  governs: [lib/modootoday/check/page]
---

# The checker warns on a repeated title h1 and on a public site with no sitemap

## Context

Two findings needed the checker. S1: the docs starter's reference and API pages opened with `# <title>` under layouts that already print the title as the h1, so the page had two h1s; the doc layout drops a leading h1 but the others do not. E1: the starters had no sitemap; the checker only looked at a robots.txt stub's Sitemap line.

## Decision

- A warning, not a change to the output: when a page's layout always prints the title as the h1 (reference, changelog, roadmap, glossary, hub, course, book, legal, accessibility, post, the marketing and detail layouts) and its body's first line is an ATX `#` heading equal to the title (ignoring case and emphasis marks), the checker names the line (`page/a11y/content.rb`).
- A warning when the site has `url:` set and neither the `jekyll-sitemap` plugin, a `sitemap.xml` source file nor a built `sitemap.xml` (`page/robots_meta.rb`). A site with no `url:` is not judged, because a sitemap needs absolute URLs.

## Consequences

Existing sites can see new warnings; neither fails a build. The rules use the standard library only.
