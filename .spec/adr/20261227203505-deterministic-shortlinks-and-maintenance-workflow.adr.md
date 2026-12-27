---
id: adr:modootoday/20261227203505
title: Deterministic shortlinks (--shortlinks), maintenance workflow, and starter dogfooding
status: active
created: 2026-12-27T20:35:00Z
updated: 2026-12-27T20:45:00Z
rel:
  governs: [lib/modootoday/stubs/precompute/shortlinks.rb, lib/modootoday/stubs/cli.rb, _includes/modootoday/doc/page-actions.html, assets/js/modootoday/content/code-copy.js, docs/recipes]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions, adr:modootoday/20261227073001]
---

# Deterministic shortlinks (`--shortlinks`), maintenance workflow, and starter dogfooding

## Context

1. Long nested documentation URLs change during IA refactors; teams want deterministic, immutable `/s/<id>/` static redirects that work on both classic GitHub Pages and Actions without plugins.
2. Static sites benefit from a zero-cost scheduled maintenance workflow that flags stale image dimensions, timestamps, source revisions, and AAA score regressions via pull requests.
3. None of the 14 starters yet exercise `v2.13.0` opt-in features (`_data/image_dims.yml`, `css: compact`, collapsible `c: filetree`, `backlinks_graph: global`, inline static MathML).

## Decision

1. Add `lib/modootoday/stubs/precompute/shortlinks.rb` (`<= 140L`) and wire `--shortlinks` into `lib/modootoday/stubs/cli.rb` (`<= 150L`):
   - Scan published Markdown pages (skipping `redirect`, `error`, `twin`, `sitemap: false`, `.well-known/`, `_site`, `vendor`, `node_modules`).
   - Derive ID from explicit front matter `short_id:` (`/^[a-z0-9][a-z0-9-]{1,31}$/`) or first 8 hex chars of `SHA256(canonical_url)`, failing on collisions.
   - Emit static `layout: redirect` stubs at `s/<id>/index.html` (`sitemap: false`, `search: false`, `twin: false`) and `_data/shortlinks.yml`, supporting preview, `--write`, `--check`, `--json`, and `--quiet`.
2. Add an optional `"Copy short link"` button in `_includes/modootoday/doc/page-actions.html` (handled in `code-copy.js` within gzip cap) whenever `site.data.shortlinks[page.url]` exists.
3. Document and provide an opt-in weekly static maintenance workflow recipe checking `--image-dims --check`, `--last-modified --source-revs --check`, and `modootoday-check --aaa`.
4. During the `v2.14.0` starter sync, adopt `v2.13.0` features across five representative starters (`docs`, `landing`, `saas`, `help-center`, `print`).

## Consequences

- Sites get plugin-free immutable `/s/<id>/` share URLs and automated drift checks, while five starters actively guard `v2.13.0` features in CI.
