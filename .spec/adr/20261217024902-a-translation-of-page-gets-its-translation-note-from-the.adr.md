---
id: adr:modootoday/20261217024902
title: A translation_of page gets its translation note from the layout
status: active
created: 2026-12-17T02:49:02Z
updated: 2026-12-17T19:37:17Z
rel:
  governs: [_includes/modootoday/doc, _layouts/default.html]
---

# A translation_of page gets its translation note from the layout

## Context

The audit after 1.12.0 (D27) found the "this page is a translation" note on some Korean and Japanese docs pages and not on others, at three different positions, in several wordings: each is a hand-written alert in the page body. A site that translates its pages has the same problem, and the theme already knows both ends of the link (the page's language and its original through `ref:` or the language prefix).

## Decision

- Front matter `translation_of: true` prints a note alert right under the page's `h1`, or after the hero that holds it (adr:modootoday/20261217133252), in every layout built on `default`, once. The original is the default-language page, post or collection document with the same `ref:`, else the one at this URL without its leading `/<lang>/` (matched in any case, so `/pt-br/` serves `pt-BR`); nothing prints when it does not exist, when it is the page itself, or on a default-language page. A site path (`translation_of: /guides/start/`) names the original instead; the string `"true"` counts as `true`.
- The text is the new catalog key `translation.note`, whose `[original]` placeholder becomes a link (with `hreflang`) labelled `translation.original`; both are in all 23 catalogs, and a site overrides them in `_data/i18n/<lang>.yml`. The wording names no language, so it fits any default language.
- The note is the same `blockquote.mt-callout-note` an alert renders, with `data-part="translation"`.
- The page's Markdown twin and its section of `llms-full.txt` carry the same text as a GFM note alert (`> [!NOTE]`) after the summary line and before the body, the link pointing at the original's site URL; `modootoday-check --twins` accepts that note on a `translation_of` page.
- Opt-in per page or through `defaults`, so pages with a hand-written note do not show it twice. The docs site sets it on every Korean and Japanese page that has an English original and is not a redirect, whatever its layout; `test/system/docs/rules.rb` fails on such a page without the key and on any Korean or Japanese Markdown file with a hand-written note, and reports a page whose layout chain prints no note.

## Consequences

- One string per language replaces a sentence per page, and its position no longer depends on the author.
- A page that sets the key and keeps a hand-written note shows two notes; the translate-site guide says to remove one.
- Looking up a post or document by `ref:` or URL takes one pass over the documents, only on pages that set the key and whose original is not a page.
