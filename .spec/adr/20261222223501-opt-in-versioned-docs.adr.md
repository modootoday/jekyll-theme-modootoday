---
id: adr:modootoday/20261222223501
title: Opt-in versioned docs via Liquid prefix matching and per-version navigation
status: active
created: 2026-12-22T22:35:01Z
updated: 2026-12-22T23:35:00Z
rel:
  governs: [_includes/modootoday/versions, _includes/modootoday/site/nav.html, _includes/modootoday/doc/sidebar.html, _includes/modootoday/doc/translation-place.html, _includes/modootoday/meta/robots.html, _includes/modootoday/search.json, _layouts/default.html, _layouts/sitemap.html, _sass/modootoday/components/core/chrome/_nav.scss, lib/modootoday/check/config/keys/pages/versions.rb]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261219133604, adr:modootoday/20261222021005]
---

# Opt-in versioned docs via Liquid prefix matching and per-version navigation

## Context

`adr:modootoday/20261222021005` deferred versioned documentation out of `v1.19.0` because supporting multiple documentation versions on static Jekyll sites touches navigation, canonical/indexing directives, sitemaps, search scoping, and older-version notices. Sites that publish versioned docs need a non-breaking, Liquid-only opt-in design that runs identically on classic GitHub Pages and Jekyll 4 with zero client-side JavaScript required.

## Decision

1. Add opt-in `modootoday.versions` configuration in `_config.yml`:
   - `current`: required string matching an `id` in `list`.
   - `switcher`: optional `header` (default), `sidebar`, or `false`.
   - `noindex_older`: optional boolean (default `true`).
   - `search_older`: optional boolean (default `false`).
   - `list`: required non-empty list of `{id, label, path, status, nav}` entries where `path` is a site-local directory prefix starting and ending with `/` or an `https://` archive URL, `status` is one of `current`, `maintenance`, `eol`, or `preview`, and `nav` optionally names a `_data/nav/<name>[-<lang>].yml` file.
2. Resolve the active version in Liquid (`_includes/modootoday/versions/resolve.html`) by explicit front matter `version:` first, else by longest matching site-local `path` prefix after stripping a non-default `/<lang>/` prefix. Sites without `modootoday.versions` incur no output change and exit immediately.
3. Provide a zero-JS `<details class="mt-ver mt-menu">` switcher (`_includes/modootoday/versions/switch.html`) reusing existing `menu.js` behavior and `mt_page_urls` sibling matching (falling back to that version's root path or linking directly to external `https://` archive URLs).
4. Place a `data-nosnippet` callout notice (`_includes/modootoday/versions/note.html`, `data-part="version"`) in the same slot as the translation note (`doc/translation-place.html`) for non-current versions (`warning` for older versions, `note` for `preview`), linking to the equivalent `current` page or root.
5. Support per-version `nav:` override in `_includes/modootoday/site/nav.html` while preserving `-<lang>` localized navigation files.
6. When `noindex_older` is not `false`, emit `, noindex` in `meta/robots.html` (without `data-mt-sample`) and exclude non-current versions from `layout: sitemap`, unless the page explicitly overrides `noindex: false` or `robots.index: true`.
7. Exclude non-current versions from `_includes/modootoday/search.json` unless `search_older: true`, and support optional `include.version` / `page.version` scoping for per-version search index stubs.
8. Validate every key, uniqueness constraint, path shape, and `current` reference in `lib/modootoday/check/config/keys/pages/versions.rb`.

## Consequences

- Sites that omit `modootoday.versions` build identically to `1.19.0`.
- Sites opting into versioned docs get accessible switching, per-version navigation, older/preview notices, safe SEO defaults, and scoped search using Liquid only.
- Existing `md-components v1` body rules and strict CSP invariants remain unchanged.
