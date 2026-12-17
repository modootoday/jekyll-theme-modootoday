---
id: adr:modootoday/20261217024610
title: Post categories show a per-language label from a data map
status: active
created: 2026-12-17T02:46:10Z
updated: 2026-12-17T02:46:10Z
rel:
  governs: [_includes/modootoday/blog]
---

# Post categories show a per-language label from a data map

## Context

The audit after 1.12.0 (D26) found the Korean and Japanese blog pages half translated: a card's kicker, the post footer and the category archive print the raw category name that posts write in front matter (`releases`, `guides`), so a Korean page shows "RELEASES" beside a translated badge. A category is the site's own word, so no theme catalog can hold it, and the site catalogs (`_data/i18n/<lang>.yml`) are checked against the theme registry, which has no room for names the theme cannot know.

## Decision

- A site may map each category to its label per language in `_data/categories.yml`: `<name>: {<lang>: <label>, ...}`, such as `guides: {en: Guides, ko: 가이드, ja: ガイド}`.
- `modootoday/blog/category.html` sets `mt_category_label` for `include.name` in the loaded interface language (the page's language): the exact code, then its first subtag, else the name as written. A site without the file sees no change.
- The post card kicker, the category links in the post footer and the category archive's index and section headings print the label. Links, `id` anchors, feeds, `article:section` and filters keep the name, so URLs do not change with the language.

## Consequences

- One file holds every language's label, so adding a language adds one key per category, not a catalog.
- Tags keep their written text; a site that writes tags per language already has them translated.
- The news front page's section headings still print the name until that include reads the same map.
