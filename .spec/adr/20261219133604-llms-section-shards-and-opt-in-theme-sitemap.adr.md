---
id: adr:modootoday/20261219133604
title: llms section shards, opt-in theme sitemap, and translation-lag notice
status: active
created: 2026-12-19T13:36:04Z
updated: 2026-12-19T19:00:00Z
rel:
  governs: [_layouts/llms.html, _layouts/llms-full.html, _includes/modootoday/markdown, lib/modootoday/stubs, lib/modootoday/check/config/keys/pages/llms.rb]
  depends_on: [adr:modootoday/20261217005550, adr:modootoday/20261219135600]
  evidence: [research:modootoday/20261216220134, research:modootoday/20261219144500]
---

# llms section shards, opt-in theme sitemap, and translation-lag notice

## Context

Three gaps limit GEO and international SEO in 1.13.0:

1. The docs site's `llms-full.txt` has grown to ~444 KB (~5,911 lines), exceeding the single-fetch truncation limits of many LLM and MCP agents.
2. `jekyll-sitemap` cannot emit `xhtml:link` hreflang alternates or `<image:image>` tags, and it only omits the root `404` page automatically, requiring manual `sitemap: false` flags on localized error pages.
3. Translated pages track `source_rev` in CI, yet readers see no notice when a translation lags behind its default-language source.

An earlier draft proposed a `/.well-known/llms.txt` alias. That conflicts with RFC 8615 and Static Agent Marketplace `0.1.0-draft` section 5.1 (`adr:modootoday/20261219135600`), which forbids creating unregistered names under `/.well-known/`.

## Decision

- **Section-scoped `llms` shards and `llms.txt` v2 head links:** Add opt-in section shards (`llms-<section>.txt`, configured via `modootoday.llms` and linked from `llms.txt`) so agents can fetch only the section they need without truncating `llms-full.txt`. Keep `/llms.txt` at the site root and keep `llms-full.txt` intact for backwards compatibility. Do not create `/.well-known/llms.txt` or any other unregistered name under `/.well-known/`. Align with `llms.txt` v2 (2026-08-10) by emitting `<link rel="describedby" href="/llms.txt">` when `/llms.txt` exists (alongside `<link rel="alternate" type="text/markdown">` on pages with Markdown twins), and document `/llms.txt` clearly as developer documentation and coding-agent DX rather than a search ranking signal.
- **Opt-in `layout: sitemap`:** Provide a Liquid-only `sitemap.xml` layout that emits `<lastmod>`, reciprocal `xhtml:link` hreflang alternates, and `<image:image>` entries while automatically excluding `noindex`, `mt_status_page`, and `sitemap: false` pages. Keep `jekyll-sitemap` fully supported and default in 1.x so existing sites see no unrequested change.
- **Reader-facing translation-lag notice:** Add an opt-in notice on translated pages when `source_rev` trails the default-language source commit, driven by static build data or stub metadata, localized in `i18n/`, marked `data-nosnippet` per `adr:modootoday/20261219133602`, and using zero inline scripts.

## Consequences

Agents can fetch right-sized documentation shards without violating RFC 8615 or SAM `0.1.0-draft` well-known URI rules, multilingual sites gain richer sitemaps without leaving classic GitHub Pages, and readers know when a translated page is behind its English source. All additions remain opt-in in 1.x.
