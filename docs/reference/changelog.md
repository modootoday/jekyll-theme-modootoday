---
nav_order: 40
title: Changelog
description: Every release of the theme, newest first, with a one-line lead for each change and a link to its full notes.
feed: /changelog.xml
releases_feed: https://github.com/modootoday/jekyll-theme-modootoday/releases.atom
last_modified_at: 2027-01-02T07:42:42+00:00
---
# Changelog

Every release, newest first, with the opening words of each change. The full entries, with the reasons and the decisions they cite, are in [CHANGELOG.md](https://github.com/modootoday/jekyll-theme-modootoday/blob/main/CHANGELOG.md); each version links its release on GitHub. To move a site to a newer release, read [Migrate and upgrade](../guides/upgrade.md). Feed readers can follow [this list as Atom](../changelog.xml), one entry per release, or [GitHub's releases feed](https://github.com/modootoday/jekyll-theme-modootoday/releases.atom).

<!-- spec:docs-index:begin -->
## 2.25

### [2.25.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.25.0) – 2027-01-02

2.25.0 brings full starter layout parity to the native Rust `--theme-shell` pipeline and adds opt-in loopback-only live diagnostics while staying wire-compatible on `ABI_VERSION = 1` with zero new Cargo dependencies.

- **Added (1)**
  - Added additive `ABI_VERSION = 1` layout extension types
- **Changed (1)**
  - Updated EN/KO/JA docs, refreshed stamps and `source_revs.yml`, and registered `--studio` …

## 2.24

### [2.24.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.24.0) – 2027-01-02

2.24.0 expands the zero-plugin API portal and CV tooling while staying non-breaking on `md-components v1`.

- **Added (1)**
  - Added multi-language OpenAPI SDK snippets with auth/header placeholders, Python literals …

## 2.23

### [2.23.1](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.23.1) – 2027-01-01

2.23.1 replaces the hand-maintained pipe-delimited asset registry table with declarative YAML sources under `src/assets/` (`sheets.yml`, `sections.yml`, `scripts.yml`, `fixed.yml`) and a stdlib-only projector…

- **Changed (1)**
  - Generate domain-split asset registry from src/assets/*.yml

### [2.23.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.23.0) – 2027-01-01

2.23.0 focuses on root-cause structural hygiene, cleaner diagnostics, GitHub Actions parity, and an opt-in cookieless zero-result search bridge while staying non-breaking on `md-components v1`.

- **Added (1)**
  - Split registry fixed rows, de-saturate dirs, fix drift/actions, add search zero_endpoint

## 2.22

### [2.22.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.22.0) – 2027-01-01

2.22.0 consolidates shared Ask-AI and migrator infrastructure, ships Option B analytics, authoring, and migration tools, hardens security, and expands native Rust standalone parity while staying non-breaking on…

- **Added (5)**
  - Unify Ask-AI client, add palette RAG, and expand openapi-try contract
  - Add directory, archive, changelog, and roadmap parity and CSS HMR SSE
  - Add cookieless AI/MCP/search-zero analytics worker and report viewer
  - Add static strict-CSP Section Builder for md-components v1
  - Add Hugo, Astro Starlight, and Obsidian adapters
- **Changed (2)**
  - Shared Migrate::Walker, init profiles, CodeQL #50 fix, and pinned doc-drift workflow
  - Register v2.22.0 tools, upgrade notes, and CLI docs
- **Fixed (1)**
  - Use hyphenated script keys and keep registry within 145L
- **Security (2)**
  - Resolve v2.22.0 audit findings
  - Harden edge markdown escaping and migrate linear parsers

## 2.21

### [2.21.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.21.0) – 2026-12-31

2.21.0 expands interactive authoring, AI discovery, CI automation, native rendering parity, and onboarding while staying non-breaking on `md-components v1`.

- **Added (5)**
  - Add Theme Customizer v2 with DTCG `2025.10` JSON export, allowlisted `#hash` share URLs …
  - Add opt-in search palette Ask AI streaming
  - Add reusable PR doc-drift workflow
  - Add native Rust `--theme-shell` layout parity for `home`, `hub`, `blog`, and `news` with …
  - Add multi-platform `--import=` migrator
- **Changed (2)**
  - Refactor `openapi-try` v2 to reuse `api/{http-client,json-tree,session-auth}.js` with …
  - Update EN/KO/JA `upgrade`, `roadmap`, `cli`, `theme-customizer`, and `configuration` …

## 2.20

### [2.20.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.20.0) – 2026-12-31

2.20.0 reclaims `702 B` gzip (`-12.0%`) in `modootoday-components.css` (`5,866 -> 5,164 B` / `5,888 B` cap) by moving demo-only `showcase` styles to conditional loading, and ships zero-dependency deterministic…

- **Added (3)**
  - Add zero-dependency `script/assets/minify-site.mjs` and `script/assets/precompress.mjs`
  - Add opt-in native `jekyll-modootoday build --minify-html` and loopback `serve` `.br`/`.gz` …
  - Add `actions/cache@v5` with prefix `restore-keys` for Playwright browsers across CI …
- **Changed (4)**
  - Move `showcase` stylesheet from `modootoday-components.css` to conditional `css` loading
  - Replace `| pop` in `image-dims.html` with pure Liquid 4.0.4 array slicing for standalone …
  - Harden `test/system/site/install-browser.sh` with cache-hit `install-deps` fast path …
  - Update EN/KO/JA `roadmap`, `upgrade`, `cli`, and `compression-dictionaries-and-ide` …

## 2.19

### [2.19.1](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.19.1) – 2026-12-31

2.19.1 wires `_includes/modootoday/markdown/figures/image-dims.html` into `_includes/modootoday/links/content.html` (guarded by `site.data.image_dims.size > 0 and _h contains "<img "`) so every layout extending…

- **Fixed (2)**
  - Inject `image_dims` attributes via `links/content.html` across all layouts extending …
  - Normalize whitespace in `image-dims.html` before checking existing `width`, `height`, and …

### [2.19.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.19.0) – 2026-12-31

2.19.0 eliminates extra clicks in top navigation by rendering items that carry both `url:` and `items:` as direct 1-click links in the desktop header row and clickable section links in the mobile menu sheet (with…

- **Added (4)**
  - Render top-nav items with `url:` and `items:` as direct 1-click links and clickable …
  - Generate concise 8-row CLI summary tables in READMEs while keeping full tables in …
  - Add three strict-CSP static SVG diagrams
  - Add automated docs bloat lint covering ADR leaks, table cells, prose lines, and README …
- **Changed (2)**
  - Restructure and trim `configuration`, `upgrade`
  - Tighten CLI `--help` descriptions and remove internal ADR references from public guides …
- **Fixed (2)**
  - Align `nav.html` and `nav-sheet.html` handling of `url: false` groups and external …
  - Fix EN/KO/JA glossary terms across `README.ko.md` and `docs/index.{ko,ja}.md`

## 2.18

### [2.18.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.18.0) – 2026-12-30

2.18.0 strengthens repository hygiene and contributor feedback loops by synchronizing package metadata, adding `bundle exec rake fix` (running all deterministic generators including doc timestamps and source…

- **Added (4)**
  - Add zero-JS code collapse, clean diff copy, and shared Ruby/Rust parity corpus
  - Add MCP 2026-07-28 cache hints, weak ETag/304 handling, and progressive CSS reading-flow …
  - Add rake fix, fast-gate, HTML5 duplicate-attribute checker, and Rust theme-shell parity
  - Document 2.18 features across EN/KO/JA guides and references
- **Fixed (3)**
  - Merge external-link rel attributes without duplicates using strict Liquid 4.x syntax
  - Sync package metadata and restore CLI reference table formatting
  - Decompose Rust cli/render modules and refresh PillarUx feature key tracking

## 2.17

### [2.17.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.17.0) – 2026-12-29

2.17.0 improves code authoring by making `tabs.js` compatible with `.mt-code-title` blocks via DOM-only wrapping, adding zero-JS strict-CSP `[!code start:N]` (`1..999999`, `data-mt-ln` + CSS `attr(data-mt-ln)`)…

- **Added (5)**
  - Support code titles in tabs, [!code start:N], and compact registry
  - Add standalone install, subscribe, tabs, accordion, and split c
  - Add offline A2A OpenSSL JWS verification and MCP edge hardening
  - Add gemini and grok open_in plus opt-in doc_feedback bar
  - Document v2.17.0 features and promote ADRs
- **Security (1)**
  - Harden JWS, Origin, code directive, and inline config parsing

## 2.16

### [2.16.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.16.0) – 2026-12-29

2.16.0 closes all remaining 2.15 follow-ups across MCP Apps hardening (`initialize` `capabilities.ui: {}`, strict `mimeType` allowlist, default `_meta.ui.csp` on HTML and SVG payloads, and wildcard/control…

- **Added (4)**
  - Add RFC 9842 dictionary headers, A2A JCS verifier, and IDE schema CLI
  - Add standalone code_annotations, shortlink pruning, and showcase c
  - Add zero-JS line numbers, code titles, and word highlights
  - Add progressive CSS Carousel and academic Chicago/ipynb parity
- **Changed (1)**
  - Update EN/KO/JA guides, add RFC 9842/IDE recipe, promote 5 ADRs
- **Fixed (1)**
  - Close v2.15 P2 gaps across MCP Apps, css-manifest, registry, and AAA

## 2.15

### [2.15.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.15.0) – 2026-12-28

2.15.0 adds opt-in syntax-preserving code line annotations (`modootoday.code_annotations: true`, default `false`) with zero JavaScript across Track A Liquid and Track B `TransformBridge` (`[!code ++]`, `[!code --]`,…

- **Added (3)**
  - Add extra c: section renderers and shortlink redirect parity
  - Add opt-in syntax-preserving code annotations
  - Add declarative headers, bot-auth JWKS, and MCP Apps ui:// metadata
- **Changed (1)**
  - Update EN/KO/JA guides, add recipes, promote 4 ADRs to active
- **Fixed (3)**
  - Forward image_dims in TransformBridge and right-size 8 JS caps
  - Resolve verifier P1/P2 audit findings and refresh generated manifests
  - Register bot-auth in layout map, stamp source_revs, and fix R3 descriptions
- **Security (1)**
  - Tighten double-encoded %2f and top-level JWKS secret checks

## 2.14

### [2.14.1](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.14.1) – 2026-12-28

2.14.1 fixes three issues discovered while dogfooding `2.14.0` across starter sites.

- **Fixed (1)**
  - Resolve filetree target-size, inline math, and relative image dims

### [2.14.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.14.0) – 2026-12-27

2.14.0 closes the `2.13.0` follow-ups (localizing `backlinks-global.js` with 7 new keys across all 30 locales / 327 keys, moving `backlinks-global.test.js` into `npm test`, and hardening `math.html` and `figures.rb`…

- **Added (1)**
  - Wire Rust image dims/sections, add OpenAPI 3.2, A2A v1.0, social comments, and shortlinks

## 2.13

### [2.13.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.13.0) – 2026-12-27

2.13.0 adds build-time image dimensions (`modootoday-stubs SRC --image-dims` with shared PNG/GIF/WebP/JPEG/AVIF/SVG parsing and automatic `width`, `height`, and `decoding="async"` injection in Liquid and Rust),…

- **Added (2)**
  - Lock in 14/14 strict AAA/TT gates and complete Wave 7 orbit cleanup
  - Add auto image dims, css compact, universal AEO, MCP 2026-07-28, UX, and native sections
- **Fixed (3)**
  - Update starter-gitlinks to PR flow, fix starters.yml checks, sync saas CLS fix
  - Update workflow_test permissions and sync docs CLS fix
  - Replace regex SVG tag scan and match dart-sass attribute quoting

## 2.12

### [2.12.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.12.0) – 2026-12-27

2.12.0 resolves the remaining `2.11.2` follow-ups and establishes the automated AAA starter quality engine ahead of the 14-starter upgrade waves.

- **Added (2)**
  - Add `--aaa` 6-pillar scorecard and rake starters:aaa
  - Add >=2.12.0 stub sync, AAA README, vector CI gate, and QA_TT
- **Fixed (1)**
  - Place doc reading time after sections and ship classic-Pages-safe SKILL.md stub

## 2.11

### [2.11.2](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.11.2) – 2026-12-26

2.11.2 completes cross-OS verification across all four native release targets (`linux-x86_64`, `linux-arm64`, `macos-arm64`, `windows-x86_64`) with precompiled CSS bundles, superseding gem-only `2.11.0` and `2.11.1`.

- **Fixed (1)**
  - Escape Windows paths in audit_test and add cross-OS Rust CI

### [2.11.1](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.11.1) – 2026-12-26

2.11.1 fixes cross-platform portability issues in the optional native Rust engine so all four release targets (`linux-x86_64`, `linux-arm64`, `macos-arm64`, `windows-x86_64`) pass verification and ship with…

- **Fixed (1)**
  - Fix macOS system-symlink writes and Windows unix-only tests

### [2.11.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.11.0) – 2026-12-26

2.11.0 closes gaps across the optional pure-safe Rust engine, 2026 web and agent standards, strict-CSP/Trusted Types frontend security, 30-locale i18n, and CI hardening while preserving classic GitHub Pages…

- **Added (4)**
  - Standalone parity, vectors, build hardening, and CSS bundling
  - Tighten asset/link/jsonld checks and add css, a11y, budget, freshness, and sarif
  - Add tdmrep, content-signal, SAM 0.2, SARIF, stubs, and script hardening
  - Harden CSP/TT, add feature CSS, and expand 30-locale i18n

## 2.10

### [2.10.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.10.0) – 2026-12-26

2.10.0 advances the zero-Jekyll native engine, docs verification, and interactive reading workflows while keeping classic GitHub Pages compatibility unchanged.

- **Added (3)**
  - Add SEP-1649 v1 mcp-card, `--code-lint`, and `--doc-drift`
  - Add hybrid search, sandboxed JS runner, and cap headroom
  - Standalone theme asset copying and feed/robots emission

## 2.9

### [2.9.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.9.0) – 2026-12-26

2.9.0 completes the agent discovery triangle with opt-in `layout: api-catalog` (RFC 9727 `/.well-known/api-catalog`), `layout: agent-card` (A2A `/.well-known/agent-card.json`), and MCP SEP-1649…

- **Added (3)**
  - Add opt-in link preview popover and backlinks knowledge graph
  - Add api-catalog, agent-card, SEP-1649, pages guard, llms budget, and edge markdown
  - Add full theme-shell chrome, _config.yml reader, and loopback auto-reload

## 2.8

### [2.8.1](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.8.1) – 2026-12-25

2.8.1 fixes GitHub Pages artifact packaging for non-marketplace starters that declare dot-prefixed entries (such as `.well-known`) in `_config.yml` `include:`.

- **Fixed (1)**
  - Upload hidden dot-prefixed includes on Pages

### [2.8.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.8.0) – 2026-12-25

2.8.0 brings modern AI licensing, discovery, and reader workflows alongside a practical Tier-3 native authoring loop: new opt-in layouts add RSL 1.0 (`layout: rsl` plus `robots.html` `license:`), JSON Feed 1.1…

- **Added (3)**
  - Add 25-lang highlighter, theme shell, and loopback serve with SSE
  - Add RSL, JSON Feed, MCP card, open-in AI, feedback widget, and doc series
  - Add RSL, JSON Feed, MCP card, open_in, feedback endpoint, and doc_reading_time checks
- **Fixed (1)**
  - Resolve verifier findings, update docs stamps and starter map

## 2.7

### [2.7.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.7.0) – 2026-12-25

2.7.0 completes the native build engine and modern developer experience: the optional Rust workspace adds a pure-safe Rouge-compatible syntax highlighter for 12+ languages, opt-in flat-URL hex-prefix sharding…

- **Added (3)**
  - Add Rouge highlighter, flat-URL sharding, search shards, and watch CLI
  - Add native manager CLI, 4-target release matrix, freshness, and eject
  - Add code UX, Skills over MCP, WebMCP forms, and palette actions

## 2.6

### [2.6.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.6.0) – 2026-12-25

2.6.0 adds a dual-track `100k+`-page build engine: opt-in Ruby acceleration (`modootoday.build`) with `O(1)` lookup indices, localized `NavCache`, `OutputCache` for pages and writable collections with neighbor…

- **Added (6)**
  - Add Ruby build engine, O(1) lookups, caches, and parallel check
  - Add 7-crate Rust workspace, Fiddle FFI, CLI, and parity tests
  - Add NavCache baseurl, OutputCache, HTML-sharded parallel check, and transform bridge
  - Add jekyll-modootoday-transform crate and 9th C-ABI symbol
  - Add baseurl AuditConfig, anchor/scheme checks, and parallel walk
  - Complete Wave-3 v2.6.0 zero-residual finish
- **Changed (3)**
  - Optimize manifest disk cache, align FFI ABI, and record 100k benchmarks
  - Cache SafeRoot dirs, add flat_urls, parallelize scan and emit_outputs
  - Bound SafeRoot dir cache and add flat-URL audit aliases
- **Fixed (2)**
  - Harden NavCache escaping, atomic writes, and symlink checks
  - Localize NavCache, ignore volatile config in OutputCache, accept JSON-LD @graph

## 2.5

### [2.5.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.5.0) – 2026-12-25

2.5.0 completes 100% component colocation (`56/56` under `src/components/<ns>/<id>/` with byte-identical projection and full-coverage checks), codifies strict SemVer 2.0.0 and zero-residual release completeness…

- **Added (3)**
  - Complete 56/56 colocation, harden MCP, and codify SemVer gate
  - Add Ask-AI facade, API playground v2, JSON schemas, overlay, federation, and snapshots
  - Complete print, academic, IndieWeb, slides, charts, 30 locales, and O(N) scale

## 2.4

### [2.4.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.4.0) – 2026-12-24

2.4.0 colocates 20 more components across `content`, `chrome`, `structure`, and `data` into `src/components/<ns>/<id>/` (26/56 total, byte-identical projection with `components-build --check`), adds a lightweight…

- **Added (2)**
  - Colocate Waves 3-4 components to reach 26/56
  - Add AEO audit report, SSRF-safe external link check, and translation lag CLI
- **Changed (1)**
  - Stage v2.4.0 audit-and-localization recipe and upgrade, api, roadmap updates

## 2.3

### [2.3.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.3.0) – 2026-12-24

2.3.0 adds a zero-dependency Cloudflare Worker Streamable HTTP MCP template (`script/mcp/worker-mcp.mjs`, protocol version `2025-03-26`) with `Accept: text/markdown` negotiation and strict origin allowlisting, plus a…

- **Added (3)**
  - Add OpenAPI 3.1 webhooks and GraphQL/AsyncAPI generators
  - Add stdlib BibTeX/CSL-JSON and Jupyter notebook converters
  - Wire `--academic` CLI, refresh README tables, promote v2.3.0 ADRs
- **Changed (1)**
  - Stage v2.3.0 recipes and upgrade, api, roadmap updates
- **Fixed (1)**
  - Resolve Stage 1 verifier P1 and P2 hardening notes

## 2.2

### [2.2.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.2.0) – 2026-12-24

2.2.0 adds opt-in Track B Pagefind indexing (`modootoday.search.engine: pagefind`, starter workflow gated `>= 2.2.0` on `!remote?`) with a lazy strict-CSP client adapter that keeps built-in Search v2 as the default…

- **Added (3)**
  - Add Track B Pagefind config/workflow and Wave 2 component colocation
  - Add cookieless analytics and HTTPS form endpoint validation
  - Wire pagefind data-engine hook and promote v2.2.0 specs
- **Changed (2)**
  - Stage v2.2.0 recipes and upgrade, api, roadmap updates
  - Document modootoday.analytics and CSS asset hashing
- **Security (1)**
  - Resolve Stage 2 verifier P2 hardening notes

## 2.1

### [2.1.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.1.0) – 2026-12-24

2.1.0 adds a deterministic Sveltia CMS schema generator (`modootoday-stubs --cms=sveltia`), multi-language OpenAPI request samples (`c: tabs` for cURL, JavaScript, and Python), and an opt-in click-to-run…

- **Added (3)**
  - Add Sveltia CMS generator and OpenAPI samples/try-it contract
  - Add static strict-CSP theme customizer tool
  - Wire page.openapi_try include and promote v2.1.0 ADRs
- **Changed (1)**
  - Stage v2.1.0 recipes, mcp standard, and docs updates

## 2.0

### [2.0.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.0.0) – 2026-12-24

2.0.0 consolidates all 37 legacy Sass partials into `_sass/modootoday/components/<ns>/`, introduces the `src/components/content/callout/` colocation projection pilot (`script/components/components-build`), and…

- **Changed (2)**
  - Migrate 37 Sass partials, add component projection, flip strict schema & DTCG defaults
  - Add v2.0.0 migration guide, promote Stage 4 ADRs, archive plan
- **Fixed (1)**
  - Move components-build into script/components/ to satisfy 12-file cap

## 1.24

### [1.24.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.24.0) – 2026-12-24

1.24.0 adds opt-in support for Static Agent Marketplace `0.2.0-draft` and Agent Skills Discovery `0.2.0`, AIPREF and C2PA sidecar validation, an enforcing Trusted Types Playwright audit, and stricter…

- **Added (1)**
  - Add search v2 modules, OpenAPI stubs, media scripts, backlinks, and changelog-feed
- **Changed (1)**
  - Document v1.24.0 standards, search v2, openapi, media, and backlinks
- **Fixed (1)**
  - Require sharp for AVIF resize, guard synonym prototype keys, reject backslash `--out`

## 1.23

### [1.23.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.23.0) – 2026-12-23

1.23.0 adds an opt-in two-pass Chromium PDF generator with bookmarked table-of-contents page numbers, localized semantic table captions, running print headers, and workbook cover metadata while keeping existing…

- **Added (2)**
  - Add opt-in two-pass PDF workflow steps for v1.23+
  - Add 2-pass PDF TOC builder, table captions, and print extensions
- **Changed (1)**
  - Document v1.23.0 two-pass PDF, table captions, and migration kit
- **Fixed (1)**
  - Pass `--base` to two-pass PDF build on both stacks

## 1.22

### [1.22.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.22.0) – 2026-12-23

1.22.0 removes release-time marketplace drift, adds a strict-CSP Print / Save as PDF action to page menus, and cuts PR CI run times by sharding `github-pages`, `jekyll39`, and Lighthouse budget jobs.

- **Added (2)**
  - Auto-sync marketplace catalog on publish for v1.22+
  - Add Print / Save as PDF action to page actions
- **Changed (1)**
  - Document v1.22.0 print action, ci shards, and demos

## 1.21

### [1.21.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.21.0) – 2026-12-23

1.21.0 introduces opt-in print extensions for booklets and papers while keeping existing `print: true` output byte-identical.

- **Added (1)**
  - Add opt-in print extensions

## 1.20

### [1.20.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.20.0) – 2026-12-23

1.20.0 adds two non-breaking opt-in capabilities alongside compatibility fixes while keeping existing sites unchanged by default.

- **Added (2)**
  - Add opt-in versioned docs
  - Add opt-in BYO Web Push
- **Fixed (1)**
  - Fix modootoday-check crash when a site contains an empty .txt file

## 1.19

### [1.19.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.19.0) – 2026-12-22

1.19.0 expands standards compliance, accessibility, and opt-in discovery while preserving strict CSP and `1.x` compatibility.

- **Added (1)**
  - Add WP4-WP6 web standards, Trusted Types cleanup, target-size audit, and opt-in palette
- **Changed (2)**
  - Draft v1.19 upgrade, roadmap, API, CSP, edge negotiation, and standards registry
  - Stamp v1.19 pages and source_revs
- **Fixed (1)**
  - Address Stage 2 audit P1/P2 findings and add regression tests

## 1.18

### [1.18.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.18.0) – 2026-12-22

1.18.0 focuses on release verification speed, CI parallelism, and runtime efficiency without changing public `1.x` authoring or CSS shadowing contracts.

- **Changed (4)**
  - Ship attested CLI tarball, shard docs QA, and fix 320px table reflow
  - Draft v1.18 upgrade, performance, roadmap, and SLSA/Sigstore registry
  - Stamp last_modified_at and source_revs for v1.18 docs
  - Stamp last_modified_at after source_rev sync
- **Fixed (3)**
  - Cap pages.yml.erb at 150 lines and pin attestation source-ref
  - Cap standards.yml at 150 lines and sync translation source_rev
  - Guard shard report, gate 1.18 pages.yml, and update CHANGELOG

## 1.17

### [1.17.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.17.0) – 2026-12-21

1.17.0 completes the non-breaking `1.x` preparation bridge alongside broad standards, security, performance, and documentation improvements.

- **Added (4)**
  - Add `--strict-schema` and modootoday.schema.strict
  - Warn on legacy Sass partial shadows and document migration map
  - Add diff styling, J4 line-mark docs, and exclusive disclosure groups
  - Add standards.yml SSOT, spec checks, and commit-check coverage
- **Changed (2)**
  - Optimize Liquid/Sass wiring, checker caching, and parallel CI
  - Improve human/agent readability, group llms.txt, and close out v1.17 docs
- **Fixed (2)**
  - Harden SRI, custom elements, PWA routing, WCAG contrast, and DTCG
  - Harden Atom/RSS feeds, Schema.org v30, WebMCP, and RFC 8615
- **Security (1)**
  - Resolve verifier findings across SRI, WebMCP, feeds, Schema, and SAM

## 1.16

### [1.16.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.16.0) – 2026-12-21

1.16.0 ships the three remaining non-breaking `1.x` roadmap features.

- **Added (3)**
  - Add Make available offline page action
  - Add build-time c: contributors section and repo figures
  - Add opt-in click-to-load giscus comment facade

## 1.15

### [1.15.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.15.0) – 2026-12-20

1.15.0 connects Static Agent Marketplace authoring directly to `modootoday-stubs --records` and guards generated marketplace artifacts in starter CI.

- **Added (2)**
  - Support agent_marketplace SSOT and list key
  - Check marketplace artifacts in CI and update 1.15 docs

## 1.14

### [1.14.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.14.0) – 2026-12-20

1.14.0 delivers the latest-standard SEO, AEO, GEO, search, and agent-discovery upgrades.

- **Added (6)**
  - Emit author ProfilePage mainEntity, data-nosnippet, and site robots image_preview
  - Add Search v2 language shards, heading anchors, and opt-in WebMCP
  - Add opt-in section shards and llms.txt v2 section links
  - Add opt-in layout: sitemap and translation-lag notice
  - Add AI usage preferences, NLWeb Schema Feeds, and Schema.org v30 checks
  - Implement Static Agent Marketplace 0.1.0-draft reference
- **Fixed (1)**
  - Resolve pre-1.14.0 security, WebMCP, checker, and CLI findings

## 1.13

### [1.13.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.13.0) – 2026-12-19

1.13.0 closes the post-1.12 design, surface, and search audit.

- **Added (25)**
  - New tokens `radius-pill` and `radius-mark`
  - New `layout: podcast-feed` writes a podcast RSS feed
  - JSON-LD states more of what pages say
  - `modootoday-check` reports a table left as a paragraph of pipes in the built HTML
  - `modootoday-check --rich-results` warns where JSON-LD misses what Google Search requires …
  - Front matter `robots:` sets the robots directives search engines document
  - A `robots` layout writes `robots.txt` from front matter with AI crawler presets
  - `modootoday-stubs --last-modified` writes `last_modified_at:` from git into pages, posts …
  - `llms.txt` and `llms-full.txt` list posts and the documents of collections with …
  - A detail cover whose image.width is below 1152 shows at its natural size instead of being …
  - The course layout links its first lesson
  - Record pages take a call to action
  - News front page sections leave out stories already shown above them, and a section with …
  - A post category shows its label in the page's language from `_data/categories.yml`
  - Front matter `translation_of: true` prints a translation note that links the page's …
  - Tab groups with the same group
  - Opt-in image zoom opens a photo alone in its paragraph or figure larger in a popover …
  - Opt-in reading progress bar
  - The search box and the search page form use the `<search>` element
  - Front matter `summary:` prints an answer-first summary under the title of docs and posts …
  - An `indexnow` layout writes the IndexNow key file from an empty `<key>.txt` stub …
  - An `accessibility` layout prints an accessibility statement
  - The header language button shows the current language code next to the globe, the header …
  - With `logo: brand` the header shows the plain brand hexagon below 48px, where the …
  - `modootoday-check` warns when a page body opens with the `#` title its layout already …
- **Changed (6)**
  - The RubyGems page links the documentation site
  - RULES.md renders its component tables and the checker list on the docs site, not as raw …
  - The gem description names the five presets and the thirteen starter sites with live demos
  - Opt-in content_visibility lets browsers skip drawing off-screen sections of long doc …
  - The install guide's minimal configuration now sets `sass: {style: compressed}`, which the …
  - Localized docs home pages, post translation notes, and re-audit documentation copy are …
- **Fixed (48)**
  - The twenty translated docs home pages show the current install pin
  - With a preset, every primary action follows it
  - Marketing page titles are sized and weighted like every other h1, so they follow the …
  - On `layout: wide` pages, paragraphs, quotes and plain lists stop at the reading measure
  - Pricing grids show one primary button, on the recommended plan, which also gets a 2px …
  - Every layout starts its column at the header logo
  - Download rows stack as cards on phones, brand swatches fill their box, the pricing note …
  - Related posts show one divider with aligned card titles, tables that do not scroll show …
  - Korean, Japanese and Chinese headings use Noto Sans CJK on Linux, so they render at the …
  - On wide pages a paragraph of links before the first section becomes an action row, and …
  - Studio and editorial text-link primary actions keep a 24px tap target
  - The home page prints the site title once in `<title>`, `og:title` and JSON-LD, and …
  - Translated posts link each other with `hreflang`
  - Events directory cards show the start and end times before the place, and the footer …
  - The offline page lists cached pages with each bullet next to its link
  - The page meta and feedback rows no longer leave a lone separator dot at the end of a …
  - The Roman Urdu catalog translates the note alert label
  - Chart captions sit directly under the chart instead of below the "Chart data" disclosure
  - The Japanese and Chinese "Was this page helpful?" label ends with a full-width question …
  - `modootoday-stubs --version` and `modootoday-check --version` print the gem version and …
  - Inline code in running text wraps as text instead of moving whole to its own line
  - Studio and editorial text-link primary actions sit on the same baseline as the bordered …
  - Post card titles in a grid row line up when one card's meta wraps, a trailing callout no …
  - Hero titles break long words with a hyphen in the page's language, and below 30rem each …
  - Below 30rem the previous and next links stack
  - A page with `lang: all` now prints the site language in `<html lang>`, `og:locale` …
  - Tag badges on posts and directory items escape the tag name, so a tag with `<` or `&` no …
  - A page with `lang: all` that shares `ref:` with other pages no longer prints hreflang …
  - `modootoday-check` no longer reports a site's own layouts as missing when `_config.yml` …
  - In a narrow hero with the studio or editorial preset, the text-link action takes the same …
  - A job's salary in the facts list groups its digits in threes from five digits up, both …
  - Below 40rem a body table of three or more columns always stacks into labelled blocks, the …
  - A job page's `employment:` prints as a label in the page's language
  - On right-to-left pages inline code, keys and tab labels such as `_config.yml` keep their …
  - Code blocks, figure scroll regions, the tab strip and the sticky table of contents shade …
  - A `c: split` section and a split hero go side by side once the section itself is 56rem …
  - Author pages show a breadcrumb and category and tag archives drop the doc sidebar, so …
  - Docs pages with the feedback row and split sections draw one rule instead of two, text …
  - The news front page gives large titles a proportional line height, fills its grids …
  - Loading skeletons are visible in both schemes, dark code blocks are one grey step lighter …
  - On docs pages the edit, feedback and pager rows follow the article directly instead of …
  - The / search shortcut no longer fires while typing in a field inside a web component's …
  - Below 40rem, table stacking counts spanned columns and judges a table in a closed …
  - A stacked table labels each cell with the header above its column when a header or a cell …
  - The Korean notice on a click-to-load embed uses the polite 해요체 of the rest of the …
  - `modootoday-stubs --check` no longer reports a stub or stamped page with non-ASCII text …
  - Resolve re-audit layout, RTL, badge, and translation-note defects across sheets …
  - `modootoday-check` warns on `noindex` pages listed in `sitemap.xml`, and …

## 1.12

### [1.12.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.12.0) – 2026-12-16

1.12.0 puts the five presets to work: eleven of the thirteen starters now set one, and the Customize guide opens with a Presets section that compares them and links the demos that use each.

- **Added (1)**
  - With modootoday.color.accent set, charts draw series 1 in the primary color and series 8 …
- **Changed (2)**
  - The Customize guide opens with a Presets section
  - The core sheet's gzip cap is measured again after 1.11.0
- **Fixed (1)**
  - The studio, editorial, product and stage presets now style the first action on home pages …

## 1.11

### [1.11.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.11.0) – 2026-12-16

1.11.0 adds five presets, studio, editorial, product, terminal and stage, each one extra stylesheet a site picks with `modootoday.preset`.

- **Added (8)**
  - A site sets its color with `modootoday.color`
  - The focus ring reads `--mt-focus-color`, `--mt-focus-width` and `--mt-focus-offset`, and widens …
  - Pages crossfade with a cross-document view transition, the header and the doc sidebar …
  - `c: details` and `c: faq` take `exclusive: true`, which keeps one item open without a …
  - `modootoday.embed_consent: true` shows each embed as a link naming the other site, and …
  - `modootoday.preset: studio` gives a site square corners, larger lighter headings, a …
  - `modootoday.preset` also takes editorial
  - `modootoday.preset: stage` starts the site dark

## 1.10

### [1.10.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.10.0) – 2026-12-15

1.10.0 publishes the last eight starters, portfolio, company, oss, course, newsroom, conference, podcast and marketplace, so all thirteen planned starters now run as their own template repositories with a live demo.

- **Added (4)**
  - Four more demos move into the new portfolio starter
  - Eight more demos move into the new company, oss, course and newsroom starters
  - The last three layout demos move into the new conference and podcast starters
  - The filter demo moves into the new marketplace starter
- **Changed (1)**
  - Code spans are found in one pass over a line's backtick runs
- **Fixed (2)**
  - The starter Theme update workflow no longer fails on a release, which changed the Pages …
  - An episode's kicker reads Season 1, not Season [n] 1

## 1.9

### [1.9.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.9.0) – 2026-12-11

1.9.0 publishes two more starters, saas and help-center, and moves 21 more demos from the docs site into the starter demos, where each one runs on a real site; their docs pages become reference pages that link the…

- **Added (1)**
  - Ten more demos move into the new saas and help-center starters
- **Changed (1)**
  - Eleven more demos move into the docs, blog and landing starters
- **Fixed (4)**
  - The Theme update workflow can push its commit
  - Theme update reads the latest release with the repository token
  - A table with screen-reader text in its cells no longer widens a narrow page
  - The copy button no longer covers a long reference signature

## 1.8

### [1.8.2](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.8.2) – 2026-12-10

1.8.2 repairs the published starters and their tooling; the theme's own output is unchanged.

- **Fixed (3)**
  - The Jekyll 4 Gemfile names bigdecimal, so sites on Ruby 3.4 load Liquid
  - The Theme update workflow starts again
  - Starter Gemfiles pin nokogiri 1.19.7

### [1.8.1](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.8.1) – 2026-11-30

1.8.1 fixes four UX defects discovered in production site audits: horizontal Chart.js figures with many rows now expand via CSP-strict `data-mt-size` classes (`24rem`/`34rem`/`44rem`) and disable Y-axis label…

- **Fixed (1)**
  - Scale dense horizontal charts, hydrate ?q= search, polish mobile

### [1.8.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.8.0) – 2026-11-30

1.8.0 hardens machine-readable agent outputs and adds three backward-compatible Liquid-only capabilities: `llms.txt` checks for an existing Markdown twin before linking (falling back to the canonical HTML URL) and…

- **Added (1)**
  - Guard llms.txt twin URLs against 404s
- **Fixed (1)**
  - Exclude utility layouts from /search.json, emit an H1 heading and Source delimiters in …

## 1.7

### [1.7.1](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.7.1) – 2026-11-16

1.7.1 makes the documentation read on GitHub as well as on the site: relative links name the Markdown file, Jekyll 4 sites turn them into page URLs with jekyll-relative-links, and the Markdown twins and llms-full.txt…

- **Added (3)**
  - modootoday-check warns when banner release
  - Markdown twins and llms-full.txt point links that name a source file
  - modootoday-check `--links` names the jekyll-relative-links plugin for a relative .md link …
- **Changed (3)**
  - List components A-Z by English title inside each purpose group, in every language
  - The docs say how to try the main branch, which keys 1.7 added, how hreflang needs url …
  - The Install guide's Jekyll 4 Gemfile adds jekyll-relative-links, so links that name a …
- **Fixed (8)**
  - modootoday-check `--links` fails with an error that says to add gem "nokogiri" when …
  - modootoday-check `--i18n-pages` no longer asks for source_rev on the offline pages that …
  - modootoday-check names github: {latest_release: {tag_name, html_url}} as the stand-in for …
  - The modootoday-check `--links` error without nokogiri says gem install nokogiri only for a …
  - modootoday-check no longer reads the SITE folder or other underscore folders such as …
  - The release banner drops a leading v of the tag, so v1.2.0 reads 1.2.0 is out
  - Footnote references carry role="doc-noteref" on their link instead of sup on GitHub …
  - The Korean release banner no longer shows the 이(가) particle placeholder

### [1.7.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.7.0) – 2026-11-13

1.7.0 makes a site installable and readable offline (`modootoday.pwa`), with an update notice, an offline notice and an Install section, and adds the ways readers follow a site: Atom feeds for blogs, authors,…

- **Added (23)**
  - Publish docs, blog and landing as gitlinks and move wave 1
  - List components in seven purpose groups, A-Z by id inside each
  - Group the figure recipes under recipes/figures and keep their old URLs
  - Published starters update themselves to each theme release
  - Event ticket prices: an event's `tickets:` also takes `{url, price, currency}`
  - Installable sites: `modootoday.pwa` links a web app manifest built from what the site …
  - Offline reading: with `modootoday.pwa.enabled: true` a service worker keeps the theme …
  - When a deploy changes the theme's files, an installable site shows a notice with Reload …
  - An installable site shows a short notice when the browser loses the network, saying the …
  - The On this page list marks the section you are reading
  - A `c: install` section shows an Install button when the browser offers to install the site
  - The web app manifest takes `modootoday.pwa.shortcuts`
  - Starter sites rebuild when a release is published, so release data from site.github is …
  - Heading anchor links: with `modootoday.heading_anchors: true` each `##` and `###` heading …
  - A `diagrams:` entry takes `min_width`
  - `modootoday-check --links` reports same-site links to missing pages and `#` links to …
  - Blog, author and archive pages link their Atom feed in the head and with a Subscribe link
  - `edit_url: auto` builds the Edit this page link from the repository GitHub Pages builds …
  - Page footers can link Report an issue, a two-link Was this page helpful?, and Discuss …
  - `layout: feed` with `feed_source:` publishes a changelog as Atom, one entry per release
  - `banner: {release: latest}` announces the repository's latest release, read when the site …
  - Open Graph adds the image's alt text and size, and falls back to the hero image or poster …
  - `modootoday.print: true` adds a print stylesheet
- **Changed (18)**
  - A public AGENTS.md for coding agents, imported by CLAUDE.md, with a drift test
  - Generate the Changelog page, rewrite the Roadmap and list every layout in the Public API
  - One page per topic, a Command line page and every config key registered
  - One canonical page for the token bridge, the loaders and the showcase, and an English …
  - Relative links, unique nav orders, explicit twins and current-behavior wording
  - Merge the six site-type recipes into one Site types recipe
  - One layout-doc pattern, keys in the group index and a demo per layout
  - List install, configuration and upgrade first, topic guides after
  - Publish RULES.md as the generated Markdown rules page
  - Add README.ja.md and cover it in the README checks
  - Callout rules, one glossary line per alert type and a lint
  - Rewrite 174 page descriptions to 70-160 characters in every language
  - Reorder front matter keys with script/docs-key-order and make R3 block
  - For contributors: the CHANGELOG is generated from commit messages by git-cliff
  - KaTeX 0.19.1 renders static math, and the loader recipe's CDN example names it
  - The documentation site can be installed and read offline
  - A recipe, Tell readers about updates, covers feeds, GitHub release notifications, an …
  - The Korean and Japanese Changelog pages of the docs link the English release list instead …
- **Fixed (7)**
  - Each demo states its own url and baseurl
  - The starter demo audit gives its page lists the shape the type budgets read
  - Print badge prefixes as names on the generated Command line and Changelog pages
  - Offline reading keeps the pages a reader visited across deploys that keep the theme files
  - The offline module loads only on the offline page, not on a page that names its attribute
  - The header is complete in the first frame when the theme's stylesheets are cached and the …
  - `modootoday-check` no longer warns that `modootoday.feed: true` needs jekyll-feed when a …

## 1.6

### [1.6.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.6.0) – 2026-11-09

- **Added (7)**
  - Static diagrams: front matter `diagrams: [{name, alt, caption, width, height}]` replaces …
  - Fresh diagrams: `modootoday-check` reports a diagram SVG whose `data-mt-src` no longer …
  - Static math: `modootoday.math.mode: static` replaces the n-th ```` ```math ```` fence or …
  - Charts from Markdown tables
  - Charts are drawn by the site's Chart.js
  - A `c: widget` section or a paragraph holding only `` `widget:<element>` ``
  - Starter demo showcase: `modootoday.showcase: {enabled, style, starter, docs_url, use_url}` …
- **Changed (3)**
  - Rendered starters also hold `_config.demo.yml`, the showcase settings of the starter's …
  - `modootoday-check` now checks typed objects nested in JSON-LD and reports problems as …
  - Docs after the 1.6.0 usability audit
- **Fixed (12)**
  - `modootoday-check` misreported a licence saved beside a vendored script as Markdown
  - `modootoday-check SRC` without SITE printed only the usage
  - A `chart:` line with an unknown type gave a source error and a second "unconverted chart" …
  - Scroll-region names read oddly in two cases
  - A diagram or SVG figure region was named by the full alt text, which the image inside it …
  - Every chart's disclosure was named "Chart data", so two charts on a page gave two …
  - The legend key of a dashed line series was a box outlined with the dash, which read as a …
  - A long page with charts blocked input while loading
  - Two or more code blocks that scrolled sideways on one page were all named "Code"
  - A `list` post list
  - The list form of a `c: timeline` section
  - A `c: widget` section whose body ends in a `[data-mt-result]` box, the hook a `c: cta` …

## 1.5

### [1.5.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.5.0) – 2026-11-04

- **Added (28)**
  - On screens narrower than 30rem a site with a `logo` shows only the logo in the header …
  - Site footer from data
  - Search highlights the matched words
  - A site as `jekyll new` writes it
  - The `home` layout lists the latest posts under the body when the page has no `hero:` and …
  - Header navigation without `_data/nav`
  - Authors in every shape
  - Collection self-detail: when `defaults` or front matter give a collection document a list …
  - `modootoday-check` reports, as an error, a layout that neither the site nor the theme …
  - Layouts in subfolders: `_layouts/<group>/<name>.html` is `layout: group/name` on Jekyll …
  - Layout hooks, read as `var(--mt-<name>, <default>)` and never set by the theme, so a …
  - Per-language font stacks: Korean, Japanese and Chinese
  - Two semantic tokens: `border-input`, the border of form fields
  - Translations beside their sources
  - Pages from data: `modootoday.records` declares record sets
  - `modootoday-stubs`, a second executable
  - JSON-LD from page content
  - Search options under `modootoday.search`. For the index
  - List and table filter
  - Module scripts for section visuals
  - `mt:themechange`: the theme toggle sends it on `document` after a click
  - Token bridge: a site sets `$mt-overrides-base`
  - New semantic tokens `font-heading` and `heading-weight`
  - `modootoday.site_css` links the site's own stylesheets after the theme sheets, with the …
  - `modootoday.code_theme: github` colours code blocks with GitHub's light and dark palettes
  - `modootoday.asset_version` sets the `?v=` query on the theme's CSS and JavaScript URLs …
  - A CSP audit opens sample pages, among them a new strict CSP demo page, with a strict …
  - Starter sites: `example/` holds three, `docs`, `blog` and `landing`, each a Jekyll site …
- **Changed (41)**
  - Layout widths: running text on the detail, directory, search, marketing and docs-extra …
  - Blog in the flat style
  - Heroes and pricing in the flat style
  - Buttons, badges, tabs and cards in the flat style
  - The upgrade guide explains how 1.5 pages load the theme
  - The header search loads on first use
  - Theme scripts are ES modules
  - The core sheet is capped at 4,608 bytes gzip
  - The rest of the components leave the core sheet
  - Code styles leave the core sheet for the component sheet `content/code.css`
  - The core sheet sheds the inline content components
  - The optional theme sheets move once to their final context paths …
  - Callouts, quotes and figures in the flat style
  - Every table in the page body is wrapped in `div.mt-table` when the page is rendered, and …
  - Opt-in table variants by kramdown attribute list
  - Docs QA budgets are per file
  - Code blocks are 14px on a 24px line with 1rem padding, and their corners follow the new …
  - Doc pages use wider columns
  - The header is one row of `header-height`
  - A role-based type scale on a 4px baseline
  - A flat, neutral default look
  - The example site is split by content into the three starters
  - The docs site keeps each translation beside its English page
  - `search.json` lists pages in URL order
  - `script/docs-index` writes the docs site's twin stubs through the same code as …
  - `search.js` is rewritten one statement per line and compares the query and the text in …
  - `modootoday.components` gains `filter`, always included like `visual`
  - `theme-toggle.js` is rewritten one statement per line
  - `modootoday.components` gains `visual`, always included like `lists`, `bleed` and …
  - The core sheet adds the four new tokens to `:root`
  - The Customize guide recommends the token bridge and `site_css` instead of shadowing …
  - The core sheet adds the ten code tokens to `:root` and the dark-scheme rules, and `pre` …
  - Theme stylesheet and script URLs now end in `?v=<theme version>` by default
  - `code-copy.js` loads only on pages with a code block
  - The docs site sets `modootoday.csp: strict`, so its pre-paint theme script comes from …
  - Ruby 3.3 is now the oldest supported Ruby
  - Faster builds on large sites
  - Pushes to `main` run only the fast jobs
  - The optional stylesheets and theme scripts now come from one table …
  - `modootoday-check` source is grouped by context under `lib/modootoday/check/`
  - The system audits moved from `qa/` to `test/system/`
- **Deprecated (1)**
  - `--mt-p-space-3`: the theme no longer uses it
- **Fixed (44)**
  - `modootoday-check --twins` asked a 404 page made as Layouts > Page shells shows it for a …
  - Migrate and upgrade and the README said a `jekyll new` site needs only its theme line …
  - "Skip to content" landed on `main`, so on a doc page the next Tab stops were the …
  - The Korean, Japanese and Chinese search hints said two characters were needed, though one …
  - A search snippet cut by its ellipsis through a match left a small tint chip past the …
  - A doc page's flat `c: cta` section was left out of the section rule, so it sat about …
  - Below 64rem the Guides and On this page disclosures kept the native triangle while the …
  - A `reveal: true` section stayed invisible until it scrolled into view, so a page that is …
  - `modootoday-check` printed "OK (0 pages)" on a `jekyll new` site, whose pages are …
  - The error page's home button, and the buttons of the minimal and home shells and the …
  - The stacked-table classes no longer contradict the rules
  - `modootoday-check --twins` names what to add
  - A short code span in running text no longer splits at a hyphen at the end of a line
  - A scrolling table showed almost no hint at its edge when code chips or the sticky first …
  - A doc page with a sidebar and `toc: false`, such as the docs home, kept the 45rem text …
  - A `jekyll new` site switched to the theme lost its page headings
  - Search results: the `mark` around each matched word was the accent fill, about 1.1:1 on …
  - The header name no longer hides a dotted brand at 360px
  - At desktop widths about 260px of blank space sat between the link columns and the …
  - A `c: cta` section was the last tinted surface in the flat docs
  - `cols: 3` and `cols: 4` card grids showed two columns in a doc page's 45rem text column …
  - A status badge showed two symbols before its label, the CSS dot and the old text glyph
  - Doc sidebar group titles
  - In a table of two or three columns, a short code span such as `header` no longer breaks …
  - A table of four or more columns whose later cells hold long code no longer scrolls inside …
  - The docs starter, which ships English, Korean and Japanese pages, sets …
  - The error layout ran a body paragraph of links
  - `url: ""` counts as no `url`
  - A long site name no longer ends in a cut letter in the header
  - Below 40rem a body table that does not fit now stacks into labelled blocks, as …
  - An empty `.mt-illustration-tag` no longer draws an empty pill above the art
  - On touch screens, an accordion trigger now gets the 44px minimum height with …
  - Diff blocks showed each added line beside the removed one, off screen, because the line …
  - With a doc sidebar, "Edit this page" and its rule sat 8px off the text column
  - Below 64rem the header showed only the first group's links and grew to two or three rows
  - Inline code in table cells no longer breaks letter by letter
  - Korean table columns no longer shrink to one syllable at narrow widths
  - The Japanese showcase hero no longer cuts off its heading at narrow widths
  - `llms.txt` names each translation with the theme's language name
  - `modootoday-check` no longer reads a Markdown file that `exclude:` names, such as a …
  - The `resume` heading and the Person or Organization `name` in the JSON-LD of `resume` and …
  - The Customize guide no longer says any theme `_sass/` file can be replaced by a site file …
  - `modootoday-check` accepts `figure-svg` in `modootoday.components`. The theme already …
  - The feature request form and a JSON-LD test fixture quote flow-mapping values that hold …

## 1.4

### [1.4.1](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.4.1) – 2026-10-31

- **Fixed (1)**
  - Markdown twins and `llms-full.txt` now include a `reference` page's `packages:` table as …

### [1.4.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.4.0) – 2026-10-31

- **Added (1)**
  - `reference` layout: `packages_compact: true` leaves out the `text` under each package …
- **Fixed (3)**
  - `reference` layout: GitHub alerts
  - Package table: the caption now sits inside the table border on wide screens
  - The package table include is for your own layouts and HTML pages

## 1.3

### [1.3.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.3.0) – 2026-10-31

- **Added (4)**
  - `reference` layout, opt-in API sidebar
  - `reference` layout, opt-in package table
  - `modootoday-check` reports a `sidebar:` that is not true or false, a package with no …
  - API reference demo and docs for both parts

## 1.2

### [1.2.3](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.2.3) – 2026-10-31

- **Changed (1)**
  - In a `c: features` card, the separator after a bold title written as `Title: text` or …
- **Fixed (3)**
  - The `redirect` layout reads the target from `page.redirect.to`, where …
  - On a site without search the header's language menu and theme toggle sit at the inline …
  - `modootoday-check` accepts a link whose text is a code span, such as `file.tsx`
- **Documentation (3)**
  - The page layout families, section options
  - Migrate and upgrade: a 1.0/1.1 → 1.2 row
  - Running the checker on a `remote_theme` site, where `bundle exec modootoday-check` is not …

### [1.2.2](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.2.2) – 2026-10-31

- **Fixed (1)**
  - Long inline code wraps inside the column with `overflow-wrap: anywhere` in paragraphs …

### [1.2.1](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.2.1) – 2026-10-31

- **Fixed (2)**
  - `hero.c` with a site's own component name
  - With a `modootoday.components` list, the `lists`, `bleed` and `terminal` sheets were …

### [1.2.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.2.0) – 2026-10-31

- **Added (3)**
  - `bleed: true` / `bleed: wide` on `hero:` or a section item
  - `hero: {c: split, visual: <name>, side: start|end, ratio: "1:1"|"5:7"}`: the hero in the …
  - `visual: code` on a `c: split` section or a split hero

## 1.1

### [1.1.1](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.1.1) – 2026-10-31

- **Added (12)**
  - Release workflow: after the gem is pushed to RubyGems, a GitHub Release is created for …
  - `mt-flat-list`: put it on an ancestor of an unclassed Markdown list that a layout makes a …
  - `badge: bottom` on a `c: features` section
  - `reveal: true` on `hero:` or a section item
  - Optional list styles: `modootoday.lists: {link_chips: true, titled_items: true}` turns …
  - `decor: <include>` on `hero:` or a section item
  - `.mt-illustration` convention: `figure[role=img]` with a non-empty `aria-label` and an …
  - `ref:` in front matter links translations that live under different paths
  - `modootoday.full_languages` and `modootoday-check --i18n-pages`: warnings for …
  - `c: split` section: text and its `visual:` include side by side from 48rem, stacked below
  - `visual:` include: any other key on the section item reaches the include as …
  - Moving from `jekyll-seo-tag` to the kit's SEO tags
- **Changed (2)**
  - The visible site name is now modoo.today theme
  - Size budgets have a little more headroom
- **Fixed (2)**
  - Specfold value markers with arguments after the name
  - JSON-LD between the `jekyll-seo-tag` comments

### [1.1.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.1.0) – 2026-10-31

- **Added (7)**
  - one-line specfold value markers `<!-- spec:name -->` and `<!-- /spec:name -->` are …
  - `cols: 4` for `c: features` sections
  - `modootoday.mermaid` renders ```` ```mermaid ```` fences on the pages that have one, from …
  - `modootoday.math` renders ```` ```math ```` fences and `$$` blocks with KaTeX
  - Validates `modootoday.mermaid` and `modootoday.math`
  - An `.svg` figure reads in dark mode from one file
  - Each `assets/js/modootoday-<name>.js` bundle has its own 2 KB budget and does not count …
- **Documentation (4)**
  - Math and diagrams: the built-in loaders, math notation, and their CSP and privacy impact
  - Install guide: running `modootoday-check` on a `remote_theme` site
  - Page shells: `home` renders the body as written and does not read `sections:`
  - `twin_of` examples, relative to the stub

## 1.0

### [1.0.0](https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.0.0) – 2026-10-30

First public release, published on RubyGems on 2026-10-30.

- **Added (40)**
  - Links that open a new window
  - Blog and news demos
  - Screen readers: search results are announced
  - Safe areas on notched phones
  - Docs site structure: pages are grouped by context into Guides, Components, Layouts …
  - Structured data: every page gets one schema.org JSON-LD `@graph`
  - Per-component stylesheets: the CSS is split into a core sheet
  - Content components: file tree, details, FAQ
  - Loading and skeleton UI
  - Tabs and accordion scripts load only on pages that use them
  - Page shells: layouts `minimal`, `wide`, `home`, `error`
  - Detail layouts: `project`, `case-study`, `job`, `event` and `episode` on one `detail` …
  - Marketing layouts: `feature`, `pricing`, `download`, `brand`, `links` and `contact` with …
  - Docs extras: `reference`, `changelog`
  - `legal` and `resume`. Both hide the site chrome when printed
  - Recipes by site type
  - Directory layouts: `directory` with presets `portfolio`, `team`, `jobs`, `events` …
  - Doc sidebar: `doc` pages get a sidebar built from the nav groups
  - Page actions: on pages with a Markdown twin, a menu offers View as Markdown, Copy page …
  - `color_scheme: auto-dark` and `auto-light` start in that scheme and keep the toggle
  - Blog and news layouts
  - Result container for CTA sections
  - `visual: <name>` on a `sections:` item and `hero: {visual: <name>}` render a …
  - `full_width: true` front matter removes the reading-column width of `main`
  - The home crumb uses the home page `short_title:` when set
  - `modootoday-check` accepts tool region markers alone on a line
  - `modootoday.hreflang` keeps `hreflang` alternates when `seo: false`
  - `modootoday/brand/icon.html` renders inline SVG icons
  - Logo and favicon: `modootoday.logo: brand | <path>` shows the modootoday mark
  - Built-in translations: set `lang:` and the theme's labels
  - Language switcher: `modootoday.language_switcher: header | footer` renders a theme-level …
  - `menu.js`: Esc closes a `<details class="mt-menu">` and returns focus, arrow keys move …
  - On screens under 30rem, search takes its own row under the site title
  - Tag and category archives
  - Slot contract: `slots:` in `_data/components.yml` declares the named parts of a section
  - Slot contract: `slots:` can be a list of alternative forms
  - `dir="rtl"` from `lang` for RTL languages, `direction:` front matter override, logical …
  - Math and diagrams guide
  - Japanese documentation on the docs site
  - Guide pages in Korean and Japanese on the example site, with twins and `llms.txt` entries
- **Fixed (5)**
  - Pages no longer flash on load
  - The tab list no longer shows a vertical scrollbar
  - Search on a page whose language has no other pages
  - The table of contents sits a fixed gap after the text at wide widths instead of being …
  - The header site title links to the current language's home
- **Changed (16)**
  - Previous/next follows the nav
  - Doc-only includes live under `_includes/modootoday/doc/`
  - One prefix, no aliases
  - Theme includes and scripts live under `modootoday/`
  - since version badges are not part of 1.0
  - The docs site and the README quick start build CSS with `sass: {style: compressed}`
  - Header, navigation, search, theme toggle and code copy use logical properties, so they …
  - `modootoday-check` validates `_data/components.yml` itself
  - `modootoday-check` also looks up each `parts:` selector in the built HTML of the pages …
  - The `caution` token is now rose
  - Search results show the current language first, title matches before body matches, and a …
  - Footnotes are rendered after the last section instead of inside it
  - On screens under 48rem, code blocks with a Copy button start below the button so it never …
  - The rules are final
  - The public API is documented on the docs site
  - `modootoday-check` also warns on `md-*` classes and `var(--md-*)` in the site's own …
- **Pre-release history (52)**
  - header, content and footer share one alignment line
  - Brand colour: `primary` and `ring` use the 모두의오늘 brand red
  - Head metadata on by default
  - `modootoday.csp: strict` loads the pre-paint script from …
  - Optional "Last updated" and edit link
  - Checker validates `seo`, `feed`, `csp`, `languages` and `edit_url`, and warns on `md-*` …
  - Public API, migrate/upgrade guide, CSP guide, roadmap with non-goals
  - SECURITY.md, CODE_OF_CONDUCT.md, issue and pull request templates, Dependabot for …
  - CI job for the Jekyll 3.9 floor
  - Front-matter-less twin mode: on classic GitHub Pages, `jekyll-optional-front-matter` …
  - `modootoday.twins` value check
  - Visual refresh: wide container
  - `line-height`, `container`, `header-height`, `space-section`, `radius-lg`, `shadow-sm` …
  - An alert inside a hero no longer turns into a CTA row with its text hidden
  - Feature cards no longer show a stray "—" before the description
  - Header nav no longer wraps into several lines on narrow screens
  - QA CSS budget raised from 20 KB to 32 KB
  - P2 components: timeline, keyboard keys
  - Read-only DTCG `tokens.json` generated in CI from the Sass maps
  - Kbd value format
  - Example site: i18n keys `theme.toggle`, `breadcrumb.label`, `toc.label`, `search.label` …
  - `_data/components.yml` slot contract
  - P1 components: theme toggle
  - Tag value format, images without alt text
  - Status/tag badges are also turned off when `badge` is not in `modootoday.components`
  - Three-layer design tokens: primitives `--mt-p-*`, shadcn-style semantic tokens
  - Sass split into `_sass/modootoday/{_settings,_core}.scss`, `tools/`, `tokens/` …
  - `modootoday:` config: `color_scheme`, `css_layers`
  - Navigation, prev/next pagination, code-copy button
  - `_includes/footer-custom.html` hook
  - Rejects `@use`/`@forward`/`@supports selector()` in Sass and built CSS, `--x: $var` …
  - Theme CSS built with all/minimal/layers configs on both engines
  - github-pages job on Ruby 3.3.4 with the production gem set
  - `required_ruby_version` is now `>= 3.2`
  - `badges: false` in `modootoday:` is honoured
  - `_sass/modootoday/{_tokens,_base,_components}.scss`
  - Gem-based Jekyll theme layout
  - Default stylesheet with CSS custom-property design tokens, light and dark
  - `assets/js/md-tabs.js`: Home/End keys, focusable panels
  - `modootoday-check` executable: missing-front-matter error, unregistered alert type error …
  - Neutral example site with agent-readable Markdown twins
  - Ruby tests, jsdom tests
  - md-components v1 amendments from the standards audit
  - Automatic twins and llms files
  - Checker `--twins`: stubs no longer required when the twin exists
  - `test/consumer_test.rb`: builds real consumer sites
  - Sections split only on top-level `<h2>`
  - Alerts are a GitHub extension outside the GFM spec
  - Checker messages for `##` and alerts nested in quotes/lists explain why and what to use …
  - `required_ruby_version` raised to 3.0
  - `sass.silence_deprecations: [import]` for Dart Sass
  - Raw `<name>.md` copies in `_site` on GitHub Pages
<!-- spec:docs-index:end -->
