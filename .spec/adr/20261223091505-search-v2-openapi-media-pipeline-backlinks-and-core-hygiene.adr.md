---
id: adr:modootoday/20261223091505
title: Search v2 enhancements, OpenAPI docs, media/OG pipeline, backlinks, changelog feed, and core cap hygiene
status: active
created: 2026-12-23T09:15:05Z
updated: 2026-12-23T09:15:05Z
rel:
  governs: [assets/js/modootoday/chrome, _includes/modootoday/search, _includes/modootoday/assets/registry.html, _layouts, script, lib/modootoday/check]
  depends_on: [adr:modootoday/20261219133603, adr:modootoday/20261222021005, adr:modootoday/20261104053143]
---

# Search v2 enhancements, OpenAPI docs, media/OG pipeline, backlinks, changelog feed, and core cap hygiene

## Context

`adr:modootoday/20261219133603` delivered per-language search shards with heading anchors, and `adr:modootoday/20261222021005` added the opt-in command palette dialog. Several high-value opt-in capabilities remain open before Stage 4 (`v2.0.0`): richer search relevance and filtering, static API docs from OpenAPI specs, build-time modern image/OG card generation, internal backlinks, a dedicated changelog feed, and reclaiming headroom in the core stylesheet (`5760` B gzip cap).

## Decision

All additions in Stage 3 (`v1.24.0`) are opt-in, dual-stack compatible (classic GitHub Pages + Jekyll 4), strict-CSP clean, and Trusted Types clean:

1. **Search v2 enhancements**: add opt-in fuzzy matching (bounded edit distance), site-defined synonym map (`modootoday.search.synonyms`), weighted title/heading/body ranking, and facet filters (section, tag, version). Keep lazy-loaded under explicit gzip caps in `_includes/modootoday/assets/registry.html` and split helper code into modules well under 150 lines.
2. **OpenAPI static generator**: add a zero-plugin CLI generator (`modootoday-stubs` subcommand or standalone stdlib script) converting a committed OpenAPI 3.1 JSON/YAML file into static `md-components v1`-compliant reference pages (endpoints, parameters, schemas, status codes) checked by `modootoday-check`.
3. **Build-time AVIF/WebP and OG social cards**: provide an optional CLI/GitHub Actions workflow recipe generating AVIF/WebP `<picture>` sources and deterministic per-page OG social preview PNG/WebP images outside the Ruby runtime, preserving zero-plugin classic GitHub Pages compatibility.
4. **Build-time backlinks**: add an opt-in Liquid include emitting "Linked from" backlinks across site pages/posts using exact URL matching (zero JS, strict CSP clean, disabled by default to avoid build-time cost on sites that do not opt in).
5. **Changelog feed**: add an opt-in `layout: changelog-feed` (Atom RFC 4287) generating a release feed directly from changelog entries without external plugins.
6. **Core stylesheet cap hygiene**: audit `_sass/modootoday/base/` and `assets/css/modootoday.scss` to move rarely used rules to context sheets where backwards-compatible, document measured gzip headroom relative to `5760` B, and prepare a clean baseline before Stage 4.

## Consequences

Completes the `1.x` feature roadmap with opt-in, zero-plugin workflows for search, API docs, media, discovery, and release feeds, while creating safe headroom for `v2.0.0`.
