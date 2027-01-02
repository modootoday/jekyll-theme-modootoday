---
nav_order: 30
title: Migrate and upgrade
description: Move a site from another Jekyll theme, adopt the theme in an existing project, and upgrade between versions.
sections:
  - from-another-theme
  - adopting
  - markdown-twins
  - from-jekyll-seo-tag
  - upgrading
  - {name: release-history, c: details}
last_modified_at: 2027-01-02T06:11:34+00:00
---
# Migrate and upgrade

## From another theme

1. Replace `theme:` or `remote_theme:` with this theme (see [Install](install.md)) and pin a version.
2. Set `layout: doc` as a default in `_config.yml`, or keep your own layouts and include only what you need.
3. Keep page bodies as they are. GitHub alerts, tables, and fenced code work out of the box. Remove raw HTML and Liquid where you can; `modootoday-check` flags non-portable syntax.
4. Move colors and fonts into `modootoday.tokens` instead of overriding CSS selectors.
5. Run `jekyll build` and `modootoday-check SRC _site`, then resolve any reported issues.

For a `jekyll new` (minima) site, replace `gem "minima"` with `gem "jekyll-theme-modootoday"`, run `bundle install`, and add the `sass: silence_deprecations` setting from [Install](install.md). On GitHub Pages, use the two `remote_theme` lines instead.

`layout: page` aliases `doc`, the home page lists posts, and top-level titled pages populate the header. Rename `.markdown` files to `.md` so `modootoday-check` inspects them.

Common mappings: just-the-docs `layout: default` becomes `layout: doc`, `include note.html` becomes `> [!NOTE]`, and HTML badges become `` `status:available` `` code spans.

## Adopting in an existing project

| Method | Use when | Updates |
|---|---|---|
| Gem (`theme:`) | The site has a `Gemfile` (Jekyll 4 or `github-pages`) | `bundle update jekyll-theme-modootoday` |
| `remote_theme:` | Classic GitHub Pages without a `Gemfile` | Change the `@vX.Y.Z` tag |
| Copy-in | You must fork layouts or cannot add a dependency | Copy theme directories from a release tag and merge updates by hand |

Prefer the gem or `remote_theme:` pinned to a tag. Copy-in requires tracking your base version and forfeits automatic upgrades and checker guarantees on modified files.

## Markdown twins

Twins come from stub files, the plugin, or source mode, and switching between them does not change page bodies. See [AI agents](agents.md#markdown-twins) to compare all three modes.

## From jekyll-seo-tag

1. Remove `jekyll-seo-tag` from `plugins:` and your `Gemfile`, and remove the `seo` tag from `_includes/head-custom.html`.
2. Remove `seo: false` and `hreflang: true` under `modootoday:`. Delete any hand-written alternate links to avoid duplicates.
3. Set the browser bar color with `modootoday.theme_color` (see [Configuration](configuration.md)) and remove duplicate `theme-color` tags.
4. Only `twitter:card` is emitted automatically. Add `twitter:site` in `_includes/head-custom.html` if needed.
5. Rebuild and run `modootoday-check SRC _site` to confirm the jekyll-seo-tag JSON-LD warning is gone.

## Upgrading

Read `CHANGELOG.md` for any versions you skip, and see [Public API](../reference/api.md) for stable names. After upgrading, rebuild and run `modootoday-check . _site --strict`.

Recent releases are listed newest first below; all earlier releases and breaking migration notes are collapsed under [Release history](#release-history).

| From | To | What to do |
|---|---|---|
| 2.24 | 2.25 | Pin `~> 2.25` (`@v2.25.0`). Non-breaking Rust `--theme-shell` starter parity (marketing 6, detail 6, directory aliases 6, global `hero:` with `hero.image`) and opt-in loopback `serve --studio`. |
| 2.23 | 2.24 | Pin `~> 2.24` (`@v2.24.0`). Non-breaking API portal and CV tooling: richer SDK snippets, `openapi-controls.js`, full OpenAPI 3.1/3.2 `webhooks:`, `--openapi-diff=OLD:NEW`, and `--resume=FILE`. |
| 2.23.0 | 2.23.1 | Pin `~> 2.23.1` (`@v2.23.1`). Non-breaking internal refactor: declarative `src/assets/*.yml` auto-projected to domain-split `registry/{sheets,sections,scripts,fixed}.html` with pre-computed Liquid maps and auto-extracted ESM deps. |
| 2.22 | 2.23 | Pin `~> 2.23` (`@v2.23.0`). Non-breaking structural hygiene: split `registry/fixed.html`, de-saturated directories, clean `--doc-drift`/`--freshness`/`llms.budget`, Actions v6/v7/v8 parity, and opt-in `search.zero_endpoint`. |
| 2.21 | 2.22 | Pin `~> 2.22` (`@v2.22.0`). Non-breaking: unified Ask-AI client and palette RAG, expanded `openapi-try`, shared migrator walker with Hugo/Starlight/Obsidian adapters, `init` profiles, cookieless edge analytics, Section Builder, Rust layout parity, and CSS HMR SSE. |
| 2.20 | 2.21 | Pin `~> 2.21` (`@v2.21.0`). Non-breaking customizer, `openapi-try` v2, Ask-AI palette, doc-drift workflow, native layouts, migrator, and `modootoday-init`; no page edits required. |
| 2.19 | 2.20 | Pin `~> 2.20` (`@v2.20.0`). Non-breaking compression, native minification, and CI hardening; no page edits required. |
| 2.18 | 2.19 | Pin `~> 2.19` (`@v2.19.0`). Direct 1-click top-nav links for groups with `url:`; non-breaking doc and lint updates. |
| 2.17 | 2.18 | Pin `~> 2.18` (`@v2.18.0`). Non-breaking fixes and additions; no page edits required. |
| 2.16 | 2.17 | Pin `~> 2.17` (`@v2.17.0`). Non-breaking additions; no page edits required. |
| 2.15 | 2.16 | Pin `~> 2.16` (`@v2.16.0`). Non-breaking additions; no page edits required. |
| 2.14 | 2.15 | Pin `~> 2.15` (`@v2.15.0`). Non-breaking additions; no page edits required. |

- **2.25:** Extends Rust `--theme-shell` parity to marketing (`brand`, `contact`, `download`, `feature`, `links`, `pricing`), detail (`detail`, `project`, `case-study`, `job`, `event`, `episode`), directory aliases (`events`, `integrations`, `jobs`, `portfolio`, `sponsors`, `team`), and global `hero:` (`hero.image`). Adds opt-in loopback `serve --studio` for live JSON/SARIF/SSE diagnostics with strict CSP and `Host`/`Origin` guards.
- **2.23.1:** Moves the hand-maintained pipe table into declarative `src/assets/{sheets,sections,scripts,fixed}.yml`, adds `script/assets/registry-build` (auto-extracting static ESM `deps`), pre-computes `mt_context_sheets` and `mt_section_sheets` at build time, and splits runtime loading so CSS builds never parse JS rows.
- **2.23:** Splits unused `_mta_fixed` rows into `_includes/modootoday/assets/registry/fixed.html`, de-saturates four `12/12` code directories, fixes `--doc-drift`/`--freshness` root and CSS-variable false positives, adds declarative `modootoday.llms.budget`, aligns GitHub Actions (`cache@v6`, `upload-artifact@v7`, `download-artifact@v8`), and adds opt-in cookieless `modootoday.search.zero_endpoint` (lazy `search/zero.js`).
- **2.22:** Unifies Ask-AI in `ai/client.js` with lazy palette RAG, expands `openapi-try` (`servers[]`, params, Body/Headers), extracts `Migrate::Walker` (`--check`, `--copy-assets`) with Hugo, Starlight, and Obsidian adapters, adds `init/profiles.rb`, fixes CodeQL `#50`, pins `doc-drift.yml.erb`, adds cookieless edge analytics (`worker-analytics.mjs`, `<edge-analytics-report>`), `<section-builder>`, Rust `directory`/`archive`/`changelog`/`roadmap` parity, and CSS HMR SSE.
- **2.21:** Theme Customizer v2 (DTCG `2025.10`, `#hash` share URL, WCAG contrast badge), `openapi-try` v2 (memory-only auth, redacted cURL, JSON tree, pure-Markdown schema trees), Ask-AI palette streaming (`ai_search.palette`, `stream`, `allow_origins`), PR doc-drift workflow, native `--theme-shell` `home`/`hub`/`blog`/`news`, `--import=` migrator, and `modootoday-init`.
- **2.20:** Moves `showcase` CSS out of `modootoday-components.css` into conditional loading (~886 B gzip reclaimed), adds opt-in `script/assets/minify-site.mjs` and `script/assets/precompress.mjs` (Brotli q11 + deterministic Gzip L9), adds native `--minify-html` and loopback `.br`/`.gz` serving (`Vary: Accept-Encoding`), replaces `| pop` in `image-dims.html` with pure Liquid 4.0.4 slicing, and caches Playwright browsers in CI with retries.

- **2.19:** Top-nav items with both `url:` and `items:` render as direct 1-click links (clickable headings in the mobile sheet) while URL-less and `url: false` groups keep dropdowns. Adds concise README summary tables, three CSP-safe docs SVG diagrams, restructured EN/KO/JA docs with zero internal ADR leaks, and an automated docs bloat lint.
- **2.18:** Fixes duplicate `rel` attributes on external links and adds an HTML5 duplicate-attribute check. Adds zero-JS `[!code collapse]` blocks, clean diff/collapse copying, MCP cache hints with weak `ETag`/`304`, progressive CSS `reading-flow` and `::target-text`, and standalone shell parity for `webmcp`, `doc_feedback`, and `open_in`.
- **2.17:** Adds `c: tabs` support for `[!code title:...]`, zero-JS `[!code start:N]` line numbers, `gemini`/`grok` AI handoff links, opt-in zero-tracking `doc_feedback`, complete standalone static component parity, offline A2A JWS verification, and stricter MCP edge request validation.
- **2.16:** Adds opt-in zero-JS `code_line_numbers`, `[!code title:...]`, and `[!code word:...]`, expanded standalone parity (`pricing`, `linkcards`, `params`, `gallery`, shortlink pruning), RFC 9842 compression dictionary headers, A2A JCS/JWS checks, `--ide` schema generation, CSS Carousel, and Chicago CSL citations.
- **2.15:** Adds opt-in syntax-preserving `code_annotations` (`++`, `--`, `highlight`, `focus`), standalone `filetree`/`details`/`quote`/`cta`/`timeline` and shortlink redirects, declarative edge response headers, opt-in `layout: bot-auth` (RFC 9421 JWKS), and MCP Apps `ui://` metadata.

## Release history

Select any group below to expand older release pins, summaries, and migration guides.

### Earlier 2.x releases (2.0–2.14)

| From | To | What to do |
|---|---|---|
| 2.13 | 2.14 | Pin `~> 2.14` (`@v2.14.0`). Non-breaking additions; no page edits required. |
| 2.12 | 2.13 | Pin `~> 2.13` (`@v2.13.0`). Non-breaking additions; no page edits required. |
| 2.11 | 2.12 | Pin `~> 2.12` (`@v2.12.0`). Non-breaking fixes and starter scorecard; no page edits required. |
| 2.10 | 2.11 | Pin `~> 2.11` (`@v2.11.0`). Non-breaking standards and parity updates; no page edits required. |
| 2.9 | 2.10 | Pin `~> 2.10` (`@v2.10.0`). Opt-in additions; no page edits required. |
| 2.8 | 2.9 | Pin `~> 2.9` (`@v2.9.0`). Check `include-hidden-files: true` if serving `.well-known/` stubs. |
| 2.7 | 2.8 | Pin `~> 2.8` (`@v2.8.0`). No page edits required. |
| 2.6 | 2.7 | Pin `~> 2.7` (`@v2.7.0`). No page edits required. |
| 2.5 | 2.6 | Pin `~> 2.6` (`@v2.6.0`). No page edits required. |
| 2.4 | 2.5 | Pin `~> 2.5` (`@v2.5.0`). No page edits required. |
| 2.3 | 2.4 | Pin `~> 2.4` (`@v2.4.0`). No page edits required. |
| 2.2 | 2.3 | Pin `~> 2.3` (`@v2.3.0`). No page edits required. |
| 2.1 | 2.2 | Pin `~> 2.2` (`@v2.2.0`). No page edits required. |
| 2.0 | 2.1 | Pin `~> 2.1` (`@v2.1.0`). No page edits required. |
| 1.24 | 2.0 | Pin `~> 2.0` (`@v2.0.0`). Review the breaking changes checklist below. |

- **2.14.1:** Fixes `c: filetree` toggle target sizing (WCAG 2.2 SC 2.5.8), inline static `$...$` math rendering, and relative `../` image path resolution for image dimensions.
- **2.14:** Adds OpenAPI 3.2 `QUERY` and streaming `itemSchema` support, A2A Agent Card v1.0, scriptless Bluesky/Mastodon comments, deterministic `--shortlinks` (`/s/<id>/`), 32-locale global backlinks labels, and standalone image-dimension wiring.
- **2.13:** Adds `--image-dims`, `css: compact`, universal `summary:`/`sources:` layouts, MCP `2026-07-28` + SEP-2640, WebMCP dual-binding, collapsible `c: filetree`, `backlinks_graph: global`, inline static MathML, and initial standalone component sections.
- **2.12:** Places `doc_reading_time` cleanly after the title or summary, switches theme skills to classic-Pages-safe `SKILL.md.txt`, preserves PDF build ownership guards, and adds the `--aaa` starter scorecard.
- **2.11:** Adds `content_signal` on `layout: robots`, `layout: tdmrep`, SARIF 2.1.0 audit output, offline Int8 search vector generation, theme skill generation, precompiled CSS bundles, and 30-locale JS labels.
- **2.10:** Adds opt-in hybrid search (BM25F + optional vectors), sandboxed JS `code_run`, SEP-1649 `mcp-card` output, `--code-lint` and `--doc-drift` checks, and standalone feed/asset emission.
- **2.9:** Adds `layout: api-catalog`, `layout: agent-card`, SEP-1649 server card, `--llms-budget`, edge Markdown negotiation templates, `link_preview`, `backlinks_graph`, and fuller standalone preview chrome.
- **2.8:** Adds `layout: rsl`, `layout: json-feed`, `layout: mcp-card`, `open_in` AI links, HTTPS feedback endpoints, `doc` series metadata, Korean reading-time calibration, and loopback SSE live reload.
- **2.7:** Adds native syntax highlighting, `flat_urls` sharding, language search shards, `watch` mode, native installer CLI, prompt-strip code copying, `--freshness`, `--eject`, MCP Skills, and expanded WebMCP forms.
- **2.6:** Adds opt-in dual-track builds (`modootoday.build`) with precomputed indexes, page/output caching, parallel checks (`--jobs=N`), and optional Sigstore-attested native FFI/CLI release archives.
- **2.5:** Completes full component colocation, adds BYO `ai_search`, API playground v2, JSON Schema `2020-12`, dev overlay, federation, version snapshots, `indieweb`, `layout: slides`, interactive charts, and 30 built-in locales.
- **2.4:** Expands component colocation, adds progressive `commandfor` invokers and scroll markers, JSON/Markdown audit reports, SSRF-safe external link checking, and translation-lag tracking.
- **2.3:** Adds deployable Cloudflare Worker `/mcp` template, OpenAPI 3.1 webhooks, GraphQL/AsyncAPI spec generators, BibTeX/CSL-JSON and `.ipynb` converters, and local dev server wrapper.
- **2.2:** Adds opt-in Track B Pagefind search, CSS content hashing, cookieless analytics (`plausible`, `umami`, `cloudflare`), HTTPS form validation, and sandboxed code previews.
- **2.1:** Adds Sveltia CMS schema generation, multi-language OpenAPI code samples with click-to-run facade, stdio Docs MCP server, and static Theme Customizer tool.
- **2.0 (breaking):** Removes 37 legacy Sass partial paths, enables `strict-schema` and DTCG `2025.10` by default, splits search modules, adds content-hashed ESM manifests, and introduces CSS Anchor Positioning.

### 1.x releases (1.0–1.24)

| From | To | What to do |
|---|---|---|
| 1.23 | 1.24 | Pin `~> 1.24` (`@v1.24.0`). No page edits required. |
| 1.22 | 1.23 | Pin `~> 1.23` (`@v1.23.0`). No page edits required. |
| 1.21 | 1.22 | Pin `~> 1.22` (`@v1.22.0`). No page edits required. |
| 1.20 | 1.21 | Pin `~> 1.21` (`@v1.21.0`). No page edits required. |
| 1.19 | 1.20 | Pin `~> 1.20` (`@v1.20.0`). No page edits required. |
| 1.18 | 1.19 | Pin `~> 1.19` (`@v1.19.0`). No page edits required. |
| 1.17 | 1.18 | Pin `~> 1.18` (`@v1.18.0`). No page edits required. |
| 1.16 | 1.17 | Pin `~> 1.17` (`@v1.17.0`). No page edits required. |
| 1.15 | 1.16 | Pin `~> 1.16` (`@v1.16.0`). No page edits required. |
| 1.14 | 1.15 | Pin `~> 1.15` (`@v1.15.0`). No page edits required. |
| 1.13 | 1.14 | Pin `~> 1.14` (`@v1.14.0`). No page edits required. |
| 1.12 | 1.13 | Pin `~> 1.13` (`@v1.13.0`). Style `.mt-mk-head h1` instead of `--mt-hero-title-size` on marketing pages. |
| 1.11 | 1.12 | Pin `~> 1.12` (`@v1.12.0`). |
| 1.10 | 1.11 | Pin `~> 1.11` (`@v1.11.0`). |
| 1.9 | 1.10 | Pin `~> 1.10` (`@v1.10.0`). |
| 1.8 | 1.9 | Pin `~> 1.9` (`@v1.9.0`). |
| 1.7 | 1.8 | Pin `~> 1.8` (`@v1.8.2`). |
| 1.6 | 1.7 | Pin `~> 1.7` (`@v1.7.1`). |
| 1.5 | 1.6 | Pin `~> 1.6` (`@v1.6.0`). |
| 1.4 | 1.5 | Pin `~> 1.5` (`@v1.5.0`). See the 1.5 style notes below. |
| 1.3 | 1.4 | Pin `~> 1.4` (`@v1.4.1`). |
| 1.2 | 1.3 | Pin `~> 1.3` (`@v1.3.0`). |
| 1.0 or 1.1 | 1.2 | Pin `~> 1.2` (latest `v1.2.x` tag). |
| Pre-1.0 build | 1.0 | Pin `~> 1.0` (`@v1.0.0`). |

- **1.24:** Adds Search v2 (`fuzzy`, `synonyms`, ranking, `facets`), stdlib OpenAPI 3.x generation, build-time `backlinks`, `changelog-feed`, SAM `0.2.0-draft` helpers, and Trusted Types audit enforcement.
- **1.23:** Adds two-pass Chromium PDF builds, front matter table captions (`tables:`), running print headers, workbook cover metadata, and the [Print and PDF migration](../recipes/print-migration.md) checklist.
- **1.22:** Adds a "Print / Save as PDF" action in `page-actions` when `modootoday.print` is enabled, marketplace version sync on starter publishing, and sharded CI/Lighthouse checks.
- **1.21:** Adds paged print extensions (`size`, `footer`, `print: workbook|paper`, section print controls, and expanded disclosures on styled print pages) with PDF verification.
- **1.20:** Adds opt-in versioned docs (`modootoday.versions`) with per-version nav and scoped search, plus opt-in BYO Web Push (`modootoday.pwa.push`, `c: push`).
- **1.19:** Adds `layout: security-txt` (RFC 9116), `layout: speculation-rules`, `view-transition-class`, WCAG 2.2 target-size audits, Trusted Types hardening, and the `Cmd/Ctrl+K` command palette.
- **1.18:** Ships attested `modootoday-cli` release tarballs for Track A starters, strict-key build caching for Track B Actions, and parallel QA sharding.
- **1.17:** Adds opt-in `--strict-schema`, Sass partial migration warnings, `exclusive:` grouping on disclosures, and a machine-readable standards registry.
- **1.16:** Adds per-page offline save/remove in `page-actions`, build-time `c: contributors`, and click-to-load `giscus` comments.
- **1.15:** Adds `list:` mapping for wrapped `_data` records and automatic `marketplace_plugin:` / `marketplace_skill:` metadata generation.
- **1.14:** Adds language-sharded search, WebMCP, `modootoday.robots`, `nosnippet: true` sections, `llms` shards, `layout: sitemap`, translation-lag notices, NLWeb layouts, and Agent Marketplace tooling.
- **1.13:** Adds `radius-pill`/`radius-mark`, `layout: podcast-feed`, richer JSON-LD, auto `/feed.xml` linking, territory `og:locale`, and post `hreflang` pairing.
- **1.12:** Derives chart series colors from `modootoday.color.accent` with contrast checks and extends presets to primary actions on home and minimal shells.
- **1.11:** Adds `modootoday.color`, `modootoday.preset`, `embed_consent`, exclusive disclosures, cross-document view transitions, and high-contrast focus rings.
- **1.9–1.10:** Promotes all fourteen starter sites to template repositories with live demos.
- **1.8:** Adds `modootoday.llms` (`group_by: nav`, `optional:`), smarter twin linking, and `modootoday-check --twins`.
- **1.7:** Adds `modootoday.pwa`, `heading_anchors`, `edit_url: auto`, `build_link`, `feedback`, `banner`, `print: true`, event ticket maps, and active TOC tracking.
- **1.6:** Adds static diagrams, static math, Markdown-table charts, custom-element widgets, `showcase`, and nested JSON-LD warnings.
- **1.5:** Introduces the flat neutral style and split per-component CSS/ES module loading (see below).
- **1.2–1.4:** Adds `bleed:`, `reveal:`, `c: split` visuals, `reference` sidebar and package tables, and alert conversion on `reference` pages.

### Migrating from 1.x to 2.0

Plain Markdown bodies (`md-components v1`) stay unchanged. Review these breaking and default changes when moving from `1.24` to `2.0`:

1. **Legacy Sass partial shadows removed:** Move shadowed partials from `core/chrome/`, `core/inline/`, `section/showcase/`, or `section/structure/` using the table in [Customize](customize.md#legacy-sass-partial-paths-next-major-migration-map).
2. **`strict-schema` defaults to `true`:** Fix reported nested JSON-LD errors, or pass `--no-strict-schema` / set `modootoday.schema.strict: false` temporarily.
3. **DTCG `tokens-json` defaults to `2025.10`:** Pass `--format=legacy` if a consumer expects the older shape.
4. **Split search modules and hashed ESM:** `search.js` loads modular helpers under `chrome/search/`. Opt into content hashes with `modootoday.asset_version: hash`.
5. **Diff blocks and progressive tabs:** ```` ```diff ```` blocks and `tabs.js` remain supported until classic GitHub Pages supports line-mark attributes and script-free ARIA tabs.
6. **Pre-1.0 front matter fixes:** Ensure `sections:` count matches `##` headings, and rename `name:` to `display_name:` on `resume` or `links` pages.

### The 1.5 look and loading

1.5 adopted a flat, neutral palette, a 4rem opaque header, bordered hairlines without drop shadows, weight-600 headings, 1.75 body line height, and split per-component CSS/JS loading. Token names did not change; only default values shifted.

To keep the 1.4 colors, sizes, and shadows, add these values to `_sass/modootoday/_site.scss` and set `modootoday.theme_color: {light: "#ffffff", dark: "#0d1117"}`:

```scss
// _sass/modootoday/_site.scss
$mt-overrides-base: (heading-weight: 650, line-height: 1.7, measure: 46rem, container: 76rem, header-height: 3.75rem,
  space-section: 3rem);
$mt-overrides: (
  foreground: #1f2328, card-foreground: #1f2328, accent-foreground: #1f2328, muted: #f6f8fa, accent: #eff2f5,
  muted-foreground: #59636e, status-planned: #59636e, code-comment: #59636e, border: #d1d9e0,
  shadow-sm: 0 1px 2px rgba(31, 35, 40, 0.06), shadow: 0 6px 20px -6px rgba(31, 35, 40, 0.16)
);
$mt-overrides-dark: (
  background: #0d1117, primary-foreground: #0d1117, foreground: #e6edf3, card-foreground: #e6edf3,
  accent-foreground: #e6edf3, muted: #1a212b, card: #1a212b, accent: #151b23, muted-foreground: #9198a1,
  status-planned: #9198a1, code-comment: #9198a1, border: #3d444d,
  shadow-sm: 0 1px 2px rgba(0, 0, 0, 0.3), shadow: 0 8px 24px -6px rgba(0, 0, 0, 0.5)
);
```

- Replace `.mt-nav-flat` selectors with `.mt-nav-sheet`, and title truncation rules with `.mt-site-name`.
- To keep accent-filled primary buttons, set `--mt-button-primary-bg: var(--mt-primary); --mt-button-primary-fg: var(--mt-primary-foreground);` in your stylesheet.
- If you shadow `assets/css/modootoday.scss`, update or delete your copy to avoid loading component rules twice.
- Manual script links must use `type="module"` and updated `assets/js/modootoday/<group>/<name>.js` paths.
