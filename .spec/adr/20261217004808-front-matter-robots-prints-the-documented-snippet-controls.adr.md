---
id: adr:modootoday/20261217004808
title: "Front matter robots: prints the documented snippet controls as one robots meta"
status: active
created: 2026-12-17T00:48:08Z
updated: 2026-12-17T00:48:08Z
rel:
  governs: [_includes/modootoday/meta]
---

# Front matter robots: prints the documented snippet controls as one robots meta

## Context

A page could only ask for `noindex` (front matter `noindex: true`, a layout with `mt_noindex`, a showcase build). Google's robots meta also takes snippet controls, which AI Overviews and AI Mode follow like any snippet (research 20261216220134, sections 3.1 and 3.4): `nosnippet`, `max-snippet`, `max-image-preview`, `max-video-preview`, `noarchive` and `unavailable_after`. Crawler-specific tokens such as `noai` are not documented by any search engine.

## Decision

- Front matter `robots:` is a map with the keys `noindex`, `index` (false is noindex), Google's other documented rules `nofollow`, `noimageindex`, `notranslate`, `indexifembedded`, `none` and `all` (each printed when true), `nosnippet`, `max_snippet`, `max_image_preview` (`none`, `standard`, `large`), `max_video_preview`, `noarchive` and `unavailable_after` (a date). `_includes/modootoday/meta/robots.html` prints them, with the existing noindex sources, as one `<meta name="robots">` in that order; no directive means no tag.
- Only these directives are printed. Other keys and values print nothing, and `modootoday-check` reports them as errors, so a typo is not silent.
- Part of a page is kept out of snippets with the `data-nosnippet` attribute, which only a layout or include can write; page bodies stay plain Markdown.
- A site default comes from Jekyll `defaults:`; there is no `modootoday` key for it.

- `noindex: true`, the flag sample pages already use, adds `data-mt-sample` to the tag, so the checker's sample-link rules apply to sample pages and not to a real page with `robots: {noindex: true}`.

## Consequences

- A page can limit or drop its snippet and preview in Google and Bing without a plugin.
- Pages whose robots meta held only `noindex` print the same tag as before.
