---
id: plan:modootoday/20261219133605
title: 1.14 closes the post-1.13 SEO, AEO, GEO, and search gaps
status: draft
created: 2026-12-19T13:36:05Z
updated: 2026-12-19T13:36:05Z
rel:
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261219133601, adr:modootoday/20261219133602, adr:modootoday/20261219133603, adr:modootoday/20261219133604]
  evidence: [audit:modootoday/20261216215241, research:modootoday/20261216220134, research:modootoday/20261217114126]
  governs: [_layouts, _includes/modootoday, assets/js/modootoday, lib/modootoday, docs, example/starters.yml]
---

# 1.14 closes the post-1.13 SEO, AEO, GEO, and search gaps

## Goal

Execute the post-1.13.0 improvements under Spec-First governance (`adr:modootoday/20261219133600`), landing every work package through small, tested pull requests to `main` on both `github-pages` and `jekyll4` stacks. Do not create a release, tag, or RubyGems publish without explicit operator approval at the final gate.

## Work packages

### WP0: Spec-First lock and baseline

- Commit and merge `adr:modootoday/20261219133600` through `adr:modootoday/20261219133604` and this plan before editing theme code.
- Confirm `specfold check`, `specfold guard public-surface`, `test/project/spec_ids_test.rb`, and `script/hooks/pre-push` pass on clean `main`.

### WP1: P0 SEO and AEO fixes (`adr:modootoday/20261219133601`, `adr:modootoday/20261219133602`)

- Emit `Person` `mainEntity` on `layout: author` and `layout: profile`, and link article `author` nodes to the on-site `@id`.
- Add `publisher.same_as` entries in `docs/_config.yml`.
- Add `data-nosnippet` to non-body chrome containers and implement opt-in `nosnippet: true` on `sections:` with checker validation.
- Add `modootoday.robots.image_preview` opt-in site config key.
- Author real `summary:` and `sources:` blocks on core docs guides (`en`, `ko`, `ja`).
- Promote `adr:modootoday/20261219133601` and `adr:modootoday/20261219133602` from `draft` to `active` upon merge.

### WP2: Search v2 (`adr:modootoday/20261219133603`)

- Implement per-language search shards and Liquid-extracted `h2`/`h3` heading anchors.
- Update client search JS, enforce gzip byte caps in `_includes/modootoday/assets/registry.html`, and add checker validation.
- Benchmark docs build time and shard sizes on both `github-pages` and `jekyll4`; verify strict CSP and axe zero violations.
- Promote `adr:modootoday/20261219133603` to `active`.

### WP3: GEO `llms` shards and well-known alias (`adr:modootoday/20261219133604`)

- Implement opt-in `llms-<section>.txt` shards linked from `llms.txt` and enable on the docs site so each shard fits typical agent fetch limits.
- Add opt-in `/.well-known/llms.txt` stub support in `modootoday-stubs` and checks in `modootoday-check`.

### WP4: Opt-in `layout: sitemap` and translation-lag notice (`adr:modootoday/20261219133604`)

- Implement Liquid-only `layout: sitemap` (`<lastmod>`, reciprocal `xhtml:link` hreflang, `<image:image>`, automatic exclusion of `noindex`/`mt_status_page`/`sitemap: false`).
- Implement reader-facing translation-lag notice using `source_rev`, localized in `i18n/`, marked `data-nosnippet`.
- Promote `adr:modootoday/20261219133604` to `active`.

### WP5: Verification and release gate

- Run full CI matrix (`github-pages`, `jekyll4`, `jekyll39`), `npm test`, `modootoday-check --twins --rich-results` (0 errors, 0 `ProfilePage` warnings), Lighthouse budget check, and visual regression review.
- Record starter-repo follow-ups (enabling `image_preview: large` on `blog`/`newsroom` and adopting new shards after `1.14.0` ships).
- Stop and request explicit operator approval before `script/release-prep 1.14.0`, tagging, or publishing.

## Out of scope for 1.14

- Code line marks and script-free `<details>` tabs (held for 2.0 per `adr:modootoday/20261216141824`).
- Versioned docs, analytics, comments, and OpenAPI generators.
- Cloudflare edge `Accept: text/markdown` negotiation (documented as a separate edge recipe if requested).
