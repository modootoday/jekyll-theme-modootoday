---
id: adr:modootoday/20261225185503
title: Starter dogfooding of v2.1 to v2.8 features across live demos
status: draft
created: 2026-12-25T18:55:00Z
updated: 2026-12-25T18:55:00Z
rel:
  governs: [example/docs, example/blog, example/newsroom, example/conference, example/oss]
  depends_on: [adr:modootoday/20261219133600, plan:modootoday/20261225185500, adr:modootoday/20261225185501]
---

# Starter dogfooding of v2.1 to v2.8 features across live demos

## Context

After `v2.7.0`, only `webmcp: true` (`docs` and `marketplace`) is actively enabled across the 14 starter configurations. Newer capabilities shipped between `v2.1.0` and `v2.8.0` (`search.palette`, `page_actions.open_in`, `layout: mcp-card`, `layout: json-feed`, `layout: rsl`, `robots.license`, `indieweb`, `series`, `layout: slides`) remain invisible on the live starter demos.

## Decision

Once `v2.8.0` is live on RubyGems and all 14 starters are updated via `theme-update.yml`, open small, CI-verified adoption PRs in five representative starter repositories:

1. **`docs-starter`**: enable `search.palette: true`, `page_actions: { open_in: [claude, chatgpt, perplexity] }`, add `.well-known/mcp.json` (`layout: mcp-card`) with `include: [.well-known]` (preserving `--twins --byte-exact=api`).
2. **`blog-starter`**: enable `indieweb: true`, add `feed.json` (`layout: json-feed`), and group two existing posts with `series:`.
3. **`newsroom-starter`**: add `rsl.xml` (`layout: rsl`), wire `license:` in `robots.txt`, and add `feed.json` (`layout: json-feed`).
4. **`conference-starter`**: add a speaker slide deck page (`layout: slides`) linked from an existing session.
5. **`oss-starter`**: enable `search.palette: true` and `page_actions: { open_in: [claude, chatgpt] }`.

Each PR must pass its starter CI checks before rebase-merging, followed by `starter-gitlinks.yml` sync on the theme repo, `rake starters:render starters:check` (`no drift`), and live HTTP `200` verification of all new endpoints (`/rsl.xml`, `/feed.json`, `/.well-known/mcp.json`).

## Consequences

Prospective adopters see real, CI-tested demonstrations of modern AI discovery, licensing, IndieWeb, slides, and reader UX features directly in the live starter fleet without bloating every starter with unrelated options.
