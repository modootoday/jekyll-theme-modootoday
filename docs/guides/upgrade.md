---
nav_order: 30
title: Migrate and upgrade
description: Move a site from another Jekyll theme, adopt the theme in an existing project, and upgrade between versions.
last_modified_at: 2026-12-24T09:37:31+00:00
---
# Migrate and upgrade

## From another theme

1. Replace `theme:` or `remote_theme:` with this theme (see [Install](install.md)) and pin a version.
2. Set `layout: doc` as a default in `_config.yml`, or keep your own layouts and include only the parts you need.
3. Keep page bodies as they are. GitHub alerts, tables and fenced code already work. Remove raw HTML and Liquid from bodies where you can; `modootoday-check` lists what is not portable.
4. Move colors and fonts into `modootoday.tokens` instead of overriding CSS selectors.
5. Run `jekyll build` and `modootoday-check SRC _site`, then fix what it reports.

A site that `jekyll new` made (minima) needs two changes: the theme line in `_config.yml` and the theme gem in the `Gemfile`. Replace `gem "minima"` with `gem "jekyll-theme-modootoday"` and run `bundle install`; without it Jekyll 4 stops with "The jekyll-theme-modootoday theme could not be found". On GitHub Pages, use the two `remote_theme` lines from [Install](install.md) instead. Add the `sass: silence_deprecations` line from Install too, or the Jekyll 4 build prints hundreds of Sass notices. Nothing else changes: `layout: page` is the `doc` layout under that name and prints `title:` as the page heading when the body has none (the About page), the home page has the site title as its heading and lists the posts, the header lists `header_pages` or every top-level titled page, and posts show the site's `author:`. `modootoday-check` reads only `.md` pages and warns about each `.markdown` file that `jekyll new` wrote; rename them to `.md` to have them checked. `modootoday-check` reports a layout that no site or theme file provides and names the replacement for Minimal Mistakes layouts such as `single` (`doc` or `post`) and `splash`.

Common mappings: just-the-docs `layout: default` becomes `layout: doc`; callouts made with an `include note.html` tag become `> [!NOTE]`; badges written in HTML become `` `status:available` `` code spans.

## Adopting in an existing project

| Method | Use when | Updates |
|---|---|---|
| Gem (`theme:`) | the site has a `Gemfile` (Jekyll 4 or the `github-pages` gem) | `bundle update jekyll-theme-modootoday` |
| `remote_theme:` | classic GitHub Pages without a `Gemfile` | change the `@vX.Y.Z` tag |
| Copy-in | you need to fork layouts or cannot add a dependency | copy `_layouts`, `_includes`, `_sass` and `assets` from a release tag; merge updates by hand |

Prefer the gem or `remote_theme:` pinned to a tag. With copy-in, record which version you copied. Copy-in loses upgrades and checker guarantees for the files you change.

## Markdown twins

Twins come from stub files, the plugin or source mode, and switching between them does not change page bodies. [AI agents](agents.md#markdown-twins) compares the three ways.

## From jekyll-seo-tag

To let the kit write the SEO tags instead of `jekyll-seo-tag`:

1. Remove `jekyll-seo-tag` from `plugins:` and the `Gemfile`, and the `seo` tag from `_includes/head-custom.html`.
2. Remove `seo: false` and `hreflang: true` from `modootoday:`. The kit writes the canonical link, the `hreflang` alternates and Open Graph again; delete any alternate links you added by hand, so no page lists them twice.
3. Set the browser bar color with `modootoday.theme_color` (see [Configuration](configuration.md)). The kit writes two `theme-color` tags by default, one for light and one for dark; remove any `theme-color` tag of your own, or the page has three.
4. The kit writes only `twitter:card` (`summary_large_image` when the page has an image). It reads no `twitter:` setting; put a `twitter:site` meta tag in `_includes/head-custom.html` if you need one.
5. Rebuild and run `modootoday-check SRC _site`: the warning about jekyll-seo-tag JSON-LD should be gone.

## Upgrading

Read `CHANGELOG.md` for every version you skip. The [Public API](../reference/api.md) page lists the documented names. After upgrading, build the site and run `modootoday-check . _site --strict` (the source folder, then the built site).

| From | To | What to do |
|---|---|---|
| a build from the repository before 1.0.0 | 1.0 | Pin `~> 1.0` or `@v1.0.0`. |
| 1.0 or 1.1 | 1.2 | Pin `~> 1.2` (with `remote_theme`, the newest `v1.2.x` tag). |
| 1.2 | 1.3 | Pin `~> 1.3` (with `remote_theme`, `@v1.3.0`). |
| 1.3 | 1.4 | Pin `~> 1.4` (with `remote_theme`, `@v1.4.1`). |
| 1.4 | 1.5 | Pin `~> 1.5` (with `remote_theme`, `@v1.5.0`). |
| 1.5 | 1.6 | Pin `~> 1.6` (with `remote_theme`, `@v1.6.0`). |
| 1.6 | 1.7 | Pin `~> 1.7` (with `remote_theme`, `@v1.7.1`). |
| 1.7 | 1.8 | Pin `~> 1.8` (with `remote_theme`, `@v1.8.2`). |
| 1.8 | 1.9 | Pin `~> 1.9` (with `remote_theme`, `@v1.9.0`). |
| 1.9 | 1.10 | Pin `~> 1.10` (with `remote_theme`, `@v1.10.0`). |
| 1.10 | 1.11 | Pin `~> 1.11` (with `remote_theme`, `@v1.11.0`). |
| 1.11 | 1.12 | Pin `~> 1.12` (with `remote_theme`, `@v1.12.0`). |
| 1.12 | 1.13 | Pin `~> 1.13` (with `remote_theme`, `@v1.13.0`). A site that set `--mt-hero-title-size` to size marketing page titles sets `.mt-mk-head h1` in its own stylesheet instead. |
| 1.13 | 1.14 | Pin `~> 1.14` (with `remote_theme`, `@v1.14.0`). |
| 1.14 | 1.15 | Pin `~> 1.15` (with `remote_theme`, `@v1.15.0`). |
| 1.15 | 1.16 | Pin `~> 1.16` (with `remote_theme`, `@v1.16.0`). |
| 1.16 | 1.17 | Pin `~> 1.17` (with `remote_theme`, `@v1.17.0`). |
| 1.17 | 1.18 | Pin `~> 1.18` (with `remote_theme`, `@v1.18.0`). No page edits required. |
| 1.18 | 1.19 | Pin `~> 1.19` (with `remote_theme`, `@v1.19.0`). No page edits required. |
| 1.19 | 1.20 | Pin `~> 1.20` (with `remote_theme`, `@v1.20.0`). No page edits required. |
| 1.20 | 1.21 | Pin `~> 1.21` (with `remote_theme`, `@v1.21.0`). No page edits required. |
| 1.21 | 1.22 | Pin `~> 1.22` (with `remote_theme`, `@v1.22.0`). No page edits required. |
| 1.22 | 1.23 | Pin `~> 1.23` (with `remote_theme`, `@v1.23.0`). No page edits required. |
| 1.23 | 1.24 | Pin `~> 1.24` (with `remote_theme`, `@v1.24.0`). No page edits required. |
| 1.24 | 2.0 | Pin `~> 2.0` (with `remote_theme`, `@v2.0.0`). Review the breaking changes checklist below. |
| 2.0 | 2.1 | Pin `~> 2.1` (with `remote_theme`, `@v2.1.0`). No page edits required. |
| 2.1 | 2.2 | Pin `~> 2.2` (with `remote_theme`, `@v2.2.0`). No page edits required. |

None of these upgrades needs page edits. What each one adds:

- 1.2: section and hero options (`bleed:`, `reveal:`, `c: split` with `visual:`), all opt-in.
- 1.3: the `reference` sidebar (`sidebar: true`) and package table (`packages:`), both opt-in.
- 1.4: `packages_compact` and `packages_position`, both opt-in; `reference` pages now convert alerts like `doc`.
- 1.5: the default look and the way pages load theme CSS and JavaScript change (see below).
- 1.6: static diagrams (front matter `diagrams:`, see [Math and diagrams](../recipes/figures/math-diagrams.md#static-diagrams)), static math (`modootoday.math.mode: static`, MathML from `_data/math`; see [Static math](../recipes/figures/math-diagrams.md#static-math)), charts from Markdown tables (`modootoday.chart`, `c: chart`, drawn by your own Chart.js named in `modootoday.chart.src`; see [Charts](../recipes/figures/charts.md)) and widgets, your own custom elements placed with `c: widget` or `widget:` (`element:` in `modootoday.scripts`; see [Widgets](../recipes/figures/widgets.md)), all opt-in. `modootoday.math.base` shortens the self-hosted KaTeX paths of the loader. `modootoday-check` now also checks single objects nested in JSON-LD (`offers`, `organizer`, ...) and reports their problems as warnings, which the next major version makes errors (see [Checking](structured-data.md#checking)); a site's build still passes, but `--strict` fails on them. A starter's demo build can show the showcase bar or pill (`modootoday.showcase`, set in a demo-only config file; see [Starter demo showcase](../reference/showcase.md)), which also marks every page `noindex`.
- 1.7: an event's `tickets:` also takes `{url, price, currency}`, which gives its offer a price and its facts a Price row (see [Detail pages](../layouts/detail/index.md#event)); a `tickets:` URL without `schema.offers` now gets a `modootoday-check` warning that names the map. A URL alone builds as before. `modootoday.pwa` (off by default) makes the site installable: `enabled: true` and `modootoday-stubs . --pwa --write` link a web app manifest built from the site title, `theme_color` and the brand mark or your icons (see [Installable site](../recipes/pwa.md)). With `enabled: true` a service worker keeps the theme files and visited pages for offline reading (the stub writer also writes `sw.js` and the offline pages); `enabled: kill` removes it from visitors' devices. A deploy that changes the theme files shows readers a notice with Reload; a deploy of pages alone takes effect without one. Sites without the key build the same HTML; the gem adds three icon files under `assets/modootoday/`.
  - Also opt-in in 1.7 (keys in [Configuration](configuration.md)): a `c: install` section, and `pwa.shortcuts` and `pwa.screenshots` for the installed app; `modootoday.heading_anchors: true`, a link at the end of each `##` and `###` heading; `min_width` on a `diagrams:` entry, and a translated page's own diagram pair (see [Math and diagrams](../recipes/figures/math-diagrams.md#static-diagrams)); `modootoday-check --links`; front matter `feed:` on blog, author, archive and Docs extras pages, `author:`, `feed_source:` and `releases_feed:` for feeds (see [Authors and feeds](../layouts/blog-news/index.md#authors-and-feeds)); `edit_url: auto` and `build_link: true`; `modootoday.feedback`, the row of feedback links; `modootoday.banner: {release: latest}`; and `modootoday.print: true`. Nothing changes until you set them: the feedback row and heading anchors appear only when turned on.
  - These change the output of an existing site with no new setting. On a site with `modootoday.feed: true`, a blog index without `category` or `tag` shows a Subscribe link to its feed under the intro (front matter `feed: false` removes it). A page with a hero image or poster and no `image:` now uses that picture for `og:image` before `og_image`, and `og:image:alt` and the image size are added when known. The On this page list marks the section being read, with a small script on the pages that show it. Doc pages with a sidebar get the body class `mt-body-sidebar`; a site that overrides `_layouts/default.html` keeps the wide doc shell and can print the class to get the same first frame.
- 1.8: `modootoday.llms` (`group_by: nav` and `optional:` links) for `llms.txt`, opt-in. With no setting, `llms.txt` links a page's Markdown twin only when the twin exists (else the page URL), `/search.json` leaves out error, redirect, twin, llms and feed pages, and `llms-full.txt` starts with a heading and marks each page's source. `modootoday-check --twins` checks that every same-site link in `llms.txt` resolves. 1.8.1: a `/search/?q=` link fills the search page with results, and horizontal charts with many rows grow taller so every row label shows.
- 1.9 and 1.10: no new keys. The saas and help-center starters (1.9) and the last eight (1.10) became template repositories with live demos (see [Starter sites](install.md#starter-sites)); for an existing site these releases only fix layouts.
- 1.11: opt-in `modootoday.color` (three color inputs, see [Brand tokens](../recipes/brand-tokens.md#three-color-inputs)), `modootoday.preset` (five looks, see [Presets](customize.md#presets)), `modootoday.embed_consent` and `exclusive: true` on `c: details` and `c: faq`. The focus ring is one outline set by `--mt-focus-color`, `--mt-focus-width` and `--mt-focus-offset`.
  - These change the output of an existing site with no new setting. Pages crossfade with a cross-document view transition in browsers that support it (none for readers who ask for less motion; `modootoday.view_transitions: false` turns it off). Every site follows the reader's more-contrast setting with a stronger color scheme, and the focus ring widens to 3px there. Details and FAQ panels ease open where the browser can animate to an automatic height.
- 1.12: with `modootoday.color.accent` set, charts take their series colors from it, and `modootoday-check` warns when `accent_foreground` leaves series 1 below 3:1. With a preset, studio, editorial, product and stage also style the first action on home pages and minimal shells.
- 1.13: the tokens `radius-pill` and `radius-mark` shape pills, chips, tags, badges and the brand mark; `layout: podcast-feed` writes a podcast RSS feed (see [Podcast feed](../layouts/detail/index.md#podcast-feed)); JSON-LD states more of what pages say (see [Structured data](structured-data.md)).
  - These change the output of an existing site with no new setting. With a preset, every primary action follows it, not only the first link of a button row. Marketing page titles use the h1 size and the preset's weight. On `layout: wide` pages running text stops at the reading measure. A pricing grid fills only the recommended plan's button and rings that plan. Every layout starts its column at the header logo, and chrome-less pages drop the footer. The head links `/feed.xml` whenever that page exists unless `modootoday.feed` is `false`. `og:locale` uses the territory form (`ko_KR`) with `og:locale:alternate` for the page's other languages, translated posts link each other with `hreflang`, and `layout: error` pages are `noindex`.
- 1.14: opt-in Search v2 per-language shards and heading anchors, `modootoday.webmcp` (`document.modelContext` only), `modootoday.robots` (`image_preview`, `bing_grounding`, `bing_training`), `nosnippet: true` on `sections:`, `llms-<section>.txt` shards, Liquid-only `layout: sitemap`, `modootoday.translation_lag` with `modootoday-stubs --source-revs`, `layout: robots` `usage_ai_training:` / `content_usage:` / `schemamap:`, `layout: schemamap` and `layout: schema-feed` (`.jsonl`), and `modootoday-marketplace` for Static Agent Marketplace `0.1.0-draft` (see [AI agents](agents.md#static-agent-marketplace)).
  - These change the output of an existing site with no new setting: `layout: author` and `layout: profile` emit `ProfilePage` with `Person` `mainEntity` and articles link author `@id` nodes; non-body chrome carries `data-nosnippet` on valid elements; pages link `/llms.txt` with `rel="describedby"` when `/llms.txt` exists; `modootoday-check` enforces Schema.org v30 `Quantity` subclass rules.
- 1.15: `modootoday.records.<set>` adds `list:` for map-wrapped data files and defaults `key:`/`title:` to `name` for `data: agent_marketplace`, automatically emitting `marketplace_plugin:` and `marketplace_skill:` front matter so marketplace sites keep one source of truth (see [Generated pages](../recipes/generated-pages.md)). Record facts render `{name, url}` maps with safe URL validation. Starter workflows with `modootoday.marketplace` run `modootoday-marketplace . --check` in CI.
- 1.16: opt-in "Make available offline" / "Remove offline copy" button in the page actions menu when `modootoday.pwa` is enabled (Cache API per-page save/remove of the page and same-origin subresources; hidden without JS or service worker support; see [Installable site](../recipes/pwa.md#offline-reading)); Liquid-only `c: contributors` section and build-time repository figures reading `_data/contributors.{yml,json}` or `site.github` with zero JS and zero runtime network calls (`modootoday-check` validates required fields and URL schemes); opt-in click-to-load `modootoday.comments` (`provider: giscus`) facade with zero third-party requests on initial load, explicit CSP exception docs ([CSP](../recipes/csp.md#comments)), and checker rejection of auto-loading comment scripts and iframes.
- 1.17: non-breaking next-major preparation bridge (`modootoday-check --strict-schema` / `modootoday.schema.strict: true`, shadow warnings and full mapping table for older Sass partial paths in [Customize](customize.md), diff line readability and Jekyll 4 line-mark hook docs, and optional `exclusive: true | false | <group>` on `c: details`, `c: faq`, and `c: accordion`), machine-readable standards registry (`lib/modootoday/schema/standards.yml`), hardened SRI/PWA/WCAG/DTCG/feeds/Schema.org v30/WebMCP/RFC 8615 checks, faster byte-identical Liquid/Sass wiring and parallel CI, and improved README, CONTRIBUTING, changelog, `AGENTS.md`, and grouped `llms.txt` readability.
- 1.18: faster builds and CI with no breaking changes: a deterministic, dependency-free `modootoday-cli` GitHub Release tarball with `SHA256SUMS` and an offline Sigstore bundle for Track A starter workflows (`permissions: contents: read`, `nokogiri` optional for `--links`), strict-key `.jekyll-cache` caching without `--incremental` for Track B Actions workflows, parallel `docs site QA` sharding (`QA_SHARD`) with a 320 px table reflow rounding fix, and `1.x`-compatible stylesheet dispatch slimming plus hero `fetchpriority="high"` and zero-JS `reading_progress` checks. See [Performance](performance.md#build-and-ci-performance).
- 1.19: opt-in `layout: security-txt` (RFC 9116, `/.well-known/security.txt`) and `layout: speculation-rules` (WICG JSON, CSP-safe) with `modootoday-check` validators (TDMRep remains out of core), progressive `view-transition-class: mt-chrome`, WCAG 2.2 SC 2.5.8 target-size audit, Trusted Types DOM sink cleanup across theme scripts (zero raw HTML sinks), opt-in `modootoday.search.palette: true` native `<dialog>` command palette reusing search shards and heading anchors, and edge `Accept: text/markdown` + RFC 8288 `Link` / `Speculation-Rules` recipes in [AI agents](agents.md#edge-content-negotiation) and [CSP](../recipes/csp.md#speculation-rules-and-trusted-types).
- 1.20: opt-in versioned docs (`modootoday.versions`) with Liquid prefix matching, header/sidebar switcher, per-version navigation (`nav:`), older/preview `data-nosnippet` notices, default `noindex_older` robots/sitemap exclusion, and `search.json` scoping; plus opt-in BYO Web Push (`modootoday.pwa.push`, `c: push`) with conditional `push-worker.js` import, click-only permission prompt, POST failure rollback, RFC 8292 P-256 public-key validation, and same-origin/scope notification URL checks.
- 1.21: opt-in print extensions for booklets and papers (`modootoday.print: {size: A4|Letter, footer: "..."}`, page `print: workbook|paper` with `author`/`authors` and optional `affiliations`/`keywords`, section `print: false|only|{break: none, page: landscape}`, `---` print page breaks on styled pages, expanded `details`/FAQ answers on styled pages, screen and print counters excluding `.mt-math`), `modootoday-check` print validators, real headless Chromium PDF verification in QA, and an unpublished `print` starter (`example/print/`). Existing `print: true` output is unchanged.
- 1.22: an opt-in "Print / Save as PDF" button inside the `page-actions` menu when `modootoday.print` is enabled (`print.js`, `data-mt-print-act`, `page_actions.print`, works with or without a Markdown twin, strict CSP clean, keyboard arrow/Home/End support for visible buttons in `menu.js`), automatic `modootoday-marketplace --write` sync in starter publishing for theme versions `>= 1.22.0`, sharded CI (`github-pages`, `jekyll39`) and Lighthouse budget workflows preserving aggregate check names, and `docs/` adoption of `modootoday.search.palette: true`, `modootoday.schema.strict: true`, and `docs/speculation-rules.json`. Existing sites without `modootoday.print` emit unchanged markup.
- 1.23: opt-in two-pass headless Chromium PDF build (`script/pdf/build-pdf.mjs`, `script/pdf/outline.mjs`) with bookmark mismatch failure guard and `textContent`-only TOC injection (`[data-mt-pdf-toc]`), gated starter workflow PDF step (`>= 1.23.0` and `modootoday.print.pdf: true`, conditional `fonts-noto-cjk`), non-breaking front matter table captions (`tables: [{index, caption}]`, `mt-t` counter, 23-lang `print.table`), running headers (`modootoday.print.header`), workbook cover metadata (`edition`, `date`, `author`/`authors`), break/outline polish, and the self-contained [Print and PDF migration](../recipes/print-migration.md) checklist and `test/fixtures/sites/print-guide/` fixture. Existing `print: true` output and `md-components v1` stay unchanged.
- 1.24: opt-in Search v2 enhancements (`fuzzy`, `synonyms`, weighted ranking, `facets`, lazy-loaded under `assets/js/modootoday/chrome/search/`), stdlib-only OpenAPI 3.x static generator (`modootoday-stubs --openapi=SPEC`), optional `script/media/{images,og-cards}.mjs`, opt-in build-time `modootoday.backlinks: true`, thin `layout: changelog-feed` wrapping `layout: feed`, opt-in SAM `0.2.0-draft` / Agent Skills Discovery `0.2.0` (`lib/modootoday/marketplace/v02/`), `aipref` / `c2pa` sidecar validation in `modootoday.marketplace`, `QA_TT=1` enforcing Trusted Types Playwright audit, `webmcp.js` `AbortSignal` check, and recipes under `docs/recipes/standards/` and `docs/recipes/media/`. Existing defaults (`0.1.0-draft`, `search.js` v1 behavior, `backlinks: false`) stay unchanged.
- 2.0 (**breaking**): removes all 37 legacy Sass partial paths (`core/chrome/`, `core/inline/`, `section/showcase/`, `section/structure/`; shadowing them is now a checker error — see [Legacy Sass partial paths](customize.md#legacy-sass-partial-paths-next-major-migration-map)), flips `modootoday-check` nested JSON-LD `strict-schema` default to `true` (`--no-strict-schema` / `modootoday.schema.strict: false` opts out), flips `script/tokens-json` default format to DTCG `2025.10` with `$schema` (`--format=legacy` opts out), splits `search.js` into `chrome/search/{loader,query,fuzzy,rank,facets}.js`, adds opt-in content-hashed ESM lookup (`modootoday.asset_version: hash` with `_data/esm_manifest.json`), introduces the colocated component projection pilot (`src/components/content/callout/`, `script/components/components-build --check`), adds progressive CSS Anchor Positioning (`@supports (position-anchor: --mt-zoom)`), and retains ```` ```diff ```` blocks and progressive `tabs.js` (`adr:modootoday/20261216141824`). Zero residual `md-*` / `--md-*` CSS aliases remain.
- 2.1: adds deterministic Sveltia CMS schema generation (`modootoday-stubs --cms=sveltia [--out=admin]`, [Sveltia CMS setup](../recipes/standards/sveltia-cms.md)), multi-language OpenAPI `c: tabs` samples (`cURL`/`JavaScript`/`Python`) with opt-in click-to-run `openapi-try.js` facade (strict CSP, HTTPS-only, zero initial network), zero-dependency stdio Docs MCP server (`script/mcp/docs-mcp.mjs`) plus Cloudflare Worker `/mcp` recipe ([Docs MCP bridge](../recipes/standards/mcp-bridge.md)), and the pure static strict-CSP Theme Customizer under `docs/guides/tools/`. Existing `2.0` defaults stay unchanged.
- 2.2: adds opt-in Track B Pagefind indexing (`modootoday.search.engine: pagefind`, starter workflow gated `>= 2.2.0` on `!remote?`, lazy strict-CSP client adapter keeping Search v2 default on Track A), Wave 2 `src/components/content/` colocation expansion, CSS asset hashing (`script/assets/css-manifest.mjs`, `_data/css_manifest.json`, `_includes/modootoday/assets/css-hashes.html`, [Pagefind and asset hashing](../recipes/standards/pagefind-and-hashing.md)), opt-in cookieless analytics (`modootoday.analytics`: `plausible` | `umami` | `cloudflare`), HTTPS form endpoint validation (`c: subscribe` / `contact`), and sandboxed click-to-load `code-preview.js` ([Analytics, forms, and previews](../recipes/standards/analytics-forms-preview.md)). Existing defaults stay unchanged.

If your pages come from a pre-1.0 draft that allowed fewer `sections:` items than `##` headings, add a plain name (such as `notes`) for each remaining heading: the count must now match, and `modootoday-check` reports the page and both numbers.

A `resume` or `links` page that sets `name:` showed its file name (`resume.md`) as the person's name, because Jekyll replaces `name:` on a page with the file name. Rename the key to `display_name:`; until you do, the title is shown and `modootoday-check` warns.

### Migrating from 1.x to 2.0

Plain Markdown bodies (`md-components v1` in `RULES.md`) stay unchanged. Review these breaking and default changes when moving from `1.24` to `2.0`:

1. **Legacy Sass partial shadows removed**: move any shadowed file from `core/chrome/`, `core/inline/`, `section/showcase/`, or `section/structure/` to its target under `components/<ns>/_<id>.scss` using the full 37-partial table in [Customize](customize.md#legacy-sass-partial-paths-next-major-migration-map). `modootoday-check` now reports legacy shadows as errors.
2. **Nested JSON-LD `strict-schema` defaults to `true`**: fix reported nested object errors, or pass `--no-strict-schema` (or set `modootoday.schema.strict: false`) temporarily while migrating.
3. **DTCG `script/tokens-json` defaults to `2025.10`**: consumers expecting the prior shape should pass `--format=legacy`.
4. **Search modules and hashed ESM manifest**: `search.js` now loads `chrome/search/{loader,query,fuzzy,rank,facets}.js` via `registry.html` `deps`. Opt into per-module content hashes with `modootoday.asset_version: hash` (`_data/esm_manifest.json`, zero inline `importmap`).
5. **Colocated component authoring pilot**: `src/components/content/callout/` projects deterministically via `script/components/components-build --write` / `--check` (`rakelib/fix.rake`, CI).
6. **Code line marks and script-free tabs**: re-evaluated in `adr:modootoday/20261216141824`; ```` ```diff ```` blocks and progressive `tabs.js` remain the supported contracts on classic GitHub Pages.
7. **`md-*` CSS aliases**: zero residual `md-*` / `--md-*` CSS aliases exist (`adr:modootoday/20261029224200`).

### The 1.5 look

1.5 makes the default style flat and neutral: a neutral gray ramp, an opaque 4rem header, no shadows except on menus and search results, plain bordered callouts, buttons and cards without lift, headings at weight 600 and body text at 1.75 line height. Headings are smaller and balanced (h1 2rem, h2 1.5rem, h3 1.25rem, at every width), Korean, Japanese and Chinese pages use a font stack of their own, and Japanese text breaks between phrases where the browser supports it. The token names are the same; only their values change. `modootoday.theme_color` now defaults to `#0a0a0a` in dark mode, the new page background. To keep the 1.4 colors, sizes and shadows, put the old values in the token bridge:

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

Set `modootoday.theme_color: {light: "#ffffff", dark: "#0d1117"}` as well. The header blur, the callout stripe and tint and the button lift are gone and come back only with your own `site_css`.

The header stays one 4rem row at every width. Below 64rem its links move into a menu button (`.mt-nav-sheet`), and the inline copies of group links (`.mt-nav-flat`) are gone, so rules a site wrote for `.mt-nav-flat` now target `.mt-nav-sheet`. Headings no longer set `scroll-margin-top`; anchors land below the header through `scroll-padding-top` on the page. The site name is now `span.mt-site-name` inside `.mt-site-title`: a long name takes a second line in the row (one step smaller below 64rem), a word wider than the space breaks after a dot ("modoo." over "today") or anywhere as a last resort, and text past the second line ends in an ellipsis instead of a cut letter, so rules a site wrote for the title's `white-space` or `text-overflow` now target `.mt-site-name`.

Callouts, quotes and figures follow the same flat style. A callout is a hairline box with 1rem padding whose type color reaches only the 16px icon and the title. Body quotes have a 2px start rule (was 3px), and a `c: quote` section is no longer a filled card but a larger quote with the same rule. Figures, SVG figure frames and embeds have 8px corners (`radius`, was `radius-lg`), captions are 14/20, and an `.mt-illustration-tag` badge sits above the picture instead of over it. The callout rules leave the core sheet for `content/inline.css` and the figure and embed rules for `media/figure.css`, which only pages with one of them link; their partials keep the `components/core/inline/` paths, so a site that shadows one still changes it. With `modootoday.css: bundle` the core sheet still holds them.

Buttons, badges, tabs and cards follow the same flat style. A button is 40px tall (48px in a hero) with 14/20 text at weight 500, and the primary action (the first link of a hero or `c: cta` button row, and the first button of the Marketing pages and Detail pages layouts) is neutral: the foreground color as fill and the background color as text. The accent now fills nothing by default; to keep accent-filled buttons, set the new hooks in a site stylesheet: `:root { --mt-button-primary-bg: var(--mt-primary); --mt-button-primary-fg: var(--mt-primary-foreground); }`. Badges are 20px chips on the `accent` fill, a status badge shows its color as a 6px dot, and a badge that is a link is no longer underlined. Tabs are 40px with a 2px foreground bar under the selected tab. Feature and link cards fit as many 16rem columns as the section holds (`cols-<n>` now counts the section's width, not the window's), and a link card draws its focus ring round the whole card. In the breadcrumb, each chevron ends the item before it.

Heroes, pricing and `c: cta` sections are flat too: a call to action has no tinted panel, and its heading and buttons sit on the text column's start edge on a doc page and centred elsewhere. A hero title is `--mt-hero-title-size` (a new hook, default `clamp(2.5rem, 1.5rem + 3vw, 3.5rem)`) at weight 600, with -0.04em tracking in Latin text and none in Korean, Japanese and Chinese; the lead is 18/28 and at most 36rem wide. The showcase hero splits into two equal columns, puts a solid panel behind the text instead of a gradient, shows its second action as a text link and, below 48rem, gives the scene a full-width 16:9 band; in forced colors the photo and panel are hidden. Pricing plans (`c: pricing` and the `pricing` layout) form one bordered grid with hairline dividers: the recommended plan is the lighter cell with its label in the top corner (no 2px border), every plan's button spans the plan and sits at its bottom, and a grid narrower than 44rem stacks the plans. The selected Monthly/Yearly option is filled with the foreground color.

Posts read on the `narrow` measure (40rem) at 18/28 (18/32 in Korean, Japanese and Chinese), with a title of `clamp(2.5rem, 2rem + 2vw, 3rem)`, and the tag footer no longer adds a second rule under the page meta line. Cover and body images have 8px corners and a hairline border. Post cards lose their box: the 16:9 cover has the corners and the border, the title is 18/28 at weight 600 and underlines on hover, the excerpt stops after two lines, and grid and magazine lists use 18rem columns with a 2rem gap. The blog list now shows the breadcrumb a post shows.

The footer has no fill and more room (3rem above, 2rem below), and the theme can now print one from `_data/nav/footer.yml` (see [Customize](customize.md#footer)). Search results mark the matched words, and the error layout shows a body paragraph of links as a row of chips; its status code is the foreground color at weight 600 (was the accent at 800).

Every layout uses one of three widths: `measure` (45rem) for running text, `container` (75rem) for grids and `narrow` (40rem) for legal pages, the link page, the resume and the search form. Paragraphs and plain lists on the pages of Detail pages, Directory layouts, Marketing pages and Docs extras, and on the `search` page, now stop at the measure instead of running across the container. In a table of four or more columns, code after the first column may break, so such a table fits its text column instead of scrolling.

### How 1.5 pages load the theme

The core sheet keeps only the tokens, the base element rules, the header, the nav and the theme toggle. Every other component moved to a sheet that pages link only when they use it, right after the core sheet (code, callouts and badges, figures, the page footer navigation, the hero, the banner), and the context sheets moved to `assets/css/modootoday/<group>/<name>.css`. The rules and their order are the same, so pages look the same. Theme scripts are ES modules (`<script type="module">`) at `assets/js/modootoday/<group>/<name>.js`, and the header search loads on first use.

- If you shadow `assets/css/modootoday.scss`, copy the 1.5 version or delete your copy. An older copy still builds, but it keeps the moved components in the core sheet as well, so pages load those rules twice.
- If you link a theme sheet or script by hand (in `head-custom.html`, for example), use the new path, and `type="module"` for a script.
- If your stylesheets override a theme component, link them with `site_css`: it always comes after every theme sheet.
