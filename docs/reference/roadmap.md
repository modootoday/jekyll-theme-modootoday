---
nav_order: 50
title: Roadmap
description: What the theme supports today, which stacks it runs on, and the themes of the work planned next.
last_modified_at: 2026-12-25T19:25:56+00:00
---
# Roadmap

## Supported now

- Every component on the [Components](../components/index.md) page, in light and dark, from inline text to page sections and site chrome.
- Every layout in the [Public API](api.md#layouts) list: `doc`, Page shells, Directory layouts, Detail pages, Marketing pages, Blog and news, Docs extras and Documents.
- Content rules (`md-components v1`) that stay plain GitHub Markdown, and a stable [public API](api.md).
- Canonical, `hreflang` and Open Graph tags by default; sitemap and feed when you add the plugins.
- A language switcher, interface labels in every language of the language list, and right-to-left scripts (see the [RTL kitchen sink](../components/kitchen-sink-rtl.md)).
- Markdown twins and `llms.txt` for AI agents ([AI agents](../guides/agents.md)).
- Diagrams, math and charts as static figures, and your own interactive elements ([Figures and widgets](../recipes/figures/index.md)).
- Pages generated from data files on classic GitHub Pages ([Generated pages](../recipes/generated-pages.md)), and header search with a list filter ([Search](../recipes/search.md)).
- A strict Content Security Policy ([CSP](../recipes/csp.md)).
- Documentation in English, Korean and Japanese.
- Five presets that restyle the whole site from one key, and three color inputs (accent, neutral, contrast); see [Presets](../guides/customize.md#presets) and [Brand tokens](../recipes/brand-tokens.md#three-color-inputs).
- Fourteen starter sites, each a template repository with a live demo ([Starter sites](../guides/install.md#starter-sites)).
- An installable site that can be read offline ([Installable site](../recipes/pwa.md)), feeds for blogs and releases, release pages and download tables.
- Heading anchor links, page footer links (edit this page, report an issue, a feedback question), a print stylesheet and crossfading page transitions.
- Search controls: per-page `robots:` directives, a `robots` layout with AI crawler policies, `modootoday-stubs --last-modified` stamps from git, `modootoday-check --rich-results`, an `indexnow` layout and answer-first `summary:` / `sources:` blocks.
- A podcast RSS feed (`layout: podcast-feed`), an accessibility statement layout (`layout: accessibility`), opt-in image zoom, an opt-in reading progress bar, `content_visibility` and synced tab groups (`tabs_sync`).
- Language-sharded search with heading anchors (`h2`/`h3`), plus opt-in WebMCP (`document.modelContext`) declarative and read-only tool registration.
- Opt-in `llms-<section>.txt` shards, a Liquid-only `sitemap` layout with reciprocal `hreflang` links, translation-lag notices from `source_rev`, Bing `ai-grounding` and `ai-training` meta controls, IETF `aipref` `content_usage`, and NLWeb `schemamap` / `schema-feed` (`.jsonl`) layouts.
- Static Agent Marketplace (`modootoday-marketplace`) publishing canonical catalogs, deterministic archives, checksums, and ordered discovery links.
- Single-source record generation from `_data/agent_marketplace.json` and CI drift checks for marketplace sites.
- "Make available offline" in the page actions menu when `modootoday.pwa` is enabled.
- A build-time `c: contributors` section and repository figures (zero JS, zero runtime network calls), plus opt-in click-to-load `modootoday.comments` (`provider: giscus`) with checker blocking for auto-loading embeds.
- Opt-in strict nested structured-data checks (`--strict-schema` / `modootoday.schema.strict`), migration diagnostics for older Sass partial paths, diff styling with Jekyll 4 line-mark hook docs, and optional `exclusive:` grouping on `c: details`, `c: faq`, and `c: accordion`.
- Verified `modootoday-cli` release tarball with offline Sigstore bundle for Track A starters, strict-key `.jekyll-cache` for Track B workflows, parallel `docs site QA` sharding with a 320 px table reflow rounding fix, and `1.x`-compatible stylesheet/hero/scroll-progress checks.
- Opt-in `layout: security-txt` (RFC 9116), `layout: speculation-rules` (WICG JSON), progressive `view-transition-class`, WCAG 2.2 SC 2.5.8 target-size audit, Trusted Types sink cleanup across theme scripts, and opt-in `Cmd/Ctrl+K` command palette (`modootoday.search.palette: true`).
- Opt-in versioned docs (`modootoday.versions`) with Liquid prefix matching, header/sidebar switcher, per-version navigation, older/preview notices, and `noindex_older`/search scoping; plus opt-in BYO Web Push (`modootoday.pwa.push`, `c: push`) with conditional `push-worker.js` import and RFC 8292 public-key checks.
- Opt-in print extensions (`modootoday.print: {size: A4|Letter, footer}`, page `print: workbook|paper`, section `print: false|only|{break: none, page: landscape}`, `---` print breaks, expanded `details`/FAQ answers on styled pages, screen and print numbering excluding `.mt-math`) and real headless Chromium PDF checks.
- Opt-in "Print / Save as PDF" `page-actions` button when `modootoday.print` is enabled (`print.js`, `data-mt-print-act`, `page_actions.print`, works with or without a Markdown twin, strict CSP clean, keyboard navigation for visible menu buttons), automatic marketplace `generator.version` sync on starter publishing (`>= 1.22.0`), sharded CI and Lighthouse budget runs, and live docs adoption of `search.palette`, `schema.strict`, and `speculation-rules`.
- Opt-in two-pass headless Chromium PDF build (`script/pdf/build-pdf.mjs`) with bookmark mismatch checks and `textContent`-only TOC injection (`[data-mt-pdf-toc]`), gated starter workflow PDF step (`>= 1.23.0`, `modootoday.print.pdf: true`, conditional `fonts-noto-cjk`), front matter table captions (`tables:`, `mt-t` counter, `print.table`), running headers (`modootoday.print.header`), workbook cover metadata (`edition`, `date`, `author`/`authors`), and the self-contained [Print and PDF migration](../recipes/print-migration.md) checklist and fixture.
- Opt-in Search v2 (`fuzzy`, `synonyms`, weighted ranking, `facets`), stdlib-only OpenAPI 3.x generator (`modootoday-stubs --openapi`), optional `script/media/{images,og-cards}.mjs`, build-time `modootoday.backlinks`, thin `layout: changelog-feed`, opt-in SAM `0.2.0-draft` / Agent Skills Discovery `0.2.0` helpers, `aipref` / `c2pa` sidecar checks, `QA_TT=1` Trusted Types enforcement audit, and recipes under `docs/recipes/standards/` and `docs/recipes/media/`.
- `2.0.0` cleanup: all 37 legacy Sass partial paths removed (errors in `modootoday-check`), `strict-schema` default `true`, DTCG `2025.10` default, `search.js` split (`loader`/`query`/`fuzzy`/`rank`/`facets`), opt-in content-hashed ESM manifest (`asset_version: hash`), colocated component projection pilot (`src/components/content/callout/`), and progressive CSS Anchor Positioning.
- `2.1.0` DX and AI/API: Sveltia CMS schema generator (`modootoday-stubs --cms=sveltia`), multi-language OpenAPI `c: tabs` samples and click-to-run `openapi-try.js` facade, zero-dependency stdio Docs MCP server (`script/mcp/docs-mcp.mjs`) with Cloudflare Worker `/mcp` recipe, and static strict-CSP Theme Customizer under `docs/guides/tools/`.
- `2.2.0` scale and polish: Track B opt-in Pagefind (`modootoday.search.engine: pagefind`), Wave 2 `src/components/content/` colocation, CSS asset hashing (`script/assets/css-manifest.mjs`), cookieless `modootoday.analytics` (`plausible` | `umami` | `cloudflare`), HTTPS form endpoint validation, and sandboxed click-to-load `code-preview.js`.
- `2.3.0` edge MCP, multi-protocol specs, academic publishing, and local DX: deployable Cloudflare Worker `/mcp` (`script/mcp/worker-mcp.mjs`), OpenAPI 3.1 `webhooks`/bounded `$ref`/examples plus GraphQL SDL & AsyncAPI (`--spec`), stdlib BibTeX/CSL-JSON & `.ipynb` converters (`--academic`), and local authoring wrapper (`script/dev/serve.rb`).
- `2.4.0` colocation, Baseline UI, audits, and localization: Waves 3–4 `src/components/` (`26/56`), progressive `commandfor` (`invoker.js`) & `::scroll-marker` (no `@supports selector(...)`), `modootoday-check --report=json|md`, opt-in SSRF-safe `--links --external`, and `modootoday-stubs --translation-lag [--json]`.
- `2.5.0` complete colocation, AI/API DX, governance, and platform milestone: strict SemVer 2.0.0 & zero-residual release policy (`adr:modootoday/20261225014501`), **56/56** component colocation (`components-build --check` 100% coverage), edge MCP UTF-8/resources/prompts + Deno/Vercel adapters, opt-in BYO `modootoday.ai_search` & API playground v2 (Go/Ruby/HTTPie, `graphql-try.js`), JSON Schema `2020-12`, loopback dev overlay, `--federate`, `--snapshot-version`, print binding/2-column papers, SVG QR, Marimo `.py`, APA/IEEE CSL, `script/bench/scale.rb`, opt-in `modootoday.indieweb`, `layout: slides`, interactive chart facade, and 30 built-in theme locales.
- `2.6.0` dual-track build engine & 8-crate native workspace ([guide](../recipes/standards/print-academic-and-scale.md#4-dual-track-build-engine-and-native-workspace)): opt-in `modootoday.build` (`_data/build_index.json` schema v1, `baseurl`-aware `NavCache`, `DiffCache`, `OutputCache` for pages and collection documents, `TransformBridge`, `modootoday-stubs --precompute`, file-sharded `modootoday-check --jobs=N`) paired with an optional, pure-Ruby-gem-safe 8-crate Rust workspace (`crates/jekyll-modootoday-*` incl. `transform` and 9th C-ABI symbol `jekyll_modootoday_transform_html`, `SafeRoot` dir cache + direct `write_all`, `rayon::join` + `global_digest` skip, parallel `scan.rs`, `build --baseurl --flat-urls`, `audit --baseurl=PREFIX`) with 3-target (`linux-x86_64`, `linux-arm64`, `macos-arm64`) Sigstore-attested release archives.
- `2.7.0` native DX, syntax highlighting, scale sharding, and authoring UX: pure-safe Rouge-compatible Rust highlighter, `flat_urls` directory sharding (`--shard-depth=1|2`), Search v2 per-language shards (`search*.json`), `jekyll-modootoday watch`, `jekyll-modootoday-native` CLI (`install`/`doctor`/`path`), 4-target release matrix (`+ windows-x86_64`) with parallel `push` tests, `serve.rb --native`, shell prompt-strip copy + wrap toggle + `.mt-code-terminal` + syntax contrast test, `modootoday-check --freshness[=DAYS]`, `modootoday-stubs --eject=<ns>/<id>|list`, Skills over MCP (`skills/list`, `skill://`), expanded declarative WebMCP forms, and command palette `<mark>` snippets + quick actions.
- `2.8.0` standards, feedback UX, doc series, and native preview server: `layout: rsl` (RSL 1.0) + `robots.html` `license:`, `layout: json-feed` (JSON Feed 1.1), `layout: mcp-card` (`.well-known/mcp.json`), `modootoday.page_actions.open_in` (`claude`/`chatgpt`/`perplexity`), tracker-free `modootoday.feedback.endpoint` + `comment:` (`feedback.js`), `doc` `series:`/`series_order:` + `doc_reading_time` (`ko` 400 chars/min), 25-language pure-safe Rust highlighter, Tier-3 `--theme-shell` strict-CSP HTML wrapper, and loopback `jekyll-modootoday serve` with `/__mt_reload` SSE live reload.
- `2.9.0` agent discovery, edge negotiation, knowledge UX, and full Tier-3 chrome: `layout: api-catalog` (RFC 9727 `/.well-known/api-catalog`), `layout: agent-card` (A2A `/.well-known/agent-card.json`), MCP SEP-1649 `/.well-known/mcp/server-card.json`, `pages.yml` `include-hidden-files: true` guard, `modootoday-check --llms-budget[=TOKENS]`, deployable `script/edge/markdown-negotiate.mjs` + Worker/Vercel/Deno adapters, opt-in `modootoday.link_preview` and `modootoday.backlinks_graph`, plus Rust native `_config.yml` defaults (`--title`/`--lang`/`--preset`), full `--theme-shell` chrome, and loopback `/__mt_reload.js` auto-reload.

## Compatibility

- The stacks the theme runs on are listed under [Install > Requirements](../guides/install.md#requirements).
- Changes to the public API are listed in the [Changelog](changelog.md); [Migrate and upgrade](../guides/upgrade.md) says what to change in a site.

## Next

The work planned next, in no promised order. New components and options are added without breaking existing sites.

- Future minor milestones will focus on community feedback, incremental native parity, and additional starter/recipe guides.

Re-evaluated in `2.0.0` ([decision](https://github.com/modootoday/jekyll-theme-modootoday/blob/main/.spec/adr/20261216141824-code-line-marks-and-script-free-tabs-stay-out-of-1-x.adr.md)): ```` ```diff ```` blocks and progressive `tabs.js` remain the supported contracts until classic GitHub Pages supports fenced line-mark attributes and script-free tabs match WAI-ARIA keyboard behavior.
