---
id: adr:modootoday/20261217133252
title: Doc page meta ends the text column; translation note follows a hero
status: active
created: 2026-12-17T13:32:52Z
updated: 2026-12-17T13:32:52Z
rel:
  governs: [_layouts/doc.html, _includes/modootoday/markdown/sections.html]
---

# Doc page meta ends the text column; translation note follows a hero

## Context

The page meta row, the feedback row and the pager were printed by the default layout after `.mt-doc-layout`, whose grid row is as tall as the in-flow sidebar nav. On a short docs page at 1440px the article ended about 230px above the meta row. The translation note was inserted after the first `</h1>`; on a page with `sections:` that h1 sits in the hero, so the note joined the hero's text column.

## Decision

- The doc layout prints the page meta, feedback and pager inside `.mt-doc-main`, after the article; the default layout skips them when its content holds `.mt-doc-main`. Inside the column they keep the measure. Layouts without `.mt-doc-main` are unchanged.
- On a page with `sections:`, the translation note follows the hero (`markdown/sections.html` `note=`), before the first section. Without sections it stays right under the h1; a page with no h1 gets it first in the content. A title-only hero followed by the note keeps the short gap before the first section.

## Consequences

Short doc pages end their meta and pager under the article whatever the sidebar's height. Reading and tab order inside main is article, meta, pager, then the table of contents aside (before: the aside came first); landmarks are unchanged. A translated page with a hero shows the note between the hero and the first section.
