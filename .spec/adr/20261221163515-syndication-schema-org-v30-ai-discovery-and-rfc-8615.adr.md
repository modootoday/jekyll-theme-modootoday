---
id: adr:modootoday/20261221163515
title: Syndication, Schema.org v30, AI discovery, and RFC 8615 conformance
status: active
created: 2026-12-21T16:35:15Z
updated: 2026-12-21T17:05:37Z
rel:
  governs: [_layouts, _includes/modootoday, assets/js/modootoday/chrome, lib/modootoday/check]
  depends_on: [sot:modootoday/technical-standards, adr:modootoday/20261219135600, adr:modootoday/20261219144501]
---

# Syndication, Schema.org v30, AI discovery, and RFC 8615 conformance

## Context

The standards audit found Edge/conformance gaps across Atom RFC 4287 feeds, Podcast RSS 2.0, Schema.org v30 `Quantity` and `.jsonl` validation, ISO 8601 calendar dates, `robots.html` `schemamap` auto-discovery, URL attribute escaping, WebMCP `toolautosubmit` targeting external search fallback engines, duplicate `llms.txt` `<link>` relations on marketplace sites, an overly narrow `FORBIDDEN_WK` denylist for RFC 8615, Dart-only Sass module call detection, and a stale WCAG SC 4.1.1 comment.

## Decision

1. Escape `href` attributes in `_layouts/feed.html`, compute max `<entry><updated>` for `<feed><updated>`, fall back to `last_modified_at` in `_layouts/podcast-feed.html` `<lastBuildDate>` with an empty-array guard, and add RFC 4287 / RSS 2.0 structural checks to `lib/modootoday/check/build/feeds.rb`.
2. Validate real ISO 8601 calendar dates via `Date.iso8601` in `lib/modootoday/schema/rules.rb`, include `Quantity` base class and `Schema.type?` checks in `schema_feeds.rb`, detect explicit Article subtypes in `_layouts/schema-feed.html`, auto-discover `layout: schemamap` in `_layouts/robots.html` with CRLF/`https://` guard, and escape URL attributes in `_includes/modootoday/seo/hreflang.html` and `_includes/modootoday/head-meta.html`.
3. Restrict WebMCP `toolautosubmit` in `_includes/modootoday/pages/search-form.html` to same-origin form actions only; switch `doc.mtWebmcpRegistered` to a `WeakSet` and support `AbortController` cleanup in `assets/js/modootoday/chrome/webmcp.js`.
4. Avoid duplicate conflicting `llms.txt` `<link>` elements when `_includes/modootoday/seo/marketplace.html` emits the ordered SAM `0.1.0-draft` §9 links (suppressing redundant `rel="describedby"` on those pages only so `llms.txt` v2 applies everywhere else and SAM §9 stays byte-exact).
5. Replace the 3-item `FORBIDDEN_WK` denylist in `lib/modootoday/check/build/marketplace/` with an IANA + SAM `.well-known/` allowlist (constant stored in `paths.rb` to keep `checker.rb <= 150` lines) and enforce `https://` origin check on `siteUrl`.
6. Detect Dart-only Sass module calls (`math.`, `color.`, `list.`, `map.`, `string.`, `selector.`, `meta.`) in `lib/modootoday/check/source/stylesheets.rb`, and update the removed WCAG SC 4.1.1 comment in `lib/modootoday/check/page/a11y/content.rb`.

## Consequences

Aligns syndication, structured data, WebMCP safety, AI discovery, RFC 8615 `.well-known/`, and Sass portability checks with pinned technical standards without breaking `1.x` or SAM `0.1.0-draft` conformance.
