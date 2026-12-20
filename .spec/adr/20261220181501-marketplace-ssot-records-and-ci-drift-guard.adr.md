---
id: adr:modootoday/20261220181501
title: Single-source marketplace record generation and CI drift guard
status: active
created: 2026-12-20T18:15:01Z
updated: 2026-12-20T20:05:00Z
rel:
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261219135600]
  governs: [lib/modootoday/stubs, script/starters/templates, docs, example/starters.yml]
---

# Single-source marketplace record generation and CI drift guard

## Context

After adopting Static Agent Marketplace `0.1.0-draft` in the `marketplace` starter, sites maintain two parallel sources: `_marketplace/` (canonical SAM Input B input generating `_data/agent_marketplace.json`) and separate `_data/plugins.json` / `_data/skills.json` files for `modootoday-stubs --records`. They also declare manual per-page `defaults:` entries so `plugins/*.md` and `skills/*.md` carry `marketplace_plugin:` and `marketplace_skill:` for discovery links and `SoftwareApplication` JSON-LD. In addition, starter `pages.yml` checks built outputs without running `modootoday-marketplace . --check`, allowing source-to-artifact drift to slip past pull requests.

## Decision

1. **Direct `_data/agent_marketplace.json` record source**: Add an optional `list:` key on `modootoday.records.<set>` (resolving `data[list]`, else `data["items"]`, else `data[<set>]` on map files) and default `key:` and `title:` to `name` when `data: agent_marketplace` (keeping existing `_data/*.json` / `.yml` record lists working unchanged). When a record originates from `_data/agent_marketplace.json`, emit `marketplace_plugin: <name>` (for `plugins`) or `marketplace_skill: <name>` (for `skills`) directly in the generated stub front matter, eliminating duplicate `_data` lists and manual `defaults:` blocks. In `_includes/modootoday/records/facts.html`, render map values exposing `.name` (such as SAM `author: {name, url}`) with safe URL validation via `records/url.html`.
2. **Marketplace CI drift guard**: In `script/starters/templates/pages.yml.erb`, emit a `modootoday-marketplace . --check` step when `mt["marketplace"]` is configured and `theme.version >= 1.15.0` (so `v1.14.0`-pinned starters stay drift-free until updated), failing pull requests fast when `_marketplace/` changes without regenerating canonical artifacts. Keep classic GitHub Pages compatibility (no `.nojekyll`, `include-hidden-files: true` preserved).
3. **Reference adoption across starters**: Opt into `modootoday.webmcp`, `layout: sitemap`, `layout: schemamap`, and `layout: schema-feed` in reference starter configurations where helpful, and wire `modootoday-stubs --source-revs` verification into the docs site workflow.

## Consequences

- Marketplace sites keep `_marketplace/` as their single source of truth for SAM artifacts, listing pages, `<head>` discovery links, and `SoftwareApplication` JSON-LD.
- Pull requests that modify `_marketplace/` without running `modootoday-marketplace . --write` fail immediately in CI.
- Existing non-marketplace sites and legacy `_data/*.json` record configs keep identical output bytes.
