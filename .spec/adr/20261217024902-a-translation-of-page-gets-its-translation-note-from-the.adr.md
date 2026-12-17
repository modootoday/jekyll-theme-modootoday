---
id: adr:modootoday/20261217024902
title: A translation_of page gets its translation note from the layout
status: active
created: 2026-12-17T02:49:02Z
updated: 2026-12-17T02:49:02Z
rel:
  governs: [_includes/modootoday/doc]
---

# A translation_of page gets its translation note from the layout

## Context

The audit after 1.12.0 (D27) found the "this page is a translation" note on some Korean and Japanese docs pages and not on others, at three different positions, in several wordings: each is a hand-written alert in the page body. A site that translates its pages has the same problem, and the theme already knows both ends of the link (the page's language and its original through `ref:` or the language prefix).

## Decision

- Front matter `translation_of: true` prints a note alert right under the page's `h1` in the `doc` layout (and the layouts built on it, such as `page` and `post`). The original is the default-language page with the same `ref:`, else the page at this URL without its `/<lang>` prefix; nothing prints when that page does not exist or the page is in the default language. A site path (`translation_of: /guides/start/`) names the original instead.
- The text is the new catalog key `translation.note`, whose `[original]` placeholder becomes a link (with `hreflang`) labelled `translation.original`; both are in all 23 catalogs, and a site overrides them in `_data/i18n/<lang>.yml`. The wording names no language, so it fits any default language.
- The note is the same `blockquote.mt-callout-note` an alert renders, with `data-part="translation"`.
- Opt-in per page or through `defaults`, so pages with a hand-written note do not show it twice; the docs site sets it on its translated pages that had no note and keeps its hand notes until those pages are next edited.

## Consequences

- One string per language replaces a sentence per page, and its position no longer depends on the author.
- A page that sets the key and keeps a hand-written note shows two notes; the translate-site guide says to remove one.
- Posts found only by their URL prefix are not looked up (the existence check reads pages); a post gives `ref:` or a path.
