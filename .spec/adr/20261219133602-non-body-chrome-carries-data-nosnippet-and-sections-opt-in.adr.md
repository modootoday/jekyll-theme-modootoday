---
id: adr:modootoday/20261219133602
title: Non-body chrome carries data-nosnippet and sections opt in
status: active
created: 2026-12-19T13:36:02Z
updated: 2026-12-19T14:55:00Z
rel:
  governs: [_includes/modootoday, _layouts, lib/modootoday/check/page, docs/guides]
  depends_on: [adr:modootoday/20261217004808, adr:modootoday/20261217053059]
  evidence: [research:modootoday/20261216220134, research:modootoday/20261219144500]
---

# Non-body chrome carries data-nosnippet and sections opt in

## Context

Front matter `robots:` (`adr:modootoday/20261217004808`) controls snippets only at whole-page granularity. Repeated UI chrome (translation notices, showcase banners, page feedback/actions, and navigation sidebars or TOCs) can leak into search and AI answer snippets.

Editorial and news sites also benefit from `max-image-preview:large` for Google Discover, while existing 1.x sites must not receive unexpected meta changes without opting in. Finally, the answer-first `summary:` and `sources:` blocks added in `adr:modootoday/20261217053059` are not yet exercised on core documentation guides.

## Decision

- Add `data-nosnippet` strictly on Google-supported `<span>`, `<div>`, or `<section>` elements to non-body chrome containers across theme includes: translation note, showcase banner, page feedback and action rows, sidebar, and TOC.
- Support `nosnippet: true` as an optional flag on `sections:` entries, rendering `data-nosnippet` on the generated section wrapper. Validate the key in `modootoday-check` while keeping `RULES.md` (`md-components v1`) Markdown unchanged.
- Add an opt-in site config key `modootoday.robots.image_preview` (`none`, `standard`, or `large`), left unset by default in 1.x. When set, emit the corresponding `max-image-preview:<value>` directive through `_includes/modootoday/meta/robots.html` unless the page overrides it via front matter `robots:`. Enable `large` on the docs site and `blog`/`newsroom` starters after release.
- Author real `summary:` and `sources:` blocks on core documentation guides (starting with `guides/structured-data` and `guides/install` in English, Korean, and Japanese) to validate AEO/GEO output end-to-end.

## Consequences

Search and AI answer engines receive cleaner body-only excerpts without losing crawlability or page indexing. All new directives stay opt-in or strictly scoped to non-body chrome, preserving backward compatibility and strict CSP.
