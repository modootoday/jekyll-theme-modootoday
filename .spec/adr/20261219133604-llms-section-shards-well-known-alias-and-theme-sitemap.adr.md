---
id: adr:modootoday/20261219133604
title: llms section shards, well-known alias, and opt-in theme sitemap
status: draft
created: 2026-12-19T13:36:04Z
updated: 2026-12-19T13:36:04Z
rel:
  governs: [_layouts/llms.html, _layouts/llms-full.html, _includes/modootoday/markdown, lib/modootoday/stubs, lib/modootoday/check/config/keys/pages/llms.rb]
  depends_on: [adr:modootoday/20261217005550]
  evidence: [research:modootoday/20261216220134]
---

# llms section shards, well-known alias, and opt-in theme sitemap

## Context

Three gaps limit GEO and international SEO in 1.13.0:

1. The docs site's `llms-full.txt` has grown to ~444 KB (~5,911 lines), exceeding the single-fetch truncation limits of many LLM and MCP agents. There is also no `/.well-known/llms.txt` discovery alias.
2. `jekyll-sitemap` cannot emit `xhtml:link` hreflang alternates or `<image:image>` tags, and it only omits the root `404` page automatically, requiring manual `sitemap: false` flags on localized error pages.
3. Translated pages track `source_rev` in CI, yet readers see no notice when a translation lags behind its default-language source.

## Decision

- **Section-scoped `llms` shards:** Add opt-in section shards (`llms-<section>.txt`, configured via `modootoday.llms` and linked from `llms.txt`) so agents can fetch only the section they need without truncating `llms-full.txt`. Keep `llms-full.txt` intact for backwards compatibility.
- **`/.well-known/llms.txt` alias:** Extend `modootoday-stubs` with an opt-in alias stub pointing to or mirroring `llms.txt` at `/.well-known/llms.txt`, verified by `modootoday-check`.
- **Opt-in `layout: sitemap`:** Provide a Liquid-only `sitemap.xml` layout that emits `<lastmod>`, reciprocal `xhtml:link` hreflang alternates, and `<image:image>` entries while automatically excluding `noindex`, `mt_status_page`, and `sitemap: false` pages. Keep `jekyll-sitemap` fully supported and default in 1.x so existing sites see no unrequested change.
- **Reader-facing translation-lag notice:** Add an opt-in notice on translated pages when `source_rev` trails the default-language source commit, driven by static build data or stub metadata, localized in `i18n/`, marked `data-nosnippet` per `adr:modootoday/20261219133602`, and using zero inline scripts.

## Consequences

Agents can fetch right-sized documentation shards, multilingual sites gain richer sitemaps without leaving classic GitHub Pages, and readers know when a translated page is behind its English source. All additions remain opt-in in 1.x.
