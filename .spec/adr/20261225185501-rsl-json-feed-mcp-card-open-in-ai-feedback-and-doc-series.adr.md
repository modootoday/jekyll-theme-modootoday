---
id: adr:modootoday/20261225185501
title: RSL 1.0, JSON Feed 1.1, MCP server card, Open in AI links, BYO feedback widget, and doc series
status: active
created: 2026-12-25T18:55:00Z
updated: 2026-12-25T18:55:00Z
rel:
  governs: [_layouts/rsl.html, _layouts/json-feed.html, _layouts/mcp-card.html, _layouts/robots.html, _layouts/doc.html, _includes/modootoday/doc, _includes/modootoday/meta, _includes/modootoday/page-meta.html, assets/js/modootoday/doc/feedback.js, lib/modootoday/check]
  depends_on: [adr:modootoday/20261219133600, plan:modootoday/20261225185500, sot:modootoday/technical-standards, sot:modootoday/md-components]
---

# RSL 1.0, JSON Feed 1.1, MCP server card, Open in AI links, BYO feedback widget, and doc series

## Context

Comparing `v2.7.0` against Mintlify, Fumadocs, Chirpy, and 2026 web standards highlights five small, high-leverage gaps that fit cleanly into a non-breaking `2.x` minor:

1. No machine-readable RSL 1.0 license file (`rsl.xml`) or `robots.txt` `License:` directive.
2. No JSON Feed 1.1 (`layout: json-feed`) or static `.well-known/mcp.json` discovery document (`layout: mcp-card`).
3. `page-actions` lacks opt-in one-click "Open in Claude / ChatGPT / Perplexity" links pointing at the page's Markdown twin URL.
4. `modootoday.feedback` only supports static GitHub issue links; there is no tracker-free BYO HTTPS endpoint widget.
5. `series:` and `reading_time` work on `post` layouts, but documentation guides lack opt-in `series:` / `doc_reading_time` and Korean character-rate calibration.

## Decision

1. **RSL 1.0 (`_layouts/rsl.html` + `robots.html` `license:`)**:
   - Emit valid XML under `xmlns="https://rslstandard.org/rsl"` with `xml_escape`, supporting `contents:` (defaulting to `/`), `permits`/`prohibits` (`ai-train`, `ai-input`, `ai-index`, `search`, `ai-all`), `payment` (`free|attribution|crawl|training|use|subscription|purchase`, `standard`, `custom`), `copyright`, and `terms`.
   - Extend `_layouts/robots.html` with `license:` (auto-detecting a `layout: rsl` page if unset, `false` to disable), emitting `License: <https://...>` with CR/LF stripped.
2. **JSON Feed 1.1 (`_layouts/json-feed.html`)**:
   - Emit valid `https://jsonfeed.org/version/1.1` JSON (`jsonify`) with `title`, `home_page_url`, `feed_url`, `description`, `language`, and `items` (filtered by optional `lang:`/`limit:`, default `20`).
3. **Static MCP Server Card (`_layouts/mcp-card.html`)**:
   - Emit `.well-known/mcp.json` (`protocol_version`, `server_name`, `endpoint`, `transport`, `capabilities`, `resources`, `skills_url`, `documentation_url`) with `jsonify`; update well-known allowlist checks and require `.well-known` in `_config.yml` `include`.
4. **Opt-in `page_actions.open_in`**:
   - Allow `modootoday.page_actions` to be `true`, `false`, or `{ open_in: [claude, chatgpt, perplexity] }` (default off). When `mt_twin` exists, emit static `rel="noopener noreferrer" target="_blank"` links encoding the absolute Markdown twin URL prompt (zero JS, strict CSP).
5. **BYO HTTPS Feedback Widget (`modootoday.feedback.endpoint` + `feedback.js`)**:
   - Extend `modootoday.feedback` with optional `endpoint:` (`https://` only) and `comment:` (`bool`). Keep static links as no-JS fallback.
   - `assets/js/modootoday/doc/feedback.js` progressively enhances `.mt-page-feedback` using `createElement`/`textContent` only (zero `innerHTML`, Trusted Types clean), sends JSON `{url, title, helpful, comment?}` via `POST`, disables controls after success, and announces status via `aria-live="polite"`.
6. **Doc `series:`, `doc_reading_time`, and Korean calibration**:
   - Calibrate `ko` character-based reading speed (`400` chars/min) in `_includes/modootoday/blog/reading-time.html`.
   - Support `series:` / `series_order:` across `site.pages` (same `lang`) via `_includes/modootoday/pages/doc-series.html` (`_includes/modootoday/doc/` is at 12/12) and opt-in `doc_reading_time: true` in `_layouts/doc.html` without duplicating `post.html` / `news-article.html` headers.
7. **Governance & Checks**:
   - Keep `lib/modootoday/check/config/keys/pages/` at 12 files by extending `feedback.rb` and `content.rb`, and extending `appearance/switches.rb` for `page_actions`.
   - Place `rsl.rb`, `json_feed.rb`, and `mcp_card.rb` validators inside `lib/modootoday/check/layouts/well_known/`.
   - Add 7 new i18n keys across all 30 `i18n/*.yml` catalogs.

## Consequences

All additions are strictly opt-in, strict-CSP safe, Trusted Types clean, and compatible with both Classic GitHub Pages (Track A) and Actions/Jekyll 4 (Track B).
