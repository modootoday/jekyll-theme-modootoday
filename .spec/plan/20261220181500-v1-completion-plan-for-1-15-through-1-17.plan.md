---
id: plan:modootoday/20261220181500
title: v1.x completion plan covering 1.15 through 1.17
status: archived
created: 2026-12-20T18:15:00Z
updated: 2026-12-21T17:27:26Z
rel:
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261220181501, adr:modootoday/20261220181502, adr:modootoday/20261220181503]
  governs: [_layouts, _includes/modootoday, _sass/modootoday, assets/js/modootoday, lib/modootoday, script/starters, i18n, docs, example/starters.yml]
---

# v1.x completion plan covering 1.15 through 1.17

## Goal

Complete the remaining `1.x` roadmap items, marketplace developer-experience improvements, and non-breaking major-readiness bridges across three sequential minor releases (`1.15.0`, `1.16.0`, `1.17.0`) under Spec-First governance (`adr:modootoday/20261219133600`). Keep `md-components v1` body rules and classic GitHub Pages compatibility intact throughout, and stop for explicit operator approval before every release tag and publish.

## Work packages

### WP0: 1.14 closeout and Spec-First lock (this PR)

- Archive completed plans (`plan:modootoday/20261116084808`, `plan:modootoday/20261216223000`, `plan:modootoday/20261219133605`).
- Update `docs/reference/roadmap.{md,ko.md,ja.md}` to move shipped search-anchor and translation-lag items to `Supported now`, list shipped SEO/AEO/GEO/SAM capabilities, and reflect the `1.15`-`1.17` plan items without banned version strings.
- Commit draft ADRs `adr:modootoday/20261220181501`, `adr:modootoday/20261220181502`, `adr:modootoday/20261220181503`, and this plan.

### 1.15.0 — Agent and marketplace DX (`adr:modootoday/20261220181501`)

- **WP1**: Extend `modootoday-stubs --records` to read `_data/agent_marketplace.json` directly and emit `marketplace_plugin:` / `marketplace_skill:` in generated stubs. Update `marketplace` starter to remove duplicate `_data` lists and manual `defaults:`.
- **WP2**: Add `modootoday-marketplace . --check` to `script/starters/templates/pages.yml.erb` for `mt["marketplace"]` sites, adopt opt-in `modootoday.webmcp`, `layout: sitemap`, `layout: schemamap`, and `layout: schema-feed` on reference starters, wire `modootoday-stubs --source-revs` into docs CI, and promote `adr:modootoday/20261220181501` to `active`.

### 1.16.0 — Roadmap completion (`adr:modootoday/20261220181502`)

- **WP3**: Implement opt-in "Make available offline" page action extending `assets/js/modootoday/pwa/offline.js` with localized labels, strict CSP, and verified gzip caps.
- **WP4**: Implement Liquid-only `c: contributors` and build-time repository figures section with checker validation and docs (`en`/`ko`/`ja`).
- **WP5**: Implement opt-in click-to-load comment facade with zero third-party requests before interaction, CSP/privacy docs, checker guards against auto-loading embeds, and promote `adr:modootoday/20261220181502` to `active`.

### 1.17.0 — Non-breaking major-readiness bridges (`adr:modootoday/20261220181503`)

- **WP6**: Implement `--strict-schema` and `modootoday.schema.strict: true` promoting nested schema warnings to errors; clean up `docs` and all 13 starters to pass with zero strict-mode warnings.
- **WP7**: Publish the legacy-to-`components/<ns>/_<id>.scss` migration map and add `modootoday-check` warnings for site Sass shadowing legacy partial paths.
- **WP8**: Improve `diff` block visual styling, document the opt-in Jekyll 4 line-mark hook, add exclusive `name:` disclosure grouping on `c: accordion`/`details` (preserving `c: tabs` WAI-ARIA contract), and promote `adr:modootoday/20261220181503` to `active`.

## Verification and release gates

- Every PR passes `github-pages`, `jekyll4`, `jekyll39`, `npm test`, `modootoday-check --twins --rich-results`, `specfold check`, `specfold guard public-surface`, and `script/hooks/pre-push`.
- Release tags (`v1.15.0`, `v1.16.0`, `v1.17.0`), `script/release-prep`, RubyGems publishes, and starter follow-up PRs require explicit operator approval before execution.
- Public-surface hygiene: zero internal filesystem paths, temporary folder or worktree names, session names, private emails, or emojis in public files, commits, or PRs.
