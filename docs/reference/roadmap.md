---
nav_order: 50
title: Roadmap
description: What the theme supports today, which stacks it runs on, and the themes of the work planned next.
last_modified_at: 2027-01-02T06:11:34+00:00
---
# Roadmap

## Supported now

### Core platform

- Every component on the [Components](../components/index.md) page, in light and dark mode, from inline text to page sections and site chrome.
- Every layout in [Public API](api.md#layouts): `doc`, page shells, directories, detail pages, marketing pages, blog and news, docs extras, and documents.
- Plain GitHub Markdown rules (`md-components v1`) with a stable [public API](api.md).
- Canonical, `hreflang`, and Open Graph tags by default, plus optional Atom/RSS/JSON feeds, sitemaps, and strict [CSP](../recipes/csp.md) support.
- Built-in translations across 30 locales, language switcher, RTL support ([RTL kitchen sink](../components/kitchen-sink-rtl.md)), and EN/KO/JA documentation.
- Five visual presets ([Presets](../guides/customize.md#presets)), three color inputs ([Brand tokens](../recipes/brand-tokens.md#three-color-inputs)), and fourteen starter sites ([Starter sites](../guides/install.md#starter-sites)).
- AI-ready Markdown twins, `llms.txt` and section shards, Static Agent Marketplace tools, WebMCP, MCP server recipes, and discovery layouts (`api-catalog`, `agent-card`, `mcp-card`, `bot-auth`, `security-txt`, `tdmrep`).
- Static diagrams, static and inline MathML math, Table-to-Chart figures, custom-element widgets ([Figures and widgets](../recipes/figures/index.md)), and [generated pages](../recipes/generated-pages.md).
- Header search with language shards, `Cmd/Ctrl+K` command palette, optional hybrid ranking, and Track B Pagefind support ([Search](../recipes/search.md)).
- Offline-capable installable sites ([PWA](../recipes/pwa.md)), Web Push, versioned docs, print/workbook/paper styles, and two-pass PDF builds ([Print migration](../recipes/print-migration.md)).
- Reading UX features: heading anchors, feedback rows, zero-tracking `doc_feedback`, reading progress bar, image zoom, `content_visibility`, synced tabs, link previews, and local/global backlinks graphs.

### Recent releases

- **`2.25.0`:** Full native Rust `--theme-shell` starter parity (marketing 6, base `detail` + 5 detail kinds, directory aliases 6, global `hero:` with `hero.image`) and opt-in loopback-only `serve --studio` live JSON/SARIF/SSE diagnostics.
- **`2.24.0`:** Richer multi-language OpenAPI SDK snippets (auth/header placeholders, Python literals, Ruby `QUERY`), extracted `openapi-controls.js` (memory-only `apikey-query` auth, editable body, copy response, redacted cURL), full OpenAPI 3.1/3.2 `webhooks:` rendering, `--openapi-diff=OLD:NEW` breaking-change CLI, and stdlib `--resume=FILE` JSONResume v1.0.0 converter.
- **`2.23.1`:** Declarative `src/assets/*.yml` projected to domain-split `registry/{sheets,sections,scripts,fixed}.html` with pre-computed Liquid maps and auto-extracted static ESM deps.
- **`2.23.0`:** Split `registry/fixed.html`, de-saturated `stubs/`, `check/build/`, `check/layouts/`, and `render/tests/`, clean `--doc-drift`/`--freshness` with multi-CLI flags and CSS-var filtering, declarative `modootoday.llms.budget`, GitHub Actions `cache@v6`/`upload-artifact@v7`/`download-artifact@v8` parity, and opt-in cookieless `modootoday.search.zero_endpoint` (`search/zero.js`).
- **`2.22.0`:** Unified `ai/client.js` and palette RAG, expanded `openapi-try`, shared `Migrate::Walker` (`--check`, `--copy-assets`) with Hugo/Starlight/Obsidian adapters, `init/profiles.rb`, CodeQL `#50` fix, pinned `doc-drift.yml.erb`, cookieless edge analytics (`worker-analytics.mjs`, `<edge-analytics-report>`), `<section-builder>`, Rust `directory`/`archive`/`changelog`/`roadmap` parity, and SSE CSS HMR.
- **`2.21.0`:** Theme Customizer v2 (DTCG `2025.10`, `#hash` share links, WCAG badge), `openapi-try` v2 (memory-only auth, redacted cURL, JSON tree, pure-Markdown schema trees), Ask-AI palette streaming (`ai_search.palette`, `stream`, `allow_origins`), PR doc-drift workflow, native `--theme-shell` `home`/`hub`/`blog`/`news`, `--import=` migrator (MkDocs, JTD, Chirpy, Docusaurus), and `modootoday-init`.
- **`2.20.0`:** Conditional `showcase` stylesheet split (reclaiming ~886 B gzip from `modootoday-components.css`), zero-dependency deterministic HTML/SVG/JS minifier and Brotli q11/Gzip L9 sidecar generator, native `--minify-html` build flag, loopback `.br`/`.gz` serving with `Vary: Accept-Encoding`, pure Liquid 4.0.4 `image-dims`, and Playwright CI browser caching with retries.
- **`2.19.1`:** Universal layout-level `image_dims` injection across `_layouts/` and hero banner dimension fixes for zero-CLS starter pages.
- **`2.19.0`:** Direct 1-click top-nav links for groups with `url:`, concise README summary tables, three CSP-safe docs SVG diagrams, lighter EN/KO/JA docs, and automated docs bloat lint.
- **`2.18.0`:** Zero-JS `[!code collapse]` blocks, clean diff/collapse copying, external-link duplicate-`rel` fix, HTML5 duplicate-attribute check, MCP cache hints with weak `ETag`/`304`, CSS `reading-flow` and `::target-text`, and standalone shell parity.
- **`2.17.0`:** `c: tabs` compatibility with `[!code title:...]`, zero-JS `[!code start:N]` line numbers, `gemini`/`grok` AI handoff links, opt-in zero-tracking `doc_feedback`, complete standalone static component parity, offline A2A JWS checks, and stricter MCP edge validation.
- **`2.16.0`:** Opt-in zero-JS `code_line_numbers`, `[!code title:...]`, and `[!code word:...]`, expanded standalone parity and shortlink pruning, RFC 9842 compression dictionary headers, A2A JCS/JWS checks, `--ide` schema generation, CSS Carousel, and Chicago CSL citations.
- **`2.15.0`:** Opt-in syntax-preserving `code_annotations`, additional standalone `c:` sections and shortlink redirects, declarative edge headers, opt-in `layout: bot-auth` (RFC 9421 JWKS), and MCP Apps `ui://` metadata.

### Earlier releases

- **`2.14.x`:** OpenAPI 3.2 `QUERY`/streaming specs, A2A Agent Card v1.0, scriptless Bluesky/Mastodon comments, deterministic `--shortlinks` (`/s/<id>/`), 32-locale global backlinks, and `c: filetree` target-size and inline math fixes.
- **`2.13.0`:** Automatic image dimensions (`--image-dims`), `css: compact`, universal `summary:`/`sources:`, MCP `2026-07-28` + SEP-2640, WebMCP dual-binding, collapsible `c: filetree`, global backlinks graph, and inline static MathML.
- **`2.12.0`:** Refined `doc_reading_time` placement, classic-Pages-safe `SKILL.md.txt`, PDF ownership guards, and the `--aaa` starter scorecard.
- **`2.11.0`:** `content_signal` on `robots.txt`, `layout: tdmrep`, SARIF 2.1.0 audits, offline Int8 search vectors, theme skill generation, precompiled CSS bundles, and 30-locale JS labels.
- **`2.10.0`:** Offline hybrid search (BM25F + optional vectors), sandboxed JS `code_run`, SEP-1649 `mcp-card`, `--code-lint`/`--doc-drift`, and standalone feed/asset emission.
- **`2.9.0`:** `api-catalog`, `agent-card`, SEP-1649 server card, `--llms-budget`, edge Markdown negotiation templates, `link_preview`, `backlinks_graph`, and fuller standalone preview chrome.
- **`2.8.0`:** `rsl`, `json-feed`, `mcp-card`, `open_in` AI links, HTTPS feedback endpoints, `doc` series metadata, Korean reading-time calibration, and loopback SSE live reload.
- **`2.7.0`:** Native syntax highlighting, `flat_urls` sharding, language search shards, `watch`, native installer CLI, prompt-strip copying, `--freshness`, `--eject`, MCP Skills, and expanded WebMCP forms.
- **`2.6.0`:** Opt-in dual-track build engine (`modootoday.build`) with precomputed indexes, page/output caching, parallel checks (`--jobs=N`), and optional attested native FFI/CLI archives.
- **`2.5.0`:** Complete component colocation, BYO `ai_search`, API playground v2, JSON Schema `2020-12`, dev overlay, federation, version snapshots, `indieweb`, `layout: slides`, and interactive charts.
- **`2.0.0–2.4.0`:** Removed legacy Sass partial paths, enabled `strict-schema` and DTCG `2025.10` defaults, split search modules, and added Sveltia CMS, Pagefind, cookieless analytics, Worker `/mcp`, OpenAPI/GraphQL/AsyncAPI, and BibTeX/`.ipynb` tooling.

## Compatibility

- Supported stacks and versions are listed under [Install > Requirements](../guides/install.md#requirements).
- Public API changes are tracked in the [Changelog](changelog.md); site upgrade steps are in [Migrate and upgrade](../guides/upgrade.md).

## Next

The work planned next, in no promised order. New components and options are added without breaking existing sites.

- Future minor releases will expand visual regression baselines, editor schema hints, and automated accessibility checks across starter presets.
- ```` ```diff ```` blocks and progressive `tabs.js` remain the supported contracts until classic GitHub Pages supports fenced line-mark attributes and script-free tabs match WAI-ARIA keyboard behavior.
