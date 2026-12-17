---
id: adr:modootoday/20261217124001
title: The checker warns on a repeated title h1 and on a public site with no sitemap
status: active
created: 2026-12-17T12:40:01Z
updated: 2026-12-17T17:00:00Z
rel:
  governs: [lib/modootoday/check/page]
---

# The checker warns on a repeated title h1 and on a public site with no sitemap

## Context

Two findings needed the checker. S1: the docs starter's reference and API pages opened with `# <title>` under layouts that already print the title as the h1, so the page had two h1s; the doc layout drops a leading h1 but the others do not. E1: the starters had no sitemap; the checker only looked at a robots.txt stub's Sitemap line.

## Decision

- A warning, not a change to the output: when a page's layout always prints the title as the h1 (reference, changelog, roadmap, glossary, hub, course, book, legal, accessibility, the marketing and detail layouts) and its body's first line is an ATX `#` heading equal to the title (ignoring case and emphasis marks), the checker names the line (`page/a11y/content.rb`).
- A warning when the site has `url:` set and neither the `jekyll-sitemap` plugin nor a `sitemap*.xml` file, in the source or the build (such as `sitemap.xml` or `sitemap_index.xml`) (`page/robots_meta.rb`). Not judged: a site with no `url:` (a sitemap needs absolute URLs), a showcase demo (`modootoday.showcase.enabled: true` in `_config.yml` or `_config.demo.yml`, noindex; a `showcase:` that is not a map is the config check's error and does not stop this one), and a site whose `defaults:` set `noindex: true` (or `robots: {noindex: true}` / `{index: false}`) for every path.
- `post` is not on the title list: `post.html` uses the body's own h1 when it has one.

## Consequences

Existing sites can see new warnings; neither fails a build. The rules use the standard library only.
