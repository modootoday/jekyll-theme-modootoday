---
nav_order: 20
title: Multi-repository static publishing
description: Combine OpenAPI reference pages, changelog Atom feeds, and build-time backlinks across repositories in one static GitHub Pages build.
last_modified_at: 2026-12-23T22:27:27+00:00
---
# Multi-repository static publishing

Keep documentation sites zero-plugin by generating static `md-components v1` pages from committed specs before running Jekyll.

## 1. Generate OpenAPI reference pages

Run the stdlib-only OpenAPI generator from `modootoday-stubs` against a committed OpenAPI 3.1 JSON or YAML specification:

```sh
modootoday-stubs . --openapi=openapi.yaml --out=docs/api --write
modootoday-stubs . --openapi=openapi.yaml --out=docs/api --check
```

Commit generated `.md` files (or regenerate in Actions) and validate them with `modootoday-check SRC _site --twins`.

## 2. Publish a changelog Atom feed

Add a stub page using `layout: changelog-feed` (a thin wrapper over `layout: feed` defaulting to `feed_source: data`):

```yaml
---
layout: changelog-feed
permalink: /changelog.xml
---
```

The layout emits RFC 4287 Atom XML without external plugins and is excluded from `layout: sitemap`.

## 3. Enable build-time backlinks

Turn on `modootoday.backlinks: true` under `_config.yml` to list internal "Linked from" pages across `site.pages` and `site.posts` with zero JavaScript and strict CSP compliance. It stays off by default to avoid extra build time on sites that do not need it.

See [Configuration](../../guides/configuration.md) and [CLI reference](../../reference/cli.md).
