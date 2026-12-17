---
id: adr:modootoday/20261217122545
title: Docs prose writes a layout name as code and a layout family as its page title
status: active
created: 2026-12-17T12:25:45Z
updated: 2026-12-17T12:25:45Z
rel:
  governs: [docs]
---

# Docs prose writes a layout name as code and a layout family as its page title

## Context

The audit after 1.12.0 (D39) found layout names written as code in one sentence (`glossary`) and as plain words in the next ("the pricing layout"), and the layout families named three ways ("Docs extras", "docs extras", "docs-extra pages"; "marketing pages" against "marketing layouts"). The Korean and Japanese pages also translated a layout's name ("요금제 레이아웃"), which a reader cannot type into `layout:`.

## Decision

- **A layout's name is code.** In page bodies, in every language, a layout is named by the value of `layout:` in a code span followed by the word for layout: `` `pricing` layout ``, `` `pricing` 레이아웃 ``, `` `pricing` レイアウト ``. It is never translated. `layout: pricing` stays as written where the sentence shows the front matter line.
- **Plain text fields stay plain.** `title:`, `description:` and navigation labels render as text, so a layout name there is the bare word (`built with the pricing layout`).
- **A layout family is its page title.** A group of layouts is named by the title of its Layouts page, with that page's capitalization, in the page language: Page shells, Detail pages, Directory layouts, Marketing pages, Blog and news, Docs extras, Documents (상세 페이지, 문서 확장, マーケティングページ and so on). A page links it on the first mention. A layout in a family is "a Docs extras layout", its page "a Docs extras page"; never "docs-extra", which is the file and stylesheet name.

## Consequences

- A reader can copy a layout's name from any language into `layout:`, and a family name matches the sidebar entry it points to.
- The rule is checked by review, not a test: telling a layout name from the same English word ("blog", "news", "search") needs a reader.
- Existing pages follow it where D39 found drift; other pages move to it when next edited.
