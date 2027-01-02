# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses [Semantic Versioning](https://semver.org/).
The content rules have their own version header (`md-components v1`) in [RULES.md](RULES.md).

## [Unreleased]

## [2.25.0] - 2027-01-02

Visual: install pins update to `2.25.0` across docs home and install guides; docs pages for compression/IDE schemas, upgrade, and roadmap reflect Rust starter layout parity and `serve --studio`.

2.25.0 brings full starter layout parity to the native Rust `--theme-shell` pipeline and adds opt-in loopback-only live diagnostics while staying wire-compatible on `ABI_VERSION = 1` with zero new Cargo dependencies. It extends native rendering to all 6 marketing layouts (`brand`, `contact`, `download`, `feature`, `links`, `pricing`), base `detail` plus 5 detail kinds (`project`, `case-study`, `job`, `event`, `episode`), 6 directory aliases (`events`, `integrations`, `jobs`, `portfolio`, `sponsors`, `team`), and global `hero:` front matter (with `hero.image`, sanitized `srcset`, YAML flow-mapping checks, and rendering across non-`home` parity layouts). It also adds `jekyll-modootoday serve --studio`, exposing strict-CSP `/__mt_studio/*` dashboard, JSON, SARIF 2.1.0, and SSE endpoints bound strictly to loopback with separate Studio generation tracking, duplicate `Host`/`Origin` rejection, and deterministic `md-components v1` source lints.

### Added

- Added additive `ABI_VERSION = 1` layout extension types (`layout_ext.rs`), full Rust `--theme-shell` parity for marketing 6, detail 6, directory aliases 6, and global `hero:` (with `hero.image`), and opt-in loopback-only `serve --studio` live JSON/SARIF/SSE diagnostics.

### Changed

- Updated EN/KO/JA docs (`upgrade`, `compression-dictionaries-and-ide`, `roadmap`), refreshed stamps and `source_revs.yml`, and registered `--studio` in `DriftHelpers::NATIVE_CLI_FLAGS`.

## [2.24.0] - 2027-01-02

Visual: install pins update to `2.24.0` across docs home and install guides; docs pages for API specs, academic publishing, CLI, upgrade, and roadmap reflect the new OpenAPI and JSONResume options.

2.24.0 expands the zero-plugin API portal and CV tooling while staying non-breaking on `md-components v1`. It upgrades multi-language OpenAPI SDK snippets with auth and header placeholders, valid Python literals (including `NaN` and `Inf`), `QUERY` support across Python and Ruby, and JSON `false` request bodies, and extracts `openapi-controls.js` to keep `openapi-try.js` well under its gzip budget while adding memory-only `apikey-query` auth, editable write bodies, response copy, and redacted cURL previews. It also brings full OpenAPI 3.1/3.2 `webhooks:` rendering (including webhooks-only specs and Kramdown heading anchors), adds the deterministic `--openapi-diff=OLD:NEW` breaking-change CLI with contravariant request, covariant response, and webhook-as-response checks, and ships the stdlib-only `--resume=FILE` JSONResume v1.0.0 converter for `layout: resume`.

### Added

- Added multi-language OpenAPI SDK snippets with auth/header placeholders, Python literals, and Ruby QUERY; extracted openapi-controls.js (memory-only apikey-query auth, editable write bodies, copy response, redacted cURL); upgraded OpenAPI 3.1/3.2 webhooks rendering; added --openapi-diff=OLD:NEW breaking-change CLI; added stdlib --resume=FILE JSONResume v1.0.0 converter.

## [2.23.1] - 2027-01-01

Visual: install pins update to `2.23.1` across docs home and install guides; no layout or stylesheet changes.

2.23.1 replaces the hand-maintained pipe-delimited asset registry table with declarative YAML sources under `src/assets/` (`sheets.yml`, `sections.yml`, `scripts.yml`, `fixed.yml`) and a stdlib-only projector (`script/assets/registry-build`) that emits domain-split Liquid includes under `_includes/modootoday/assets/registry/`. It pre-computes `mt_context_sheets` and `mt_section_sheets` at build time, isolates `registry/scripts.html` to script rendering so CSS builds never parse JS rows, extracts static ESM imports linearly (eliminating O(n^2) ReDoS), and enforces strict injection, duplication, and symlink checks.

### Changed

- Generate domain-split asset registry from src/assets/*.yml

## [2.23.0] - 2027-01-01

Visual: install pins update to `2.23.0` across docs home and install guides; configuration and upgrade tables add `search.zero_endpoint` and `llms.budget` entries.

2.23.0 focuses on root-cause structural hygiene, cleaner diagnostics, GitHub Actions parity, and an opt-in cookieless zero-result search bridge while staying non-breaking on `md-components v1`. It extracts unused `_mta_fixed` rows into `_includes/modootoday/assets/registry/fixed.html` (shrinking `registry.html` from 145L to 93L), de-saturates four `12/12` code directories (`stubs/core/`, `check/build/output/`, `check/layouts/pages/`, and `crates/jekyll-modootoday-render/tests/parity/`), and aligns GitHub Actions (`cache@v6`, `upload-artifact@v7`, `download-artifact@v8`) across workflows and starter templates (resolving Dependabot `#192`). It also fixes `--doc-drift` and `--freshness` root detection, trailing directory checks, CSS custom-property filtering, and multi-CLI flag aggregation, introduces declarative `modootoday.llms.budget`, and adds `modootoday.search.zero_endpoint` via lazy `chrome/search/zero.js` covering header search, search pages, and the command palette.

### Added

- Split registry fixed rows, de-saturate dirs, fix drift/actions, add search zero_endpoint

## [2.22.0] - 2027-01-01

Visual: install pins update to `2.22.0` across docs home and install guides; new docs tools pages add `<section-builder>` and `<edge-analytics-report>` widgets under strict CSP; `openapi-try` renders optional server dropdown, path/query parameter inputs, and response Body/Headers tabs.

2.22.0 consolidates shared Ask-AI and migrator infrastructure, ships Option B analytics, authoring, and migration tools, hardens security, and expands native Rust standalone parity while staying non-breaking on `md-components v1`. It unifies Ask-AI into pure `ai/client.js` with lazy palette RAG (`search-chunks.json`), expands `openapi-try` with `servers[]`, encoded path/query parameters (`%2E` segment hardening), `headersMap`, Body/Headers tabs, and chained abort/timeout handling, and extracts shared `Migrate::Walker` (`--check`, `--copy-assets`) with new Hugo, Astro Starlight, and Obsidian adapters alongside `init/profiles.rb`. It also adds cookieless edge AI/MCP/search-zero analytics (`analytics.mjs`, `worker-analytics.mjs`, and `<edge-analytics-report>`), the static strict-CSP `<section-builder>`, native Rust `--theme-shell` parity for `directory`, `archive`, `changelog`, and `roadmap` with post-metadata `nav_digest` invalidation and typed SSE CSS HMR, and closes CodeQL `#50` plus all PR security and ReDoS audit findings.

### Added

- Unify Ask-AI client, add palette RAG, and expand openapi-try contract
- Add directory, archive, changelog, and roadmap parity and CSS HMR SSE
- Add cookieless AI/MCP/search-zero analytics worker and report viewer
- Add static strict-CSP Section Builder for md-components v1
- Add Hugo, Astro Starlight, and Obsidian adapters

### Changed

- Shared Migrate::Walker (--check, --copy-assets), init profiles, CodeQL #50 fix, and pinned doc-drift workflow.
- Register v2.22.0 tools, upgrade notes, and CLI docs

### Fixed

- Use hyphenated script keys and keep registry within 145L

### Security

- Resolve v2.22.0 audit findings
- Harden edge markdown escaping and migrate linear parsers

## [2.21.0] - 2026-12-31

Visual: install pins update to `2.21.0` across docs home and install guides; Theme Customizer page adds header/search preview strip, WCAG 2.2 contrast badge, DTCG `2025.10` export, and `#hash` share controls; command palette renders an opt-in Ask AI tab when `ai_search.palette: true`.

2.21.0 expands interactive authoring, AI discovery, CI automation, native rendering parity, and onboarding while staying non-breaking on `md-components v1`. It upgrades the browser Theme Customizer with DTCG `2025.10` JSON export, allowlisted `#hash` share URLs, and WCAG 2.2 contrast grading, refactors `openapi-try` onto shared `api/` modules with memory-only auth, case-insensitive cURL redaction, JSON tree rendering, and pure-Markdown schema trees, and adds opt-in Ask-AI streaming in the `Cmd/Ctrl+K` command palette (`ai_search.palette`, `stream`, `allow_origins`). It also ships a reusable PR doc-drift workflow and checklist formatter, adds native Rust `--theme-shell` parity for `home`, `hub`, `blog`, and `news` with warm-cache post persistence, introduces a multi-platform `--import=` migrator (`mkdocs`, `jtd`, `chirpy`, `docusaurus`), and adds the offline `modootoday-init` CLI covering all 14 starters.

### Added

- Add Theme Customizer v2 with DTCG `2025.10` JSON export, allowlisted `#hash` share URLs, WCAG 2.2 contrast badge, and header/search preview strip
- Add opt-in search palette Ask AI streaming (`ai/stream.js`, lazy `chrome/palette-ask.js`, `ai_search.palette`, `ai_search.stream`, `ai_search.allow_origins`)
- Add reusable PR doc-drift workflow (`.github/workflows/doc-drift-reusable.yml`), starter template (`doc-drift.yml.erb`), and zero-dependency `script/ci/doc-drift-comment.mjs`
- Add native Rust `--theme-shell` layout parity for `home`, `hub`, `blog`, and `news` with `CachedPageMeta.post` persistence and Ruby/Rust parity tests
- Add multi-platform `--import=` migrator (`mkdocs`, `jtd`, `chirpy`, `docusaurus`) in `lib/modootoday/stubs/migrate/` and offline `modootoday-init` CLI for all 14 starters

### Changed

- Refactor `openapi-try` v2 to reuse `api/{http-client,json-tree,session-auth}.js` with memory-only auth, case-insensitive cURL redaction, metrics, and raw-HTML-free `SchemaTree` Markdown output with cycle/depth guards
- Update EN/KO/JA `upgrade`, `roadmap`, `cli`, `theme-customizer`, and `configuration` documentation and `README` command summaries

## [2.20.0] - 2026-12-31

Visual: install pins update to `2.20.0` across docs home and install guides; non-demo sites omit `showcase` CSS from `modootoday-components.css` (demo sites load `modootoday/chrome/showcase.css` conditionally with identical rendering).

2.20.0 reclaims `702 B` gzip (`-12.0%`) in `modootoday-components.css` (`5,866 -> 5,164 B` / `5,888 B` cap) by moving demo-only `showcase` styles to conditional loading, and ships zero-dependency deterministic post-build minification (`script/assets/minify-site.mjs`) and Brotli q11 / Gzip L9 sidecar generation (`script/assets/precompress.mjs`), reducing a `docs/_site` scratch copy from `29.79 MB` raw / `5.95 MB` gz to `4.72 MB` br (`-84.1%` vs raw, `-20.6%` vs gz). The optional native CLI adds `build --minify-html` (UTF-8-safe byte-slice parsing, 16 MiB cap, verbatim HTML/SVG elements) and loopback `serve` `.br`/`.gz` negotiation honoring RFC 9110 `Accept-Encoding` q-values with `Vary: Accept-Encoding` and symlink rejection. It also replaces Jekyll's `| pop` filter in `image-dims.html` with pure Liquid 4.0.4 slicing and hardens CI Playwright installs with `actions/cache@v5`, prefix `restore-keys`, `timeout -k 10`, and `DPkg::Lock::Timeout=180` lock waiting.

### Added

- Add zero-dependency `script/assets/minify-site.mjs` (HTML/SVG/JS minifier preserving verbatim elements and inline spacing) and `script/assets/precompress.mjs` (deterministic Brotli q11 and Gzip L9 sidecars)
- Add opt-in native `jekyll-modootoday build --minify-html` and loopback `serve` `.br`/`.gz` negotiation (`Vary: Accept-Encoding`, RFC 9110 q-values, symlink rejection)
- Add `actions/cache@v5` with prefix `restore-keys` for Playwright browsers across CI, visual, starters, and figures workflows

### Changed

- Move `showcase` stylesheet from `modootoday-components.css` to conditional `css` loading (`5,164 / 5,888 B` gzip, `724 B` headroom)
- Replace `| pop` in `image-dims.html` with pure Liquid 4.0.4 array slicing for standalone Liquid compatibility
- Harden `test/system/site/install-browser.sh` with cache-hit `install-deps` fast path, `timeout -k 10`, `DPkg::Lock::Timeout=180`, and 3-attempt retries
- Update EN/KO/JA `roadmap`, `upgrade`, `cli`, and `compression-dictionaries-and-ide` documentation

## [2.19.1] - 2026-12-31

Visual: install pins update to `2.19.1` across docs home and install guides; pages using `blog`, `hub`, `news`, and other `_layouts/default.html` layouts gain build-time image dimensions when `_data/image_dims.yml` is present.

2.19.1 wires `_includes/modootoday/markdown/figures/image-dims.html` into `_includes/modootoday/links/content.html` (guarded by `site.data.image_dims.size > 0 and _h contains "<img "`) so every layout extending `_layouts/default.html` automatically receives explicit `width`, `height`, and `decoding="async"` attributes matching `doc`, `reference`, and the Rust renderer. It also normalizes newlines, tabs, and CRLF whitespace in `image-dims.html` before attribute checks using pure Liquid 4.0.4 filters to prevent duplicate `width`/`height`/`decoding` attributes on multi-line `<img>` tags.

### Fixed

- Inject `image_dims` attributes via `links/content.html` across all layouts extending `_layouts/default.html`
- Normalize whitespace in `image-dims.html` before checking existing `width`, `height`, and `decoding` attributes

## [2.19.0] - 2026-12-31

Visual: top-nav entries with `url:` and `items:` render as direct 1-click links without dropdown chevrons (docs site and `course` starter); docs home, install, and customize pages display three new static SVG diagrams; docs `configuration` (-34.5% desktop height, -30.5% mobile height), `upgrade`, and `roadmap` are restructured and trimmed; install pins update to `2.19.0` across docs home and install guides.

2.19.0 eliminates extra clicks in top navigation by rendering items that carry both `url:` and `items:` as direct 1-click links in the desktop header row and clickable section links in the mobile menu sheet (with `aria-current="true"` on descendant and non-prefix child URLs and external link icons on `://` URLs), while keeping dropdown menus for URL-less and `url: false` groups. It overhauls the public documentation and README surface by generating concise 8-row CLI summary tables for `README.md`, `README.ko.md`, and `README.ja.md` (cutting `README.md` by 59%), restructuring `configuration`, `upgrade` (newest-first chronology using `c: details`), `roadmap`, `cli`, `api`, `agents`, `print-academic-and-scale`, and `RULES.md` across EN/KO/JA with zero internal ADR references, adding three strict-CSP light/dark-safe static SVG diagrams (`one-source-pipeline.svg`, `presets-and-tokens.svg`, `install-tracks.svg`), and tightening CLI `--help` descriptions. An automated docs bloat lint (`test/system/docs/bloat.rb`) now guards against future regressions in ADR leaks, table cell sizes, prose line lengths, and README size.

### Added

- Render top-nav items with `url:` and `items:` as direct 1-click links and clickable mobile sheet headings
- Generate concise 8-row CLI summary tables in READMEs while keeping full tables in `reference/cli`
- Add three strict-CSP static SVG diagrams (`one-source-pipeline`, `presets-and-tokens`, `install-tracks`)
- Add automated docs bloat lint covering ADR leaks, table cells, prose lines, and README size

### Changed

- Restructure and trim `configuration`, `upgrade` (newest-first with `c: details`), `roadmap`, `cli`, `api`, `agents`, `print-academic-and-scale`, and `RULES.md` across EN/KO/JA
- Tighten CLI `--help` descriptions and remove internal ADR references from public guides and recipes

### Fixed

- Align `nav.html` and `nav-sheet.html` handling of `url: false` groups and external direct-link icons
- Fix EN/KO/JA glossary terms across `README.ko.md` and `docs/index.{ko,ja}.md`

## [2.18.0] - 2026-12-30

Visual: install pins update to `2.18.0` across docs home and install guides; docs `reference/changelog` gains the 2.18.0 entry; docs `configuration` gains the 2.18 option notes (`[!code collapse]`, `fast-gate`, MCP caching, Rust `--theme-shell` parity); no unintended visual changes to existing starter demos.

2.18.0 strengthens repository hygiene and contributor feedback loops by synchronizing package metadata, adding `bundle exec rake fix` (running all deterministic generators including doc timestamps and source revisions), adding `script/ci/fast-gate` (mirrored in `script/hooks/pre-push`), and introducing the stdlib-only HTML5 duplicate-attribute checker `lib/modootoday/check/page/a11y/dup_attrs.rb`. It fixes duplicate `rel="noopener noreferrer"` attribute emission in `_includes/modootoday/links/content.html` using standard Liquid 4.x strict-mode compatible attribute merging (without parenthesized filter arguments), moves robots meta checks under `lib/modootoday/check/page/robots/meta.rb`, and updates `PillarUx::FEATURE_KEYS` with `code_annotations`, `code_line_numbers`, and `doc_feedback`. For authoring DX and platform parity, it adds zero-JS strict-CSP `[!code collapse]` / `[!code collapse:<label>]` / `[!code collapse:end]` blocks across Liquid, Rust, and CSS with clean diff/collapse copy in `code-copy.js` (`extractCodeText(pre)`) backed by a shared 18-case golden parity corpus run by both Ruby and Rust; adds runtime-agnostic MCP `2026-07-28` cache hints (`ttlMs`, `cacheScope: "public"`) and weak `ETag` / `304` handling in `script/mcp/lib/cache.mjs` plus progressive CSS `reading-flow: grid-rows` and `::target-text` / `forced-colors` styling; and decomposes Rust `cli/src/{http/,config_read/}` and `render/src/theme/` while bringing `webmcp`, `doc_feedback`, and `page_actions.open_in` parity to standalone `--theme-shell`.

### Added

- Add zero-JS code collapse, clean diff copy, and shared Ruby/Rust parity corpus
- Add MCP 2026-07-28 cache hints, weak ETag/304 handling, and progressive CSS reading-flow and target-text
- Add rake fix, fast-gate, HTML5 duplicate-attribute checker, and Rust theme-shell parity
- Document 2.18 features across EN/KO/JA guides and references

### Fixed

- Merge external-link rel attributes without duplicates using strict Liquid 4.x syntax
- Sync package metadata and restore CLI reference table formatting
- Decompose Rust cli/render modules and refresh PillarUx feature key tracking

## [2.17.0] - 2026-12-29

Visual: install pins update to `2.17.0` across docs home and install guides; docs `reference/changelog` gains the 2.17.0 entry; docs `configuration` gains the 2.17 option rows (`[!code start:N]`, `open_in` `gemini`/`grok`, `doc_feedback`); no unintended visual changes to existing starter demos.

2.17.0 improves code authoring by making `tabs.js` compatible with `.mt-code-title` blocks via DOM-only wrapping, adding zero-JS strict-CSP `[!code start:N]` (`1..999999`, `data-mt-ln` + CSS `attr(data-mt-ln)`) across Liquid and the Rust transform crate, and compacting `_includes/modootoday/assets/registry.html` to 143 lines. It expands `page_actions.open_in` with `gemini` and `grok`, introduces an opt-in zero-JS and zero-tracking `modootoday.doc_feedback` bar (default `false`, `{repo, labels, url}`, per-page `doc_feedback: false`) with 30-locale i18n and schema updates, and completes standalone Rust static `c:` parity by adding `install`, `subscribe`, `tabs`, `accordion`, and `split` (`visual: code`, `chrome: terminal`, `side: start`, `ratio: 5:7`) with `BuildConfig`, cache invalidation, and quote-aware CLI config parsing. For security and agent standards, it adds offline Ruby stdlib `OpenSSL` cryptographic JWS verification for A2A Agent Cards (`EdDSA`, `ES256`, `ES384`, `RS256`, and `PS256` with strict base64url round-trip checks, 2048-bit RSA minimums, `use`/`key_ops` checks, and duplicate `kid` rejection, zero `base64` require) and hardens the MCP Streamable HTTP edge handler via `script/mcp/lib/origin.mjs` with strict DNS-rebinding `Origin`, `Sec-Fetch-Site: cross-site`, `MCP-Protocol-Version`, and `MCP-Session-Id` validation.

### Added

- Support code titles in tabs, [!code start:N], and compact registry
- Add standalone install, subscribe, tabs, accordion, and split c: sections
- Add offline A2A OpenSSL JWS verification and MCP edge hardening
- Add gemini and grok open_in plus opt-in doc_feedback bar
- Document v2.17.0 features and promote ADRs

### Security

- Harden JWS, Origin, code directive, and inline config parsing

## [2.16.0] - 2026-12-29

Visual: install pins update to `2.16.0` across docs home and install guides; docs `reference/changelog` gains the 2.16.0 entry; `c: gallery` and `layout: slides` adopt progressive CSS Carousel styling where supported; no unintended visual changes to existing starter demos.

2.16.0 closes all remaining 2.15 follow-ups across MCP Apps hardening (`initialize` `capabilities.ui: {}`, strict `mimeType` allowlist, default `_meta.ui.csp` on HTML and SVG payloads, and wildcard/control rejection), `css-manifest.mjs` Liquid partial hashing, `registry.html` line-cap cleanup, and AAA discovery checks for `http-message-signatures-directory` and `mcp-apps.json`. It adds opt-in zero-JS Expressive Code authoring features (`modootoday.code_line_numbers: true`, `[!code title:<label>]`, and text-node-safe `[!code word:<term>]`) across Liquid, CSS, and the Rust transform crate; expands standalone Rust parity with `code_annotations`/`code_line_numbers` config and cache invalidation, `prune_shortlinks`, strict recursive percent-decoding guards, 9-locale shortlink redirect copy, and native `pricing`/`linkcards`/`params`/`gallery` `c:` sections; and removes the `base64` stdlib require for Ruby 3.4/4.0 compatibility. For web and agent standards, it ships RFC 9842 `Use-As-Dictionary` edge header helpers (`script/edge/dictionary.mjs`), offline A2A v1.0 RFC 8785 JCS/JWS validation (with duplicate-key and `jku`/`x5u` HTTPS checks), `modootoday-stubs SRC --ide`, progressive CSS Carousel styling (`@supports (scroll-marker-group: after)`, zero `@supports selector(`, full keyboard focus rings), `--csl=chicago`, safer `ipynb` output rendering (`text/markdown`, `text/latex`, REXML-sanitized static `image/svg+xml`), and synchronized EN/KO/JA guides including the new compression-dictionaries-and-IDE recipe.

### Added

- Add RFC 9842 dictionary headers, A2A JCS verifier, and IDE schema CLI
- Add standalone code_annotations, shortlink pruning, and showcase c: sections
- Add zero-JS line numbers, code titles, and word highlights
- Add progressive CSS Carousel and academic Chicago/ipynb parity

### Changed

- Update EN/KO/JA guides, add RFC 9842/IDE recipe, promote 5 ADRs

### Fixed

- Close v2.15 P2 gaps across MCP Apps, css-manifest, registry, and AAA

## [2.15.0] - 2026-12-28

Visual: install pins update to `2.15.0` across docs home and install guides; docs `reference/changelog` gains the 2.15.0 entry; docs `guides/configuration` grows for the `2.15` `code_annotations` and `build` rows; no unintended visual changes to starter demos.

2.15.0 adds opt-in syntax-preserving code line annotations (`modootoday.code_annotations: true`, default `false`) with zero JavaScript across Track A Liquid and Track B `TransformBridge` (`[!code ++]`, `[!code --]`, `[!code highlight]`, `[!code focus]`), while preserving `tabindex="0"` and `data-mt-line` on highlighted focus blocks. It fixes Track B `TransformBridge` to trigger on `<img ` and forward `image_dims`, `baseurl`, `page_url`, and `code_annotations` (with matching `DiffCache` and `OutputCacheKey` digests), right-sizes 8 JS asset gzip caps, and adds 5 native standalone Rust `c:` section renderers (`filetree`, `details`, `quote`, `cta`, `timeline`) plus deterministic `/s/<id>/` shortlink redirects with `global_digest` invalidation and `%2e%2e` path guards. For 2026 web and agent standards, it ships declarative edge response headers (`script/edge/headers.mjs` for `Content-Usage`, `Content-Signal`, `Speculation-Rules`, and RFC 8288 `Link` with quote/angle-bracket-aware merging), opt-in `layout: bot-auth` (RFC 9421 `/.well-known/http-message-signatures-directory` with strict private-key/PEM/URL validation), opt-in MCP Apps `ui://` metadata (`script/mcp/lib/apps.mjs`), synchronized EN/KO/JA guides and two new recipe sets (`code-annotations`, `bot-auth-and-mcp-apps`).

### Added

- Add extra c: section renderers and shortlink redirect parity
- Add opt-in syntax-preserving code annotations
- Add declarative headers, bot-auth JWKS, and MCP Apps ui:// metadata

### Changed

- Update EN/KO/JA guides, add recipes, promote 4 ADRs to active

### Fixed

- Forward image_dims in TransformBridge and right-size 8 JS caps
- Resolve verifier P1/P2 audit findings and refresh generated manifests
- Register bot-auth in layout map, stamp source_revs, and fix R3 descriptions

### Security

- Tighten double-encoded %2f and top-level JWKS secret checks

## [2.14.1] - 2026-12-28

Visual: install pins update to `2.14.1` across docs home and install guides; docs `reference/changelog` gains the 2.14.1 entry; no unintended visual changes to starter demos.

2.14.1 fixes three issues discovered while dogfooding `2.14.0` across starter sites. Collapsible `c: filetree` `<details><summary>` rows now enforce `min-block-size: 1.5rem` and `line-height: 1.75` to meet WCAG 2.2 2.5.8 target size (`>= 24px`). Static math (`modootoday.math.mode: static`) now renders single-line inline `$...$` expressions from Kramdown HTML via a linear pure-Liquid pre-pass (skipping code spans/blocks, HTML tags, currency, and `$$`), and both Liquid `image-dims.html` and Rust `transform_image_dims` resolve relative `../` image paths against `page.url` before matching `_data/image_dims.yml`.

### Fixed

- Resolve filetree target-size, inline math, and relative image dims

## [2.14.0] - 2026-12-27

Visual: install pins update to `2.14.0` across docs home and install guides; docs `reference/changelog` gains the 2.14.0 entry; docs `configuration` grows for the `2.14` comments, A2A, OpenAPI 3.2, and shortlink rows; no unintended visual changes to starter demos.

2.14.0 closes the `2.13.0` follow-ups (localizing `backlinks-global.js` with 7 new keys across all 30 locales / 327 keys, moving `backlinks-global.test.js` into `npm test`, and hardening `math.html` and `figures.rb` backslash/code-fence handling) and wires `_data/image_dims.yml` loading plus native `c:` sections (`callout`, `cards`/`features`, `steps`, `faq`) into the optional pure-safe Rust streaming pipeline while keeping `ABI_VERSION = 1` and zero new Cargo dependencies. It adds OpenAPI 3.2 support (`QUERY` method, `itemSchema` streaming media types, cycle-safe hierarchical `tags` breadcrumbs, and schema symlink guards), additive A2A Agent Card v1.0 fields (`supportedInterfaces` and RFC 7515/8785 JWS `signatures` alongside the `0.3.0` default), and opt-in click-to-load scriptless Bluesky/Mastodon JSON comment facades under strict CSP (`textContent`-only DOM, 256 KiB cap, 8s timeout, `redirect: "error"`, with `comments.css` gzip cap aligned at `768 B`). It also ships deterministic shortlinks (`modootoday-stubs SRC --shortlinks` generating `/s/<id>/` static redirects, `_data/shortlinks.yml`, and a `page-actions` "Copy short link" button), an opt-in `maintenance.yml.erb` workflow template, and the EN/KO/JA `maintenance-workflow` recipe under `docs/recipes/system/`.

### Added

- Wire Rust image dims/sections, add OpenAPI 3.2, A2A v1.0, social comments, and shortlinks

## [2.13.0] - 2026-12-27

Visual: install pins update to `2.13.0` across docs home and install guides; docs `reference/changelog` gains the 2.13.0 entry; non-`doc` content layouts now render `summary:` and `sources:` blocks (expected height growth on `docs-plugins`, `docs-reference`, `docs-api`, `landing-pricing`, `landing-privacy`, and `landing-download`).

2.13.0 adds build-time image dimensions (`modootoday-stubs SRC --image-dims` with shared PNG/GIF/WebP/JPEG/AVIF/SVG parsing and automatic `width`, `height`, and `decoding="async"` injection in Liquid and Rust), opt-in `modootoday.css: compact` stylesheet bundling (keeping `kind="css"` context sheets), and raised `print/paper.css` (`768 B`) and `filetree.css` (`640 B`) caps. It brings universal answer-first `summary:` and `sources:` rendering across 13 content layout families (plus directory self-details), upgrades the shared MCP bridge to `2026-07-28` stateless core with `server/discover` and SEP-2640 (`skills/list`, `skills/get`, backwards-compatible with `2025-03-26`), and dual-binds WebMCP to `document.modelContext` and `navigator.modelContext` with optional `waitForToolsUntil`. Authoring and native builds gain opt-in collapsible `c: filetree` (`collapse: true`), opt-in `backlinks_graph: global` (120-node capped dynamic import with semantic list fallback), inline static MathML (`$...$`), outer-quote stripping in `security.txt` checks, clearer empty-`url:` robots hints, and native Rust `c:` section rendering (`callout`, `cards`/`features`, `steps`, `faq`) while keeping `ABI_VERSION = 1` and zero new Cargo dependencies.

### Added

- Lock in 14/14 strict AAA/TT gates and complete Wave 7 orbit cleanup
- Add auto image dims, css compact, universal AEO, MCP 2026-07-28, UX, and native sections

### Fixed

- Update starter-gitlinks to PR flow, fix starters.yml checks, sync saas CLS fix
- Update workflow_test permissions and sync docs CLS fix
- Replace regex SVG tag scan and match dart-sass attribute quoting

## [2.12.0] - 2026-12-27

Visual: install pins update to `2.12.0` across docs home and install guides; docs `reference/changelog` gains the 2.12.0 entry; docs `configuration` grows for the `doc_reading_time` ordering row; no unintended visual changes to starter demos.

2.12.0 resolves the remaining `2.11.2` follow-ups and establishes the automated AAA starter quality engine ahead of the 14-starter upgrade waves. `doc_reading_time` now inserts after `sections.html` and after `.mt-summary` to preserve hero sizing, lead styling, and Answer-First summary adjacency, while `modootoday-stubs --agent-skill` emits a classic-Pages-safe `SKILL.md.txt` stub (`layout: null`, verbatim raw Markdown bytes matching `index.json` SHA-256) automatically synced by `script/release-prep` and verified by `modootoday-check`. Starter tooling adds the 6-pillar, 100-point `modootoday-check --aaa` scorecard and `rake starters:aaa`, `>= 2.12.0`-gated `pwa`/`search-vectors`/`agent-skill` stub sync, an onboarding-focused `README.md.erb`, Track A/B `search-vectors --check` CI steps, `QA_TT=1` Trusted Types enforcement for CSP-strict starters, and the Track A `_site` ownership guard in `pages-pdf.yml.erb`.

### Added

- Add --aaa 6-pillar scorecard and rake starters:aaa
- Add >=2.12.0 stub sync, AAA README, vector CI gate, and QA_TT

### Fixed

- Place doc reading time after sections and ship classic-Pages-safe SKILL.md stub

## [2.11.2] - 2026-12-26

Visual: install pins update to `2.11.2` across docs home and install guides; docs `reference/changelog` gains the 2.11.2 entry; no unintended visual changes to starter demos.

2.11.2 completes cross-OS verification across all four native release targets (`linux-x86_64`, `linux-arm64`, `macos-arm64`, `windows-x86_64`) with precompiled CSS bundles, superseding gem-only `2.11.0` and `2.11.1`. It fixes Windows backslash JSON serialization in `audit_test` and adds permanent `macos-15` and `windows-latest` Rust test coverage to pull request CI.

### Fixed

- Escape Windows paths in audit_test and add cross-OS Rust CI

## [2.11.1] - 2026-12-26

Visual: install pins update to `2.11.1` across docs home and install guides; docs `reference/changelog` gains the 2.11.1 entry; no unintended visual changes to starter demos.

2.11.1 fixes cross-platform portability issues in the optional native Rust engine so all four release targets (`linux-x86_64`, `linux-arm64`, `macos-arm64`, `windows-x86_64`) pass verification and ship with precompiled CSS bundles, superseding gem-only `2.11.0`. Atomic file and cache manifest writes now canonicalize parent directories instead of rejecting macOS system symlinks (`/var`, `/tmp`), while Unix symlink tests are gated behind `#[cfg(unix)]` on Windows.

### Fixed

- Fix macOS system-symlink writes and Windows unix-only tests

## [2.11.0] - 2026-12-26

Visual: install pins update to `2.11.0` across docs home and install guides; docs `reference/changelog` gains the 2.11.0 entry; docs `configuration` grows for the `2.11` rows; no unintended visual changes to starter demos.

2.11.0 closes gaps across the optional pure-safe Rust engine, 2026 web and agent standards, strict-CSP/Trusted Types frontend security, 30-locale i18n, and CI hardening while preserving classic GitHub Pages compatibility. The native engine adds a precompiled CSS bundle (`pack-native.rb --css-dir=`, `release.yml`), standalone shell/page parity (`search.html`, `404.html`, `llms-full.txt`, ESM scripts, localized search shards), Int8 64-dim `--emit-vectors`, Windows library discovery, hardened Ruby cache keys, and expanded HTML/JSON-LD/a11y/llms/freshness/SARIF audits. Standards and CLI tooling add `content_signal` in `robots.txt`, opt-in `layout: tdmrep` (`/.well-known/tdmrep.json`), Static Agent Marketplace `0.2.0-draft` alignment, `modootoday-check --report=sarif`, `--search-vectors`, `--agent-skill`, linear ReDoS-safe parsers, and updated JSON schemas. Frontend and QA add the same-origin validating `modootoday-sw` Trusted Types policy for PWA service worker registration, `QA_TT=1` CI enforcement, eight new feature Sass partial/sheet pairs, 42 new keys across all 30 locales (320 total), six Playwright audit modules, and `timeout-minutes` plus `docs-build` static checks across CI workflows.

### Added

- Standalone parity, vectors, build hardening, and CSS bundling
- Tighten asset/link/jsonld checks and add css, a11y, budget, freshness, and sarif
- Add tdmrep, content-signal, SAM 0.2, SARIF, stubs, and script hardening
- Harden CSP/TT, add feature CSS, and expand 30-locale i18n

## [2.10.0] - 2026-12-26

Visual: install pins update to `2.10.0` across docs home and install guides; docs `reference/changelog` gains the 2.10.0 entry; docs `configuration` grows for the `2.10` `search.hybrid` and `code_run` rows; no unintended visual changes to starter demos.

2.10.0 advances the zero-Jekyll native engine, docs verification, and interactive reading workflows while keeping classic GitHub Pages compatibility unchanged. The optional pure-safe Rust engine adds `--theme-root` incremental theme and site asset copying plus deterministic `feed.xml` (Atom 1.0), `feed.json` (JSON Feed 1.1), and `robots.txt` emission (`--emit-feeds` / `--no-feeds`) while staying within the existing crate layout and `ABI_VERSION = 1`. Agent discovery and docs CI add `format: sep-1649` v1 Server Card support on `layout: mcp-card`, `modootoday-check --code-lint`, and `modootoday-check --doc-drift[=MANIFEST]`. Reader UX gains opt-in client-side hybrid search (`modootoday.search.hybrid`, BM25F plus optional quantized `search-vec.json`), an opt-in sandboxed JavaScript console runner (`modootoday.code_run`, `allow-scripts` without `allow-same-origin`, Trusted Types clean), and right-sized budgets across seven near-cap JS assets.

### Added

- Add SEP-1649 v1 mcp-card, --code-lint, and --doc-drift
- Add hybrid search, sandboxed JS runner, and cap headroom
- Standalone theme asset copying and feed/robots emission

## [2.9.0] - 2026-12-26

Visual: install pins update to `2.9.0` across docs home and install guides; docs `reference/changelog` gains the 2.9.0 entry; docs `configuration` grows for the `2.9` `link_preview` and `backlinks_graph` rows; no unintended visual changes to starter demos.

2.9.0 completes the agent discovery triangle with opt-in `layout: api-catalog` (RFC 9727 `/.well-known/api-catalog`), `layout: agent-card` (A2A `/.well-known/agent-card.json`), and MCP SEP-1649 `/.well-known/mcp/server-card.json` support, alongside a Pages `include-hidden-files` warning guard, `modootoday-check --llms-budget[=TOKENS]`, and deployable zero-dependency edge Markdown negotiation adapters (`script/edge/`). The optional pure-safe Rust engine now reads `_config.yml` defaults (`title`, `lang`, `baseurl`, `modootoday.preset`), upgrades `--theme-shell` to full strict-CSP documentation chrome (sidebar, right TOC, breadcrumbs, prev/next pagination, footer, presets, theme toggle), and serves a loopback-only `/__mt_reload.js` auto-reload client. Documentation sites also gain opt-in `modootoday.link_preview` popovers and `modootoday.backlinks_graph` radial SVG knowledge graphs built as colocated, strict-CSP, Trusted Types-clean components.

### Added

- Add opt-in link preview popover and backlinks knowledge graph
- Add api-catalog, agent-card, SEP-1649, pages guard, llms budget, and edge markdown
- Add full theme-shell chrome, _config.yml reader, and loopback auto-reload

## [2.8.1] - 2026-12-25

Visual: install pins update to `2.8.1` across docs home and install guides; docs `reference/changelog` gains the 2.8.1 entry; no unintended visual changes to starter demos.

2.8.1 fixes GitHub Pages artifact packaging for non-marketplace starters that declare dot-prefixed entries (such as `.well-known`) in `_config.yml` `include:`. Generated `pages.yml` workflows now pass `include-hidden-files: true` to `actions/upload-pages-artifact@v5` for those starters, gated to `>= 2.8.1` so pinned `2.8.0` starters stay drift-free, allowing endpoints such as `/.well-known/mcp.json` to publish reliably.

### Fixed

- Upload hidden dot-prefixed includes on Pages

## [2.8.0] - 2026-12-25

Visual: install pins update to `2.8.0` across docs home and install guides; docs `reference/changelog` gains the 2.8.0 entry; docs `configuration` grows for the `2.8` `page_actions.open_in`, `feedback.endpoint`, and `doc_reading_time` options; no unintended visual changes to starter demos.

2.8.0 brings modern AI licensing, discovery, and reader workflows alongside a practical Tier-3 native authoring loop: new opt-in layouts add RSL 1.0 (`layout: rsl` plus `robots.html` `license:`), JSON Feed 1.1 (`layout: json-feed`), and static MCP Server Cards (`layout: mcp-card` at `/.well-known/mcp.json`) with matching checker validators and schema updates. Page actions support opt-in static "Open in AI" links (`claude`, `chatgpt`, `perplexity`), feedback gains an optional tracker-free BYO HTTPS endpoint (`feedback.js`, Trusted Types clean, 30 locales), and documentation guides add opt-in `series:`, `doc_reading_time`, and Korean character-rate calibration. The optional pure-safe Rust engine expands syntax highlighting to 25 language families, introduces an opt-in strict-CSP `--theme-shell` HTML shell, and adds a loopback-only `jekyll-modootoday serve` preview server with SSE live reload.

### Added

- Add 25-lang highlighter, theme shell, and loopback serve with SSE
- Add RSL, JSON Feed, MCP card, open-in AI, feedback widget, and doc series
- Add RSL, JSON Feed, MCP card, open_in, feedback endpoint, and doc_reading_time checks

### Fixed

- Resolve verifier findings, update docs stamps and starter map

## [2.7.0] - 2026-12-25

Visual: install pins update to `2.7.0` across docs home and install guides; docs `reference/changelog` gains the 2.7.0 entry; docs `configuration` grows for the `2.7` WebMCP and build notes; no unintended visual changes to starter demos.

2.7.0 completes the native build engine and modern developer experience: the optional Rust workspace adds a pure-safe Rouge-compatible syntax highlighter for 12+ languages, opt-in flat-URL hex-prefix sharding (`--shard-depth=0..2`), per-language `search.json`/`search-<lang>.json` shard emission, and a zero-dependency `jekyll-modootoday watch` loop. A new stdlib `jekyll-modootoday-native` CLI installs, verifies (`SHA256SUMS` + Sigstore), inspects (`doctor`), and exports native bundles across a 4-target release matrix adding `windows-x86_64`, paired with parallel release `push` tests and `script/dev/serve.rb --native`. Authoring and agent workflows gain shell prompt-stripping copy, code wrap toggle, terminal frame styling, WCAG AA syntax contrast checks, deterministic `modootoday-check --freshness[=DAYS]`, Skills over MCP (`skills/list`, `skill://`), expanded declarative WebMCP forms (`filter_items`, `subscribe_updates`, `api_request`), command-palette `<mark>` snippets and quick actions, and `modootoday-stubs --eject=<ns>/<id>|list`.

### Added

- Add Rouge highlighter, flat-URL sharding, search shards, and watch CLI
- Add native manager CLI, 4-target release matrix, freshness, and eject
- Add code UX, Skills over MCP, WebMCP forms, and palette actions

## [2.6.0] - 2026-12-25

Visual: install pins update to `2.6.0` across docs home and install guides; docs `reference/changelog` gains the 2.6.0 entry; docs `configuration` grows for the new `modootoday.build` table rows; no unintended visual changes to starter demos.

2.6.0 adds a dual-track `100k+`-page build engine: opt-in Ruby acceleration (`modootoday.build`) with `O(1)` lookup indices, localized `NavCache`, `OutputCache` for pages and writable collections with neighbor invalidation, HTML-chunk-sharded `modootoday-check --jobs=N`, and an optional 8-crate Rust native workspace (`core`, `markdown`, `index`, `transform`, `audit`, `render`, `ffi`, `cli`) with zero-dependency C-ABI (`Fiddle`) and CLI transports plus transparent Kramdown/Liquid fallbacks. Native releases now ship deterministic tarballs for `linux-x86_64`, `linux-arm64`, and `macos-arm64` alongside the CLI tarball with unified `SHA256SUMS` and Sigstore provenance attestations. The native engine builds `100,000` flat-URL pages in `31.2s` cold (`2.8s` warm) and audits real docs sites in under `0.5s` while keeping classic GitHub Pages compatibility unchanged.

### Added

- Add Ruby build engine, O(1) lookups, caches, and parallel check
- Add 7-crate Rust workspace, Fiddle FFI, CLI, and parity tests
- Add NavCache baseurl, OutputCache, HTML-sharded parallel check, and transform bridge
- Add jekyll-modootoday-transform crate and 9th C-ABI symbol
- Add baseurl AuditConfig, anchor/scheme checks, and parallel walk
- Complete Wave-3 v2.6.0 zero-residual finish

### Changed

- Optimize manifest disk cache, align FFI ABI, and record 100k benchmarks
- Cache SafeRoot dirs, add flat_urls, parallelize scan and emit_outputs
- Bound SafeRoot dir cache and add flat-URL audit aliases

### Fixed

- Harden NavCache escaping, atomic writes, and symlink checks
- Localize NavCache, ignore volatile config in OutputCache, accept JSON-LD @graph

## [2.5.0] - 2026-12-25

Visual: install pins update to `2.5.0` across docs home and install guides; docs `reference/changelog` gains the 2.5.0 entry; no unintended visual changes to starter demos.

2.5.0 completes 100% component colocation (`56/56` under `src/components/<ns>/<id>/` with byte-identical projection and full-coverage checks), codifies strict SemVer 2.0.0 and zero-residual release completeness rules, and hardens MCP with UTF-8 byte-boundary truncation, `resources/*`, `prompts/*`, new tools, and Deno Deploy and Vercel Edge adapters. It adds an opt-in BYO Ask-AI facade (`modootoday.ai_search`, `layout: search-chunks`, `ask.js`), API Playground v2 (DOM-only JSON tree, session-only auth, Go/Ruby/HTTPie samples, GraphQL try-it), deterministic JSON Schema `2020-12` contracts, a loopback dev check overlay (`serve.rb --overlay`), local multi-repo docs federation (`--federate`), and version snapshots (`--snapshot-version`). It finishes opt-in print and academic publishing (binding margins, 2-column paper style, inline static MathML helper, stdlib SVG QR generator, Marimo `.py` converter, APA/IEEE CSL presets), IndieWeb/Fediverse tags, `layout: slides`, click-to-load interactive SVG charts, 30 theme UI locales (adding `nl`, `sv`, `cs`, `hu`, `he`, `bn`, `hi`), and a synthetic scale benchmark with Liquid `O(N)` optimizations.

### Added

- Complete 56/56 colocation, harden MCP, and codify SemVer gate
- Add Ask-AI facade, API playground v2, JSON schemas, overlay, federation, and snapshots
- Complete print, academic, IndieWeb, slides, charts, 30 locales, and O(N) scale

## [2.4.0] - 2026-12-24

Visual: install pins update to `2.4.0` across docs home and install guides; docs `reference/changelog` gains the 2.3.0 and 2.4.0 entries; no unintended visual changes to starter demos.

2.4.0 colocates 20 more components across `content`, `chrome`, `structure`, and `data` into `src/components/<ns>/<id>/` (26/56 total, byte-identical projection with `components-build --check`), adds a lightweight strict-CSP `commandfor` invoker fallback (`assets/js/modootoday/chrome/invoker.js`), and adds progressive CSS `::scroll-marker` support for `.mt-carousel` with `mt-focus-ring` styling and reduced-motion support. It introduces deterministic JSON/Markdown audit reporting (`modootoday-check --report=json|md`) and opt-in SSRF-safe external link checking (`--links --external`, DNS-pinned with IPv4/IPv6 private and special-prefix blocking). It also adds a translation-lag report (`modootoday-stubs --translation-lag [--json]`) reusing `PageLang` and `SourceRev`.

### Added

- Colocate Waves 3-4 components to reach 26/56
- Add AEO audit report, SSRF-safe external link check, and translation lag CLI

### Changed

- Stage v2.4.0 audit-and-localization recipe and upgrade, api, roadmap updates (adr:modootoday/20261224135005, adr:modootoday/20261224135006)

## [2.3.0] - 2026-12-24

Visual: install pins update to `2.3.0` across docs home and install guides; docs `reference/changelog` gains the 2.3.0 entry; no unintended visual changes to starter demos.

2.3.0 adds a zero-dependency Cloudflare Worker Streamable HTTP MCP template (`script/mcp/worker-mcp.mjs`, protocol version `2025-03-26`) with `Accept: text/markdown` negotiation and strict origin allowlisting, plus a loopback-only local dev server (`script/dev/serve.rb`) with live reload and optional background checks. It extends `modootoday-stubs` with OpenAPI 3.1 webhooks, bounded local `$ref` resolution, response examples, and stdlib GraphQL and AsyncAPI generators (`--spec=graphql:PATH|asyncapi:PATH`). It also adds stdlib BibTeX/CSL-JSON and Jupyter `.ipynb` Markdown converters (`--academic=bib:FILE|ipynb:PATH`) alongside EN/KO/JA Sveltia local backend and edge MCP recipes.

### Added

- Add OpenAPI 3.1 webhooks and GraphQL/AsyncAPI generators
- Add stdlib BibTeX/CSL-JSON and Jupyter notebook converters
- Wire --academic CLI, refresh README tables, promote v2.3.0 ADRs (adr:modootoday/20261224135001, adr:modootoday/20261224135002, adr:modootoday/20261224135003, adr:modootoday/20261224135004)

### Changed

- Stage v2.3.0 recipes and upgrade, api, roadmap updates (adr:modootoday/20261224135001, adr:modootoday/20261224135002, adr:modootoday/20261224135003, adr:modootoday/20261224135004)

### Fixed

- Resolve Stage 1 verifier P1 and P2 hardening notes

## [2.2.0] - 2026-12-24

Visual: install pins update to `2.2.0` across docs home and install guides; docs `guides/configuration` adds the `analytics` row and `reference/changelog` gains the 2.1.0 and 2.2.0 entries; no unintended visual changes to starter demos.

2.2.0 adds opt-in Track B Pagefind indexing (`modootoday.search.engine: pagefind`, starter workflow gated `>= 2.2.0` on `!remote?`) with a lazy strict-CSP client adapter that keeps built-in Search v2 as the default on Track A. It migrates five more content components (`badge`, `kbd`, `footnotes`, `progress`, and `reveal`) into `src/components/content/` and adds deterministic CSS asset hashing (`script/assets/css-manifest.mjs`, `_data/css_manifest.json`, and `_includes/modootoday/assets/css-hashes.html`) wired into `asset_version: hash`. It also introduces opt-in cookieless analytics (`plausible`, `umami`, and `cloudflare` with required SRI on external scripts), HTTPS validation for static form endpoints (`c: subscribe` and `contact`), and a click-to-load sandboxed `code-preview.js` iframe facade with Trusted Types support (`modootoday-preview`).

### Added

- Add Track B Pagefind config/workflow and Wave 2 component colocation
- Add cookieless analytics and HTTPS form endpoint validation
- Wire pagefind data-engine hook and promote v2.2.0 specs (adr:modootoday/20261224084504, adr:modootoday/20261224084505, plan:modootoday/20261224084500)

### Changed

- Stage v2.2.0 recipes and upgrade, api, roadmap updates (adr:modootoday/20261224084504, adr:modootoday/20261224084505)
- Document modootoday.analytics and CSS asset hashing (adr:modootoday/20261224084504, adr:modootoday/20261224084505)

### Security

- Resolve Stage 2 verifier P2 hardening notes

## [2.1.0] - 2026-12-24

Visual: install pins update to `2.1.0` across docs home and install guides; docs `reference/changelog` gains the 2.1.0 release entry; no unintended visual differences across 90 docs shots and 14 starter demos.

2.1.0 adds a deterministic Sveltia CMS schema generator (`modootoday-stubs --cms=sveltia`), multi-language OpenAPI request samples (`c: tabs` for cURL, JavaScript, and Python), and an opt-in click-to-run `openapi-try` facade with HTTPS-only requests, streaming byte caps, and strict CSP compliance. It also ships a zero-dependency stdio JSON-RPC 2.0 MCP server (`script/mcp/docs-mcp.mjs`, protocol version `2025-03-26`) with EN/KO/JA Worker `/mcp` and Sveltia CMS recipes plus a `standards.yml` entry for `mcp`. A pure static strict-CSP Theme Customizer under `docs/guides/tools/` uses CSSOM updates and YAML/SCSS snippet export with zero gem runtime payload.

### Added

- Add Sveltia CMS generator and OpenAPI samples/try-it contract
- Add static strict-CSP theme customizer tool
- Wire page.openapi_try include and promote v2.1.0 ADRs (adr:modootoday/20261224084501, adr:modootoday/20261224084502, adr:modootoday/20261224084503)

### Changed

- Stage v2.1.0 recipes, mcp standard, and docs updates (adr:modootoday/20261224084501, adr:modootoday/20261224084502, adr:modootoday/20261224084503)

## [2.0.0] - 2026-12-24

Visual: install pins update to `2.0.0` across docs home and install guides; docs `reference/changelog` gains the 2.0.0 release entry; no unintended visual changes to starter demos.

2.0.0 consolidates all 37 legacy Sass partials into `_sass/modootoday/components/<ns>/`, introduces the `src/components/content/callout/` colocation projection pilot (`script/components/components-build`), and promotes legacy-path shadowing checks to errors while keeping `md-components v1` content syntax unchanged. It flips strict nested JSON-LD validation (`--strict-schema`) and DTCG `2025.10` token export to default (`--no-strict-schema` and `--format=legacy` remain available for transitions). It also modularizes `search.js`, ships a deterministic gem-bundled content-hashed ESM manifest (`modootoday.asset_version: hash`), and adds progressive CSS Anchor Positioning for figure zoom popovers.

### Changed

- **Breaking:** Migrate 37 Sass partials, add component projection, flip strict schema & DTCG defaults
- Add v2.0.0 migration guide, promote Stage 4 ADRs, archive plan (adr:modootoday/20261221165344, adr:modootoday/20261223091506, adr:modootoday/20261216141824, plan:modootoday/20261223091500)

### Fixed

- Move components-build into script/components/ to satisfy 12-file cap

## [1.24.0] - 2026-12-24

Visual: install pins update to `1.24.0` across docs home and install guides; docs `reference/changelog` gains the 1.24.0 release entry; no unintended visual changes to starter demos.

1.24.0 adds opt-in support for Static Agent Marketplace `0.2.0-draft` and Agent Skills Discovery `0.2.0`, AIPREF and C2PA sidecar validation, an enforcing Trusted Types Playwright audit, and stricter `document.modelContext` WebMCP handling while keeping `0.1.0-draft` defaults unchanged. It also ships lazy-loaded Search v2 extensions (fuzzy matching, synonyms, weighted ranking, and facets), a stdlib-only OpenAPI 3.x static Markdown generator (`modootoday-stubs --openapi`), opt-in responsive image and SVG OpenGraph card scripts, build-time backlinks, and a thin `layout: changelog-feed` wrapper. New EN/KO/JA recipes under `docs/recipes/standards/` and `docs/recipes/media/` document edge headers, C2PA signing boundaries, media/OG generation, and multi-repository docs workflows.

### Added

- Add search v2 modules, OpenAPI stubs, media scripts, backlinks, and changelog-feed

### Changed

- Document v1.24.0 standards, search v2, openapi, media, and backlinks (adr:modootoday/20261223091504, adr:modootoday/20261223091505)

### Fixed

- Require sharp for AVIF resize, guard synonym prototype keys, reject backslash --out

## [1.23.0] - 2026-12-23

Visual: install pins update to `1.23.0` across docs home and install guides; docs `reference/changelog` gains the 1.23.0 release entry; no unintended visual changes to starter demos.

1.23.0 adds an opt-in two-pass Chromium PDF generator with bookmarked table-of-contents page numbers, localized semantic table captions, running print headers, and workbook cover metadata while keeping existing `print: true` output unchanged. Sites can opt into `modootoday.print.pdf: true` for automated GitHub Actions PDF builds with conditional CJK fonts and `--base` resolution on both GitHub Pages and Jekyll 4 stacks, and pages can attach `tables:` captions numbered consistently across screen and print in all 23 languages. A self-contained migration recipe and synthetic fixture document how to adopt the new print layout without custom stylesheets.

### Added

- Add opt-in two-pass PDF workflow steps for v1.23+
- Add 2-pass PDF TOC builder, table captions, and print extensions

### Changed

- Document v1.23.0 two-pass PDF, table captions, and migration kit (adr:modootoday/20261223091503)

### Fixed

- Pass --base to two-pass PDF build on both stacks

## [1.22.0] - 2026-12-23

Visual: docs `guides/configuration`, `guides/upgrade`, `reference/api`, `reference/roadmap`, and `reference/changelog` grow with 1.22 notes; install pins update to `1.22.0` across docs home and install guides; pages with `modootoday.print` enabled show the Print / Save as PDF menu action (including `orbit`); no unintended visual changes to starter demos.

1.22.0 removes release-time marketplace drift, adds a strict-CSP Print / Save as PDF action to page menus, and cuts PR CI run times by sharding `github-pages`, `jekyll39`, and Lighthouse budget jobs. Sites using `modootoday.marketplace` now have `generator.version` updated automatically on publish for `1.22.0+` releases, and pages with `modootoday.print` enabled gain a localized Print / Save as PDF button (23 languages, zero shift on twin-less pages, full keyboard menu navigation). The docs site also enables `search.palette`, `schema.strict`, and `layout: speculation-rules` alongside live starter demonstrations.

### Added

- Auto-sync marketplace catalog on publish for v1.22+
- Add Print / Save as PDF action to page actions

### Changed

- Document v1.22.0 print action, ci shards, and demos (adr:modootoday/20261223091501, adr:modootoday/20261223091502)

## [1.21.0] - 2026-12-23

Visual: docs `guides/configuration` (`print` map & options), `guides/upgrade`, `reference/api`, `reference/roadmap`, `reference/rules`, and `reference/changelog` grow with 1.21 notes; install pins update to `1.21.0` across docs home and install guides; no unintended visual changes to starter demos.

1.21.0 introduces opt-in print extensions for booklets and papers while keeping existing `print: true` output byte-identical. Sites can configure `modootoday.print: {size: A4|Letter, footer}`, opt pages into `print: workbook` or `print: paper` (with screen/print counters that exclude `.mt-math`, paper metadata headers, `---` print page breaks, and expanded `details`/FAQ disclosures on styled pages), and control individual sections with `print:` (`false`, `only`, `{break: none}`, or `{page: landscape}`). The release also adds `modootoday-check` print validators, real headless Chromium PDF QA under strict CSP, and the new `print` starter.

### Added

- Add opt-in print extensions (modootoday.print map, page print: workbook/paper, section print controls, screen/print counters, real PDF QA check) and unpublished print starter (adr:modootoday/20261223000001)

## [1.20.0] - 2026-12-23

Visual: docs `components/kitchen-sink` (`c: push`), `guides/configuration` (`versions` and `pwa.push`), `recipes/pwa` (`Web Push`), `guides/upgrade`, `reference/api`, `reference/roadmap`, and `reference/changelog` grow with 1.20 notes; install pins update to `1.20.0` across docs home and install guides; no unintended visual changes to starter demos.

1.20.0 adds two non-breaking opt-in capabilities alongside compatibility fixes while keeping existing sites unchanged by default. Versioned docs (`modootoday.versions`) provides a Liquid-only version switcher, per-version navigation overrides, older/preview notices, `noindex_older` defaults, and scoped search across pages, posts, and collections. Bring-your-own Web Push (`modootoday.pwa.push` and `c: push`) adds conditional service worker import, RFC 8292 P-256 public-key validation, click-only permission prompts, and same-origin notification guards. The release also fixes a `modootoday-check` crash on empty `.txt` files and uses core Ruby `unpack1("m0")` decoding for Ruby 3.4/4.0 compatibility.

### Added

- Add opt-in versioned docs (modootoday.versions) with switcher, per-version navigation, older/preview notices, noindex_older defaults, and search scoping (adr:modootoday/20261222223501)
- Add opt-in BYO Web Push (modootoday.pwa.push, c: push) with conditional worker import, RFC 8292 public-key validation, and same-origin notification guards (adr:modootoday/20261222223502)

### Fixed

- Fix modootoday-check crash when a site contains an empty .txt file (adr:modootoday/20261223000001)

## [1.19.0] - 2026-12-22

Visual: docs `guides/agents`, `guides/upgrade`, `recipes/csp`, `reference/api`, `reference/roadmap`, and `reference/changelog` grow with 1.19 notes; install pins update to `1.19.0` across docs home and install guides; breadcrumb, byline, and blog card title hit targets expand to 24px via zero-shift padding/negative margins with no unintended visual changes.

1.19.0 expands standards compliance, accessibility, and opt-in discovery while preserving strict CSP and `1.x` compatibility. New opt-in Liquid-only layouts add RFC 9116 `layout: security-txt` and WICG `layout: speculation-rules` with dedicated checker validators, paired with edge `Accept: text/markdown` and `Link` header recipes, progressive `view-transition-class: mt-chrome`, and an opt-in native `<dialog>` command palette (`modootoday.search.palette: true`). All theme scripts are now free of raw HTML DOM sinks (Trusted Types compatible), and automated WCAG 2.2 SC 2.5.8 target-size auditing passes across docs and all starter demos with zero violations.

### Added

- Add WP4-WP6 web standards, Trusted Types cleanup, target-size audit, and opt-in palette

### Changed

- Draft v1.19 upgrade, roadmap, API, CSP, edge negotiation, and standards registry
- Stamp v1.19 pages and source_revs

### Fixed

- Address Stage 2 audit P1/P2 findings and add regression tests

## [1.18.0] - 2026-12-22

Visual: docs `guides/performance`, `guides/upgrade`, `reference/roadmap`, and `reference/changelog` grow with 1.18 notes; install pins update to `1.18.0` across docs home and install guides; no unintended layout changes to starter demos.

1.18.0 focuses on release verification speed, CI parallelism, and runtime efficiency without changing public `1.x` authoring or CSS shadowing contracts. Releases now attach a deterministic, zero-dependency CLI tarball (`modootoday-cli-v1.18.0.tar.gz`) with `SHA256SUMS` and a Sigstore provenance bundle so Track A starter workflows (`>= 1.18.0`) can verify built sites fail-closed without installing Jekyll or Sass gems, while Track B workflows gain strict-key `.jekyll-cache` caching without `--incremental`. Docs QA now runs in parallel shards, `table-stack.js` fixes the 320px 143px reflow boundary by stacking on genuine 1px overflow, and redundant trigger scans are skipped in `sheets.html` for faster builds with byte-identical output.

### Changed

- Ship attested CLI tarball, shard docs QA, and fix 320px table reflow
- Draft v1.18 upgrade, performance, roadmap, and SLSA/Sigstore registry
- Stamp last_modified_at and source_revs for v1.18 docs
- Stamp last_modified_at after source_rev sync

### Fixed

- Cap pages.yml.erb at 150 lines and pin attestation source-ref
- Cap standards.yml at 150 lines and sync translation source_rev
- Guard shard report, gate 1.18 pages.yml, and update CHANGELOG

## [1.17.0] - 2026-12-21

Visual: docs `guides/configuration` adds `schema.strict` and `llms` rows; `guides/customize`, `guides/upgrade`, `reference/api`, `reference/cli`, `reference/roadmap`, and `reference/changelog` grow with 1.17 notes; diff code blocks gain start-side accent bars and hunk headers; no unintended layout changes to starter demos.

1.17.0 completes the non-breaking `1.x` preparation bridge alongside broad standards, security, performance, and documentation improvements. New opt-in options add `--strict-schema` (`modootoday.schema.strict: true`), migration warnings and a mapping table for older Sass partial paths, diff readability styling, and exclusive `name:` grouping on disclosure sections (`c: details`, `c: faq`, `c: accordion`). Hardened checks cover SRI, HTML5 custom elements, PWA routing and MIME types, WCAG 2.2 AA contrast, DTCG `2025.10`, Atom/RSS feeds, Schema.org v30 and ISO 8601 bounds, same-origin WebMCP forms, and RFC 8615 `.well-known/` rules, while byte-identical Liquid/Sass wiring and parallel YJIT CI cut build and test times substantially.

### Added

- Add --strict-schema and modootoday.schema.strict
- Warn on legacy Sass partial shadows and document migration map
- Add diff styling, J4 line-mark docs, and exclusive disclosure groups
- Add standards.yml SSOT, spec checks, and commit-check coverage

### Changed

- Optimize Liquid/Sass wiring, checker caching, and parallel CI (adr:modootoday/20261221163516)
- Improve human/agent readability, group llms.txt, and close out v1.17 docs (adr:modootoday/20261221171129, adr:modootoday/20261220181503)

### Fixed

- Harden SRI, custom elements, PWA routing, WCAG contrast, and DTCG
- Harden Atom/RSS feeds, Schema.org v30, WebMCP, and RFC 8615

### Security

- Resolve verifier findings across SRI, WebMCP, feeds, Schema, and SAM

## [1.16.0] - 2026-12-21

Visual: docs `components/kitchen-sink` grows from the new `c: contributors` section, `guides/configuration` grows from the new `comments` row, and `recipes/pwa` grows with the "Make available offline" page-action note; no unintended layout changes to starter demos or existing pages.

1.16.0 ships the three remaining non-breaking `1.x` roadmap features under `adr:modootoday/20261220181502`. Sites with `modootoday.pwa` enabled now offer a localized "Make available offline" / "Remove offline copy" action (`data-mt-offline-act`) in the page-actions menu backed by the Cache API, keeping the control hidden without JS or service worker support and catching failed fetches cleanly. A new Liquid-only `c: contributors` section and build-time repository figures summary read `_data/contributors.{yml,json}` or `site.github` with zero client JavaScript, zero runtime network calls, and checker validation of fields and safe URL schemes (blocking backslash paths). Opt-in `modootoday.comments` (`provider: giscus`) renders a static click-to-load facade with zero third-party requests on initial load, hides the trigger until JS is ready, moves keyboard focus safely on activation, documents explicit CSP exceptions, and adds checker rules blocking auto-loading comment scripts and iframes (including protocol-relative URLs).

### Added

- Add Make available offline page action
- Add build-time c: contributors section and repo figures
- Add opt-in click-to-load giscus comment facade

## [1.15.0] - 2026-12-20

Visual: docs `generated-pages`, `agents`, `upgrade`, `roadmap`, and `api` pages grow with 1.15 documentation; no visual changes to layouts or starter demos.

1.15.0 connects Static Agent Marketplace authoring directly to `modootoday-stubs --records` and guards generated marketplace artifacts in starter CI. Record sets now accept `list:` to read arrays nested inside `_data/<file>` mappings, default `key:` and `title:` to `name` for `data: agent_marketplace`, emit `marketplace_plugin:` or `marketplace_skill:` front matter automatically, and render `{name, url}` fact maps safely while respecting sibling `*_url` overrides. Generated starter `pages.yml` workflows run `modootoday-marketplace . --check` when `modootoday.marketplace` is configured as a mapping on theme `1.15.0` and later, and the docs site now ships `_data/source_revs.yml` checked in CI and `pre-push`.

### Added

- Support agent_marketplace SSOT and list key
- Check marketplace artifacts in CI and update 1.15 docs

## [1.14.0] - 2026-12-20

Visual: docs configuration page height increases from new 1.14 keys (`robots`, `translation_lag`, `webmcp`, `marketplace`) and `llms` shard notes; docs `upgrade`, `cli`, and `api` pages grow with 1.14 sections. No unintended layout changes.

1.14.0 delivers the latest-standard SEO, AEO, GEO, search, and agent-discovery upgrades. Author and profile pages emit `ProfilePage` with `Person` `mainEntity` linked by article author `@id` nodes, non-body chrome carries `data-nosnippet` on valid elements, and opt-in `modootoday.robots` adds `image_preview` plus Bing `ai-grounding` and `ai-training` controls. Search v2 introduces per-language shards, Liquid-extracted `h2`/`h3` heading anchors, and opt-in WebMCP (`document.modelContext` only). Sites can now split `llms-full.txt` into `llms-<section>.txt` shards, link `/llms.txt` via `rel="describedby"`, emit Liquid-only `sitemap`, `schemamap`, and NLWeb `schema-feed` (`.jsonl`) outputs, declare `usage_ai_training:` and IETF `aipref` `content_usage:` policies in `layout: robots`, validate Schema.org v30 `Quantity` subclasses, and surface localized `source_rev` translation-lag notices (`modootoday-stubs --source-revs`). For plugin and skill publishing, `modootoday-marketplace` provides the Static Agent Marketplace `0.1.0-draft` reference generator, validator, lock checks, and `modootoday-check` conformance rules, hardened for symlink containment, path safety, ZIP integrity, and strict CSP compatibility.

### Added

- Emit author ProfilePage mainEntity, data-nosnippet, and site robots image_preview (adr:modootoday/20261219133601, adr:modootoday/20261219133602)
- Add Search v2 language shards, heading anchors, and opt-in WebMCP (adr:modootoday/20261219133603, adr:modootoday/20261219144501)
- Add opt-in section shards and llms.txt v2 section links (adr:modootoday/20261219133604)
- Add opt-in layout: sitemap and translation-lag notice (adr:modootoday/20261219133604)
- Add AI usage preferences, NLWeb Schema Feeds, and Schema.org v30 checks (adr:modootoday/20261219144502, adr:modootoday/20261219144503)
- Implement Static Agent Marketplace 0.1.0-draft reference (adr:modootoday/20261219135600)

### Fixed

- Resolve pre-1.14.0 security, WebMCP, checker, and CLI findings (adr:modootoday/20261220023000)

## [1.13.0] - 2026-12-19

Visual: studio, editorial and terminal starters: filter chips, tags, badges and the brand mark take the preset's corners. studio and editorial marketing and detail pages: the primary action is a text link; product and stage: those actions and form submits are brand-filled; editorial h1 and h2 slightly larger. marketing layouts: the page title is smaller (h1 size) and takes the preset's weight and tracking. wide pages (company home and similar): intro paragraphs wrap at the measure. pricing pages and sections: only the recommended plan's button is filled, and that plan is ringed. the docs blog demo and the blog starter's index show a Subscribe (Atom) link under the list. the conference schedule's cards read "10:00–10:40 · Hall A, Seoul"; the help-center ar footer copyright keeps its order. the components page's Figure section gains a photo that opens larger when selected. at 360 the docs' three-column tables (accessibility keyboard table, blog-news demos, shells) stack into label and value blocks in every language instead of wrapping words mid-word. the company and saas starters' job pages show "Full-time" instead of "full-time". ar and fa pages show `_sass` and the `_config.yml` tab with the underscore first, and the package name in the home lead as code. code blocks, the kitchen-sink tab strip and the components TOC show an edge shade where they scroll; the kitchen-sink figure scales at 360; diff tints run to the scroll end. the components page's Split section and the kitchen-sink split hero start the visual at the top; the kitchen-sink hero title is smaller and stays on one line. every docs header shows "EN" (or the page language) beside the globe and a "/" key in the search box at 1024 and 1440; ar and fa headers at 360 show the search icon button instead of an empty field. docs categories/ loses the sidebar; authors/modootoday/ gains a breadcrumb; nested groups in the Layouts sidebar show chevrons; on posts at 360 the sidebar disclosure reads the section name. one rule above the pager on every docs page with the feedback row; the kitchen-sink Split section has one rule and its dots beside the heading. docs news/ at 1440: the third secondary story spans the column with a wide cover, category sections fill the row, and FEATURED is bold uppercase. every docs header logo is a hexagon without lettering. dark code blocks, titles and copy buttons are #262626; skeleton placeholders are visible on white; hero titles below about 530px are 4px smaller. short docs pages with the sidebar (recipes/figures/ at 1440) lose the blank band above the edit row; long pages are unchanged. ko pages with an embed: the notice reads "선택할 때만 불러와요. 출처:". translation notes load callout styles; split sections stay stacked beside a sidebar or TOC (56rem); Japanese h1 scales down on phones; mobile post sidebars show category or sidebar label; RTL search hint, meta dates, and timeline labels stay ordered; Chinese language codes keep their region; site title keeps one line from 64rem; featured badges match breaking style; offline list aligns start without site-name suffix; accessibility links wrap and print Last updated once; posts print Updated once; ticket prices group digits; phone page-meta stacks without leading dots; home meta rows match section width; stacked table cells align start; hero hyphenation tightens.

1.13.0 closes the post-1.12 design, surface, and search audit. Presets now reach every primary action, `radius-pill` and `radius-mark` tokens, marketing page titles, wide-page reading measure, and pricing plans. New opt-in capabilities cover search and crawler controls (`robots:` directives, the `robots` layout, `modootoday-stubs --last-modified`, `modootoday-check --rich-results`, `indexnow`, and answer-first `summary:` / `sources:`), podcast RSS feeds (`layout: podcast-feed`), an `accessibility` statement layout, synced tab groups (`tabs_sync`), image zoom, a reading progress bar, and `content_visibility`. Responsive tables stack consistently across languages, right-to-left ordering and scroll cues are tightened, header chrome adds language codes and a `/` search hint, and translation notes load callout styles everywhere.

### Added

- New tokens `radius-pill` (default 999px) and `radius-mark` (default .4rem) shape pills, chips, tags, badges, the plan flag, the billing switch and the header brand mark; studio sets them to 0, editorial to 2px and 4px, terminal to 4px and 6px. (adr:modootoday/20261216231716)
- New `layout: podcast-feed` writes a podcast RSS feed (enclosures, `itunes:*`, `podcast:guid`) from episode pages, and the head links `/feed.xml` (RSS or Atom) whenever that page exists unless `modootoday.feed` is `false`. (adr:modootoday/20261217001452)
- JSON-LD states more of what pages say: JobPosting uses the page body as its description and an `address:` map as a PostalAddress, events keep their own time offset (a date written without a time stays a date, in the facts list and the directory too) and take `event_status`, `organizer` and `performers` (an event with only `venue:` uses it as the address), `SoftwareApplication` and pricing pages get Offers (a price may be numeric text), episodes name their PodcastSeries, and author `url` is the on-site author page. (adr:modootoday/20261217001452)
- `modootoday-check` reports a table left as a paragraph of pipes in the built HTML (a table with no blank line before it) and names the fix.
- `modootoday-check --rich-results` warns where JSON-LD misses what Google Search requires for a rich result (job postings, events, breadcrumbs, software, products, profile pages) and notes markup for retired rich results (FAQ, HowTo, Course info, sitelinks search box). (adr:modootoday/20261217004557)
- Front matter `robots:` sets the robots directives search engines document (`noindex` or `index: false`, `nofollow`, `noimageindex`, `notranslate`, `indexifembedded`, `none`, `all`, and the snippet controls `nosnippet`, `max_snippet`, `max_image_preview`, `max_video_preview`, `noarchive`, `unavailable_after`) as one robots meta, and `modootoday-check` reports any other key or value. (adr:modootoday/20261217004808)
- A `robots` layout writes `robots.txt` from front matter with AI crawler presets (`allow-all`, `block-training`, `block-all-ai`), disallowed paths and `Sitemap:` lines; `modootoday-check` warns that it is ignored under a `baseurl`, and the configuration guide gives the custom-domain and user-site routes. (adr:modootoday/20261217005009)
- `modootoday-stubs --last-modified` writes `last_modified_at:` from git into pages, posts and collection documents (preview, `--write`, `--check`), reading front matter as Jekyll does and leaving redirects alone, and the page node's JSON-LD `dateModified` reads it, alongside the visible date, the article dates and the sitemap `lastmod`. (adr:modootoday/20261217005305)
- `llms.txt` and `llms-full.txt` list posts and the documents of collections with `output: true`, and with `plugins: [jekyll-theme-modootoday]` they get Markdown twins too. (adr:modootoday/20261217005550)
- A detail cover whose image.width is below 1152 shows at its natural size instead of being enlarged and cropped. (adr:modootoday/20261217012929)
- The course layout links its first lesson (or start: {label, url}) as a start action above the body. (adr:modootoday/20261217012932)
- Record pages take a call to action (`cta:` or `source:`) and fact links (`<field>_url`) from their record, detail pages show the breadcrumb, and facet chips start with an All chip. (adr:modootoday/20261217012934)
- News front page sections leave out stories already shown above them, and a section with none left is skipped. (adr:modootoday/20261217012937)
- A post category shows its label in the page's language from `_data/categories.yml` (`guides: {ko: 가이드}`) in card kickers, the post footer and the category archive; links keep the category name. (adr:modootoday/20261217024610)
- Front matter `translation_of: true` (or from `defaults:`; the string `"false"` turns it off) prints a translation note that links the page's original in the default language (the page with the same `ref:`, else the same address without the language prefix); every layout prints it once, under the title, after the hero when the title is in one, or first on a page without an h1, and the page's Markdown twin and `llms-full.txt` section carry it as a note alert. The text is `translation.note` in every catalog. (adr:modootoday/20261217024902, adr:modootoday/20261217133252)
- Tab groups with the same group: key switch together on a page; modootoday.tabs_sync also pairs groups with the same tab names (page) and remembers the reader's choice on later pages (true). (adr:modootoday/20261217045130)
- Opt-in image zoom (modootoday.zoom or zoom: in front matter) opens a photo alone in its paragraph or figure larger in a popover, with no script. (adr:modootoday/20261217045530)
- Opt-in reading progress bar (modootoday.reading_progress) along the top of the window, drawn by CSS alone and hidden from screen readers. (adr:modootoday/20261217050041)
- The search box and the search page form use the `<search>` element (browsers older than Chrome 118 and Safari 17 announce no search landmark for it); a site stylesheet that selects `div.mt-search` or `[role=search]` should select `.mt-search` instead. (adr:modootoday/20261217052434)
- Front matter `summary:` prints an answer-first summary under the title of docs and posts and `sources:` a Sources section at the end, both also in the JSON-LD (`abstract`, `citation`), the Markdown twin and `llms-full.txt`, checked by `modootoday-check`. (adr:modootoday/20261217053059)
- An `indexnow` layout writes the IndexNow key file from an empty `<key>.txt` stub, `modootoday-check` validates the key, and the Configuration guide gives a GitHub Actions job that pings IndexNow after deploy. (adr:modootoday/20261217053444)
- An `accessibility` layout prints an accessibility statement (standard and level, conformance status, assessment, known limitations, feedback contacts, formal complaints) from front matter in the page language, checked by `modootoday-check`. (adr:modootoday/20261217054116)
- The header language button shows the current language code next to the globe, the header search shows a "/" shortcut hint from 48rem, and the collapsed search icon stays centred on right-to-left pages. (adr:modootoday/20261217123957)
- With `logo: brand` the header shows the plain brand hexagon below 48px, where the lettering could not be read; `brand-mark` is a new icon name. (adr:modootoday/20261217124000)
- `modootoday-check` warns when a page body opens with the `#` title its layout already prints as the h1, and when a site with `url:` has no sitemap (unless it is a showcase demo, its defaults noindex every page, or it has `sitemap_index.xml` or another `sitemap*.xml`). (adr:modootoday/20261217124001)

### Changed

- The RubyGems page links the documentation site.
- RULES.md renders its component tables and the checker list on the docs site, not as raw pipes.
- The gem description names the five presets and the thirteen starter sites with live demos.
- Opt-in content_visibility lets browsers skip drawing off-screen sections of long doc pages, archives and changelogs until the reader scrolls near them. (adr:modootoday/20261217050330)
- The install guide's minimal configuration now sets `sass: {style: compressed}`, which the theme's size caps assume. (adr:modootoday/20261217090140)
- Localized docs home pages, post translation notes, and re-audit documentation copy are brought into sync.

### Fixed

- The twenty translated docs home pages show the current install pin.
- With a preset, every primary action follows it: marketing page actions, a detail page's call to action and the search button, not only the first CTA link; studio and editorial keep form buttons filled, and editorial h1 and h2 are a step larger (1.05 times). (adr:modootoday/20261216231716)
- Marketing page titles (brand, contact, download, feature, links and pricing layouts) are sized and weighted like every other h1, so they follow the preset; the hero size is kept for heroes. (adr:modootoday/20261216231716) Upgrade: a site that set --mt-hero-title-size to size marketing page titles sets .mt-mk-head h1 in its own stylesheet instead.
- On `layout: wide` pages, paragraphs, quotes and plain lists stop at the reading measure; tables, grids and sections keep the full width. (adr:modootoday/20261216231716)
- Pricing grids (`layout: pricing` and `c: pricing`) show one primary button, on the recommended plan, which also gets a 2px ring in the primary color; the other plans' links are outlined. (adr:modootoday/20261216231716)
- Every layout starts its column at the header logo; the page-actions menu shares the breadcrumb row; title-only heroes keep the page title size; chrome-less pages drop the footer; archive pages leave out doc-only extras; the header nav marks the section of a post or detail page; the header name stays on one line on phones; legal dates no longer wrap. (adr:modootoday/20261216234526)
- Download rows stack as cards on phones, brand swatches fill their box, the pricing note keeps its gap, episode players show the duration, the Subscribe underline covers the label only, directory and search ledes are muted and the search field matches its button.
- Related posts show one divider with aligned card titles, tables that do not scroll show no edge line, and the subscribe field has a visible border.
- Korean, Japanese and Chinese headings use Noto Sans CJK on Linux, so they render at the heading weight.
- On wide pages a paragraph of links before the first section becomes an action row, and text-link presets space its links 1.5rem apart.
- Studio and editorial text-link primary actions keep a 24px tap target.
- The home page prints the site title once in `<title>`, `og:title` and JSON-LD, and `layout: error` pages are `noindex` with no canonical link, `hreflang` or JSON-LD. (adr:modootoday/20261217001452)
- Translated posts link each other with `hreflang` (shared `ref:` or `translation_key:`, else a `-<lang>` file name suffix), and `og:locale` uses the territory form (`ko_KR`) with `og:locale:alternate` for the page's other languages. (adr:modootoday/20261217001452)
- Events directory cards show the start and end times before the place, and the footer copyright line is isolated with `<bdi>` for right-to-left pages.
- The offline page lists cached pages with each bullet next to its link.
- The page meta and feedback rows no longer leave a lone separator dot at the end of a wrapped line.
- The Roman Urdu (ur-Latn) catalog translates the note alert label.
- Chart captions sit directly under the chart instead of below the "Chart data" disclosure.
- The Japanese and Chinese "Was this page helpful?" label ends with a full-width question mark.
- `modootoday-stubs --version` and `modootoday-check --version` print the gem version and the rules version, and the checker help lists the `modootoday.color` and `modootoday.preset` checks and says that other color contrast needs a browser audit.
- Inline code in running text wraps as text instead of moving whole to its own line: at spaces, after hyphens and inside a token longer than the line, with the opening parenthesis kept before it.
- Studio and editorial text-link primary actions sit on the same baseline as the bordered action beside them.
- Post card titles in a grid row line up when one card's meta wraps, a trailing callout no longer widens the gap under a hero, post tags sit apart from the byline and contacts align with the contact form.
- Hero titles break long words with a hyphen in the page's language, and below 30rem each hero action gets its own row on the start edge.
- Below 30rem the previous and next links stack; Chinese paragraphs avoid a one-character last line; a post card in another language than its list tags its title and excerpt with that language.
- A page with `lang: all` now prints the site language in `<html lang>`, `og:locale`, hreflang and JSON-LD instead of "all".
- Tag badges on posts and directory items escape the tag name, so a tag with `<` or `&` no longer breaks the page.
- A page with `lang: all` that shares `ref:` with other pages no longer prints hreflang links for them or sends the language switcher to them.
- `modootoday-check` no longer reports a site's own layouts as missing when `_config.yml` sets `layouts_dir`.
- In a narrow hero with the studio or editorial preset, the text-link action takes the same row height as the button below it. (adr:modootoday/20261216231716)
- A job's salary in the facts list groups its digits in threes from five digits up, both ends of a range alike ("9 500–12 000 USD / year"), shows a lone maximum as "Up to 70 000 USD" and a lone minimum as "From 50 000 USD", and keeps "/ year" on the same line. (adr:modootoday/20261217112940)
- Below 40rem a body table of three or more columns always stacks into labelled blocks, the same in every language, and no table breaks words mid-word to fit. (adr:modootoday/20261217122705)
- A job page's `employment:` prints as a label in the page's language (Full-time, 정규직, 正社員 ...) instead of the raw value; it also takes `contract` and `internship` and a list of values, which the JSON-LD writes as Google's employmentType values (`CONTRACTOR`, `INTERN`, or an array) and `modootoday-check` accepts. (adr:modootoday/20261217144330)
- On right-to-left pages inline code, keys and tab labels such as `_config.yml` keep their left-to-right order.
- Code blocks, figure scroll regions, the tab strip and the sticky table of contents shade the side with more to scroll, body SVG illustrations scale to the column, and diff line tints reach the end of long lines. (adr:modootoday/20261217123955)
- A `c: split` section and a split hero go side by side once the section itself is 56rem wide (from a 48rem viewport in browsers without container queries), align both columns to the top, and scale a split hero's title with the section, up to the `hero-title-size` hook. (adr:modootoday/20261217123956)
- Author pages show a breadcrumb and category and tag archives drop the doc sidebar, so blog, author and archive pages share one chrome; the narrow-screen sidebar names the page's section, and nested sidebar groups use the same chevron. (adr:modootoday/20261217123958)
- Docs pages with the feedback row and split sections draw one rule instead of two, text after a card grid keeps its distance, and section decor sits beside the heading.
- The news front page gives large titles a proportional line height, fills its grids without empty slots, and styles the Featured badge like Breaking.
- Loading skeletons are visible in both schemes, dark code blocks are one grey step lighter than the page, and the hero title floor is 2.25rem on phones. (adr:modootoday/20261217124002)
- On docs pages the edit, feedback and pager rows follow the article directly instead of waiting below a taller sidebar. (adr:modootoday/20261217133252)
- The / search shortcut no longer fires while typing in a field inside a web component's open shadow root, during IME composition, or when another script handled the key.
- Below 40rem, table stacking counts spanned columns and judges a table in a closed `<details>` once it opens. (adr:modootoday/20261217122705)
- A stacked table labels each cell with the header above its column when a header or a cell spans several columns. (adr:modootoday/20261217122705)
- The Korean notice on a click-to-load embed uses the polite 해요체 of the rest of the interface.
- `modootoday-stubs --check` no longer reports a stub or stamped page with non-ASCII text as out of date right after `--write`. (adr:modootoday/20261217005305)
- Resolve re-audit layout, RTL, badge, and translation-note defects across sheets, templates, and offline titles. (adr:modootoday/20261217123956)
- `modootoday-check` warns on `noindex` pages listed in `sitemap.xml`, and `modootoday-stubs` matches PWA stubs by shape so reference pages receive `last_modified_at` stamps.

## [1.12.0] - 2026-12-16

Visual: the docs Charts page is taller in every width and scheme, from the paragraph on charts following the accent, and the other docs pages show no difference; the eleven starter demos that now set a preset take that preset's look on every page shot, and the help-center and course demos show no difference.

1.12.0 puts the five presets to work: eleven of the thirteen starters now set one, and the Customize guide opens with a Presets section that compares them and links the demos that use each. The studio, editorial, product and stage presets now style the first action on home pages and minimal shells, where the base primary button used to win. With an accent color set, charts take their series colors from it, and the checker warns when the first series falls below 3:1 on the page. The core sheet's size cap is measured again at 5,120 bytes gzip. Code line marks and script-free tabs stay out of 1.x, as an ADR records.

### Added

- With modootoday.color.accent set, charts draw series 1 in the primary color and series 8 in the muted text color, and the default color nearest the accent leaves series 2 to 7; the chart module reads every series, grid and text hook back as #rrggbb, so color-mix() values work and area fills stay translucent; modootoday-check warns when accent_foreground leaves series 1 below 3:1 on the page (adr:modootoday/20261216135932)

### Changed

- The Customize guide opens with a Presets section: what each of the five presets changes and the starter demos that use it
- The core sheet's gzip cap is measured again after 1.11.0 (4,551 bytes plus 10%, rounded up to 128): 5,120 bytes, with nothing moved out of core (adr:modootoday/20261216141644)

### Fixed

- The studio, editorial, product and stage presets now style the first action on home pages and minimal shells too, where the base primary button used to win

## [1.11.0] - 2026-12-16

Visual: the docs Configuration page is taller in every width and scheme, from the new rows for color, embed_consent, preset and view_transitions; the other docs pages and the thirteen starter demos show no difference.

1.11.0 adds five presets, studio, editorial, product, terminal and stage, each one extra stylesheet a site picks with `modootoday.preset`. A site can also set its color from three inputs, and every site follows the reader's more-contrast setting. The focus ring is one outline set by three custom properties. Pages crossfade with a cross-document view transition. Details and FAQ items can keep only one item open without a script. Embeds can wait behind a link until the reader selects them.

### Added

- A site sets its color with `modootoday.color` (accent, neutral, contrast), and every site follows the reader's more-contrast setting
- The focus ring reads --mt-focus-color, --mt-focus-width and --mt-focus-offset, and widens to 3px in the more-contrast scheme
- Pages crossfade with a cross-document view transition, the header and the doc sidebar held in place; readers who ask for less motion get none, and `modootoday.view_transitions: false` turns it off
- `c: details` and `c: faq` take `exclusive: true`, which keeps one item open without a script, and their panels ease open where the browser can animate to an automatic height
- `modootoday.embed_consent: true` shows each embed as a link naming the other site, and the frame loads only when the reader selects it
- `modootoday.preset: studio` gives a site square corners, larger lighter headings, a narrower measure and a text-link primary button, from one extra stylesheet
- `modootoday.preset` also takes editorial (serif headings, paper background), product (brand-filled button, heavier headings) and terminal (monospace headings); studio gets a larger hero title that the site's hook still overrides
- `modootoday.preset: stage` starts the site dark (unless `color_scheme` is set), with heavy uppercase headings and a brand-filled primary button

## [1.10.0] - 2026-12-15

Visual: every blog demo page is one footer line shorter and its main navigation one link shorter, because the news page moved to the new newsroom starter; the docs site and the other starter demos with a 1.9.0 baseline show no difference. The eight new starter demos have no baseline.

1.10.0 publishes the last eight starters, portfolio, company, oss, course, newsroom, conference, podcast and marketplace, so all thirteen planned starters now run as their own template repositories with a live demo. Sixteen more demos move from the docs site into those demos, where each one runs on a real site; their docs pages become reference pages that link the live demo, or redirects to it. The interface catalogs of all 23 languages name the new starters in the demo showcase. The checker finds code spans in one pass, an episode's kicker shows its season number, and the starter Theme update workflow no longer fails on a release.

### Added

- Four more demos move into the new portfolio starter (adr:modootoday/20261214184105)
- Eight more demos move into the new company, oss, course and newsroom starters (adr:modootoday/20261214213631)
- The last three layout demos move into the new conference and podcast starters (adr:modootoday/20261214230412)
- The filter demo moves into the new marketplace starter (adr:modootoday/20261215002214)

### Changed

- Code spans are found in one pass over a line's backtick runs

### Fixed

- The starter Theme update workflow no longer fails on a release, which changed the Pages workflow it may not write
- An episode's kicker reads Season 1, not Season [n] 1

## [1.9.0] - 2026-12-11

Visual: a reference signature longer than its block starts below the copy button; on the docs site the moved layout demos are reference pages with a preview and a live demo link, the docs reference and API pages and the starter demos show their new pages, and each footer column lists the new links.

1.9.0 publishes two more starters, saas and help-center, and moves 21 more demos from the docs site into the starter demos, where each one runs on a real site; their docs pages become reference pages that link the live demo, or redirects to it. The interface catalogs of all 23 languages name both new starters in the demo showcase. Two layout fixes ship with it: a table whose cells hold screen-reader text no longer widens a narrow page, and a long reference signature starts below its copy button. The starter Theme update workflow can push its commit again.

### Added

- Ten more demos move into the new saas and help-center starters (adr:modootoday/20261211112443)

### Changed

- Eleven more demos move into the docs, blog and landing starters (adr:modootoday/20261211025146)

### Fixed

- The Theme update workflow can push its commit
- Theme update reads the latest release with the repository token
- A table with screen-reader text in its cells no longer widens a narrow page
- The copy button no longer covers a long reference signature

## [1.8.2] - 2026-12-10

Visual: none; no layout, include, Sass or script changed since 1.8.1.

1.8.2 repairs the published starters and their tooling; the theme's own output is unchanged. Each starter's daily Theme update workflow had stopped starting when the Pages workflow gained its release rebuild job, because the call did not grant `actions: write`, so the starters stayed on 1.6.0; the call now grants it and a test checks the grant. The starters' github-pages Gemfile pins nokogiri 1.19.7, outside the advisories of 1.16.7, while the theme's CI keeps the version GitHub Pages runs (adr:modootoday/20261210222333). The Jekyll 4 Gemfile names bigdecimal, which Liquid 4.0.4 needs and Ruby 3.4 no longer ships as a default gem.

### Fixed

- The Jekyll 4 Gemfile names bigdecimal, so sites on Ruby 3.4 load Liquid
- The Theme update workflow starts again
- Starter Gemfiles pin nokogiri 1.19.7 (adr:modootoday/20261210222333)

## [1.8.1] - 2026-11-30

Visual: the mobile header unfocused search button collapses cleanly to a square icon button with a centered magnifying glass; dense horizontal Chart.js figures (`> 8` rows) grow via CSP-strict `data-mt-size` tiers (`md`/`lg`/`xl`) without dropping Y-axis labels; inline `<code>` inside primary `.mt-actions` CTA buttons keeps WCAG AA contrast; all starter demos otherwise remain unchanged.

1.8.1 fixes four UX defects discovered in production site audits: horizontal Chart.js figures with many rows now expand via CSP-strict `data-mt-size` classes (`24rem`/`34rem`/`44rem`) and disable Y-axis label `autoSkip` so every row label stays visible; `/search/?q=<term>` URL queries hydrate the search input and render live `/search.json` results inside `.mt-search-page-results` while preserving the no-JS fallback; mobile `< 48rem` unfocused `.mt-search` inputs remove excess horizontal padding and center `.mt-icon`; and `.mt-actions > a code` inherits readable pill contrast on primary CTA surfaces.

### Fixed

- Scale dense horizontal charts, hydrate ?q= search, polish mobile

## [1.8.0] - 2026-11-30

Visual: the only intended visual difference from 1.7.1 is the Configuration guide table, which adds the `llms` row, and the Agents guide copy; all starter demos (blog, docs, landing) and theme stylesheets are unchanged.

1.8.0 hardens machine-readable agent outputs and adds three backward-compatible Liquid-only capabilities: `llms.txt` checks for an existing Markdown twin before linking (falling back to the canonical HTML URL) and `modootoday-check --twins` verifies every same-site link in `llms.txt`; `/search.json` omits error, redirect, twin, llms, and feed layouts; `llms-full.txt` emits a top-level H1, description, and `Source:` delimiters; relative directory links ending in `/` rewrite cleanly in Markdown outputs; YAML `{c: chart}` datasets serialize as GFM tables; `modootoday.llms` adds opt-in `group_by: nav` ordering and `## Optional` links; and `modootoday-check --links` accepts the HTML-standard `#top` anchor.

### Added

- Guard llms.txt twin URLs against 404s (verified by modootoday-check --twins), rewrite relative directory links in Markdown outputs, serialize YAML charts as Markdown tables, and add modootoday.llms (group_by: nav and optional: links). (adr:modootoday/20261130030201)

### Fixed

- Exclude utility layouts from /search.json, emit an H1 heading and Source delimiters in llms-full.txt, and accept the HTML-standard #top fragment in modootoday-check --links.

## [1.7.1] - 2026-11-16

Visual: the intended differences from 1.7.0 are the Components page and the kitchen sinks, whose components now run A-Z by English title inside each group, with the card sections named Cards and Cards in 3 or 4 columns and the example headings renamed so the Install section keeps its anchor; the Configuration page, whose key table marks the keys 1.7 added with a bold 1.7 under a legend above it and gains a github: map example; the Installable site recipe's longer Updates steps; the Install guide's Try the next release section and Jekyll 4 plugin line; the new Translate your site guide; and the home page's sentence about Markdown twins. The blog and landing demos do not change.

1.7.1 makes the documentation read on GitHub as well as on the site: relative links name the Markdown file, Jekyll 4 sites turn them into page URLs with jekyll-relative-links, and the Markdown twins and llms-full.txt point their links at the site. `modootoday-check` fails `--links` without nokogiri, names the plugin when a `.md` link is left in the HTML, reads overlay configs with `--config`, and stops scanning other build folders; the release banner drops a tag's leading v, footnote references carry their role on the link, and the Components page lists its components A-Z by English title.

### Added

- Modootoday-check warns when banner release: latest is set and the built site has no release banner (no release data in the build) (audit:modootoday/20261113044135)
- Markdown twins and llms-full.txt point links that name a source file (upgrade.md#x, ../b.ko.md, images) at their targets' site URLs, so they resolve from the twin's URL; modootoday-check --twins fails a rewritten link that reaches no file (adr:modootoday/20261114115001)
- Modootoday-check --links names the jekyll-relative-links plugin for a relative .md link left in the built HTML, --config=FILE,... reads overlay config files like jekyll build --config, and a missing release banner prints one warning instead of two (audit:modootoday/20261114090416)

### Changed

- List components A-Z by English title inside each purpose group, in every language (adr:modootoday/20261114090712)
- The docs say how to try the main branch, which keys 1.7 added, how hreflang needs url:, and how to see the update notice locally (audit:modootoday/20261114090416)
- The Install guide's Jekyll 4 Gemfile adds jekyll-relative-links, so links that name a Markdown file become page URLs as on GitHub Pages (audit:modootoday/20261114090416)

### Fixed

- Modootoday-check --links fails with an error that says to add gem "nokogiri" when nokogiri is missing, instead of warning and passing (audit:modootoday/20261113044135, adr:modootoday/20261111231457)
- Modootoday-check --i18n-pages no longer asks for source_rev on the offline pages that modootoday-stubs --pwa writes (audit:modootoday/20261114090416)
- Modootoday-check names github: {latest_release: {tag_name, html_url}} as the stand-in for banner: {release: latest}, and warns when a github: map lacks it (audit:modootoday/20261114090416)
- The modootoday-check --links error without nokogiri says gem install nokogiri only for a checker run without Bundler (audit:modootoday/20261114090416)
- Modootoday-check no longer reads the SITE folder or other underscore folders such as _site_ko as source pages (audit:modootoday/20261114090416)
- The release banner drops a leading v of the tag, so v1.2.0 reads 1.2.0 is out. (adr:modootoday/20261112112607, audit:modootoday/20261114090416)
- Footnote references carry role="doc-noteref" on their link instead of sup on GitHub Pages, and the On this page column scrolls back to its start at the top of the page. (adr:modootoday/20261110172642)
- The Korean release banner no longer shows the 이(가) particle placeholder. (audit:modootoday/20261114090416)

## [1.7.0] - 2026-11-13

Visual: the intended differences are the order of the Components page and the kitchen sinks, with a heading above each component group, and the recipes sidebar, where Math and diagrams, Charts and Widgets sit in a new Figures and widgets group. The docs cleanup adds the release list on the Changelog page, the rewritten Roadmap, a Requirements section at the top of the Install guide, a Layouts table on the Public API page, the new Command line page, the short sample lines and renamed headings of the kitchen sinks, the twins comparison at the top of the AI agents guide, and the new rows of the Configuration table; the map table moving from Brand tokens to Customize, the loader sections moving from Math and diagrams to the new Diagram and math loaders page, the showcase section moving from Configuration to the new Starter demo showcase page, and "color" for "colour" in the English pages; Tags and Categories leave the Reference sidebar, and the Layouts sidebar puts Docs extras after Blog and news. The Event demo's facts list gains a Price row that reads Free, and its last paragraph explains the tickets: map. The recipes sidebar lists the new Installable site recipe after Generated pages, the Configuration table gains a pwa row, and the CSP recipe ends with a web app manifest paragraph. The Installable site recipe gains the stub file table and the Offline reading, Caches, versions and shared origins, and Turn it off sections; the Performance table gains a pwa/register.js row. The Installable site recipe gains an Updates section; the Accessibility keyboard table gains the Esc row for the update notice; the Performance table gains the update notice row. The Components page and the kitchen sinks gain an Install section after the buttons (its text and the install hint; the button stays hidden while the docs site has the PWA off), the Installable site recipe gains an Installing section with a browser table, the Public API component table gains an Install row, and the Accessibility page gains a paragraph on the Install button. The Installable site recipe gains a Shortcuts and screenshots section and a manifest table row, and the Configuration table's pwa row names the two keys. Every docs page gains a manifest link and the register module, which draw nothing; new pages offline/ in en, ko and ja; the strict CSP demo gains an Install section (hint shown, button hidden). New page recipes/updates/ in en, ko and ja; the recipes sidebar and index gain it; one sentence at the end of the Installable site recipe's Updates section. The Performance guide gains a paragraph on the first frame and the Public API page shell row names body.mt-body-sidebar. Docs headings show a link icon at their end on hover and focus, always at 360 and 390 px; the kitchen sink and components pages gain a Heading anchors section. The Math and diagrams recipe draws its flowchart at least 48rem wide (it scrolls sideways at 360 and 390 px); its ko and ja pages and the ko and ja kitchen sinks show the flowchart with translated labels. The docs blog indexes, author pages and their ko and ja versions show a Subscribe (Atom) link under the intro or the author card. Every docs page with chrome gains a feedback row under the page footer line. The reference changelog and the changelog demo, in en, ko and ja, gain a Subscribe link and a GitHub releases link.

1.7.0 makes a site installable and readable offline (`modootoday.pwa`), with an update notice, an offline notice and an Install section, and adds the ways readers follow a site: Atom feeds for blogs, authors, archives and changelogs, GitHub release links and a release banner. Docs pages can show heading anchors, an On this page list that marks the section being read, an Edit this page link built from the repository, a feedback row and a print stylesheet; Open Graph images gain alt text and size, `modootoday-check --links` finds broken same-site links, and the documentation is reorganized by topic.

### Added

- Publish docs, blog and landing as gitlinks and move wave 1
- List components in seven purpose groups, A-Z by id inside each
- Group the figure recipes under recipes/figures and keep their old URLs
- Published starters update themselves to each theme release: their Theme update workflow re-renders the starter and deploys its demo, with no token beyond the repository's own. (adr:modootoday/20261109225836)
- Event ticket prices: an event's `tickets:` also takes `{url, price, currency}` (`price` a number of 0 or more, `currency` an ISO 4217 code, both or neither). The facts list shows a Price row (Free for 0; new labels `layouts.price` and `layouts.free` in all 23 catalogs) and the event's JSON-LD offer gets `price` and `priceCurrency`, so an event needs no `schema.offers` to pass the nested-object check. `modootoday-check` reports a map of the wrong shape and warns when an event's offer will have no price and the page sets no `schema.offers`, naming the map. The string form is unchanged and builds the same bytes. (adr:modootoday/20261105122027) Upgrade: an event that gives `tickets:` as a URL gets a `modootoday-check` warning; write `tickets: {url, price, currency}` (or keep your own `schema.offers`) to give its offer a price.
- Installable sites: `modootoday.pwa` (off by default; `enabled`, `name`, `short_name`, `description`, `display`, `start_url`, `icons`, `background_color`) links a web app manifest built from what the site already sets: the title and description, the default language and its direction, `modootoday.theme_color`, the `baseurl` as the scope, and the brand mark or your own PNG icons. `modootoday-stubs --pwa` writes the one entry file, `manifest.webmanifest`, which renders the include `modootoday/pwa/manifest.json`; it is never pruned and never overwrites a site file. The gem adds `assets/modootoday/icon-192.png`, `icon-512.png` and `icon-maskable-512.png`. Chromium can install the site without a service worker. `modootoday-check` checks the keys and icons (a 192 and a 512 icon required, a maskable one and a short name of up to 12 characters recommended), the stub, the built manifest's fields and scope, each icon's PNG size, and the manifest link on every page. Sites without the key build the same HTML. (adr:modootoday/20261105130236)
- Offline reading: with `modootoday.pwa.enabled: true` a service worker keeps the theme files and the pages a reader visited (at most 50, plus 60 images and fonts) for reading offline. `modootoday-stubs --pwa` also writes `sw.js` and the offline pages (`offline.md`, and `offline.<lang>.md` for each `full_languages` entry; layout `pages/offline`). Pages are fetched from the network first and fall back to the kept copy, then to the offline page of their language; caches are named per site path (`mt:<baseurl>/:…`) and replaced on each deploy; `pwa.precache` and front matter `pwa: precache` add pages to keep. `enabled: kill` ships a worker that deletes the caches and removes itself, and `false` with `sw.js` still in place does the same. `modootoday-check` checks the worker, the offline pages and the precache list. Sites without the key build the same HTML. (adr:modootoday/20261110133153)
- When a deploy changes the theme's files, an installable site shows a notice with Reload and Later (the page never reloads by itself, and the notice never takes focus); a deploy that changes only pages takes effect without a notice. An open window checks for a new version when it is shown again after an hour. (adr:modootoday/20261110165219)
- An installable site shows a short notice when the browser loses the network, saying the pages the reader visited still open; it closes when the network is back. (adr:modootoday/20261110165219)
- The On this page list marks the section you are reading. (adr:modootoday/20261110172642)
- A `c: install` section shows an Install button when the browser offers to install the site (it never prompts by itself), with a hint for browsers that install from their own menu or share sheet; it hides in the installed app. (adr:modootoday/20261111002136)
- The web app manifest takes `modootoday.pwa.shortcuts` (the app icon's menu) and `modootoday.pwa.screenshots` (pictures for the install dialog), both off until listed; `modootoday-check` checks their pages, files and sizes. (adr:modootoday/20261111002632)
- Starter sites rebuild when a release is published, so release data from site.github is current; a weekly rebuild can be turned on in their pages.yml. (adr:modootoday/20261111011655)
- Heading anchor links: with `modootoday.heading_anchors: true` each `##` and `###` heading of a doc or post ends with a link to itself, shown on hover and focus and always on touch screens; no script. (adr:modootoday/20261111115521, adr:modootoday/20261109141321)
- Diagrams: a `diagrams:` entry takes `min_width` (24, 32, 40 or 48 rem), below which the figure scrolls sideways instead of shrinking; a translated page can list its own SVG pair drawn from a fence in its language. (adr:modootoday/20261111192610, adr:modootoday/20261109141321)
- `modootoday-check --links` reports same-site links to missing pages and `#` links to missing anchors in the built site. (adr:modootoday/20261111231457, adr:modootoday/20261109141321)
- Blog, author and archive pages link their Atom feed in the head and with a Subscribe link (front matter `feed:`); `layout: feed` takes `author:`. (adr:modootoday/20261112001116, adr:modootoday/20261109141321)
- `edit_url: auto` builds the Edit this page link from the repository GitHub Pages builds the site from; `build_link: true` links the commit the site was built from. (adr:modootoday/20261112023954, adr:modootoday/20261109141321)
- Page footers can link Report an issue, a two-link Was this page helpful?, and Discuss, each a prefilled GitHub URL (`modootoday.feedback`); no script and no request until a reader clicks. (adr:modootoday/20261112032809, adr:modootoday/20261109141321)
- `layout: feed` with `feed_source:` publishes a changelog as Atom, one entry per release; `releases_feed:` links GitHub's releases.atom from changelog and download pages. (adr:modootoday/20261112085718, adr:modootoday/20261109141321)
- `banner: {release: latest}` announces the repository's latest release, read when the site is built. (adr:modootoday/20261112112607, adr:modootoday/20261109141321)
- Open Graph adds the image's alt text and size, and falls back to the hero image or poster before `og_image`. (adr:modootoday/20261112132133, adr:modootoday/20261109141321)
- `modootoday.print: true` adds a print stylesheet (loaded for printing only) that hides the site chrome, the update notice and the install section, and prints link addresses. (adr:modootoday/20261112153723, adr:modootoday/20261109141321)

### Changed

- A public AGENTS.md for coding agents, imported by CLAUDE.md, with a drift test
- Generate the Changelog page, rewrite the Roadmap and list every layout in the Public API
- One page per topic, a Command line page and every config key registered
- One canonical page for the token bridge, the loaders and the showcase, and an English glossary lint
- Relative links, unique nav orders, explicit twins and current-behavior wording
- Merge the six site-type recipes into one Site types recipe
- One layout-doc pattern, keys in the group index and a demo per layout
- List install, configuration and upgrade first, topic guides after
- Publish RULES.md as the generated Markdown rules page
- Add README.ja.md and cover it in the README checks
- Callout rules, one glossary line per alert type and a lint
- Rewrite 174 page descriptions to 70-160 characters in every language
- Reorder front matter keys with script/docs-key-order and make R3 block
- For contributors: the CHANGELOG is generated from commit messages by git-cliff (cliff.toml), with the footers Changelog, Refs, Visual and Migration; script/commit-check checks them, bundle exec rake fix runs every generator, and script/release-prep and script/release-status make a release one command. (adr:modootoday/20261109225758, adr:modootoday/20261109225836)
- KaTeX 0.19.1 renders static math, and the loader recipe's CDN example names it. (adr:modootoday/20261105101229)
- The documentation site can be installed and read offline: it turns modootoday.pwa on. (adr:modootoday/20261111011654)
- A recipe, Tell readers about updates, covers feeds, GitHub release notifications, an email form and the app's update notice, why the theme ships no push, and rebuilding a site when a release is published. (adr:modootoday/20261111011655, adr:modootoday/20261109141321)
- The Korean and Japanese Changelog pages of the docs link the English release list instead of repeating it. (adr:modootoday/20261109204422)

### Fixed

- Each demo states its own url and baseurl; the four remaining layout previews
- The starter demo audit gives its page lists the shape the type budgets read
- Print badge prefixes as names on the generated Command line and Changelog pages
- Offline reading keeps the pages a reader visited across deploys that keep the theme files: the pages cache is now named by the theme files' version (`mt:<baseurl>/:pages:<version>`) and is replaced only with them; navigations to Markdown twins, `llms.txt`, feeds and the sitemap always go to the network. (adr:modootoday/20261110133153)
- The offline module loads only on the offline page, not on a page that names its attribute (adr:modootoday/20261110133153)
- The header is complete in the first frame when the theme's stylesheets are cached and the page arrives slowly (Chromium; doc pages with a sidebar also have their width from the first frame in every browser). A new body class, mt-body-sidebar, marks pages with the doc sidebar; a site that overrides _layouts/default.html keeps the wide doc shell as before and can print the class to get it in the first frame too. (adr:modootoday/20261111044513)
- `modootoday-check` no longer warns that `modootoday.feed: true` needs jekyll-feed when a page with `layout: feed` writes `/feed.xml`; the warning now names both ways to write the feed. (audit:modootoday/20261113044135)

## [1.6.0] - 2026-11-09

Visual: the intended differences from 1.5.0 are the new Charts and Widgets recipes, the chart, static diagram and static math figures on the recipe, components and kitchen-sink pages, the short dashed strokes that replace boxes as line and area chart legend keys, the line and dots of a timeline written as a list, the widget example on the Components page whose element fills only its result box, the admission price on the Event demo, the names of scroll regions, and figure scrollers that stop being tab stops when their content fits; core pages are otherwise unchanged.

### Added

- Static diagrams (adr:modootoday/20261105075445): front matter `diagrams: [{name, alt, caption, width, height}]` replaces the n-th ```` ```mermaid ```` fence with a committed light and dark SVG pair (`<modootoday.diagrams.dir><name>.svg` and `.dark.svg`) that follows the theme toggle, keeps the fence in a `details` element (`modootoday.diagrams.source: none` drops it), and works under `style-src 'self'` with no script. `modootoday-check` checks the number of fences against the entries, `alt` and the files, and proposes `width` and `height` from the SVG's `viewBox`. The Mermaid loader skips such pages. New interface label `diagram.source` in every catalog; component name `diagram`. The figure sheet grows by 79 bytes gzip (792 of its 896 cap). New Sass partials start at their 2.0 path (adr:modootoday/20261105075436).
- Fresh diagrams (adr:modootoday/20261105092848): `modootoday-check` reports a diagram SVG whose `data-mt-src` no longer matches its fence ("stale diagram"); an SVG without the attribute is not compared. `modootoday-check SRC --diagrams` prints the diagrams whose SVG is missing or stale as JSON (`page`, `name`, `line`, `fence`, `digest`, `files`, `reason`), needs no build and exits 1 when the list is not empty, for a pre-commit hook. In the repository, `script/figures/diagrams.mjs` renders that list with a pinned Mermaid (11.17.2, by URL and integrity) in Playwright's Chromium, a remote browser (`--cdp`) or the new Figures workflow, which fails on a stale SVG in `docs/` and can commit the renders; neither is in the gem. The Math and diagrams recipe (en, ko, ja) has a "Keep diagrams fresh" section, and CONTRIBUTING a "Rendering figures" one.
- Static math (adr:modootoday/20261105101229): `modootoday.math.mode: static` replaces the n-th ```` ```math ```` fence or `$$` block with the MathML of the n-th entry of `_data/math/<key>.yml` (`{src, html}`; `<key>` is the English source path with `/` as `--`, shared by translations, or front matter `math_key:`), so math needs no script, stylesheet or font and passes `style-src 'self'`. Each formula is a `figure.mt-figure.mt-math` around a focusable `div.mt-figure-scroll` region named by the new label `math.label` ("Formula [n]", in all 23 catalogs) and reuses the figure sheet's scroll rules plus one padding rule (15 bytes gzip, 831 of the unchanged 896 cap; the core sheet is unchanged). `modootoday-check` reports missing files, counts and entries rendered from other TeX ("stale math"), and inline math in static mode; `modootoday-check SRC --math` lists the files to write as JSON for a pre-commit hook, and the repository's `script/figures/math.mjs` writes them with KaTeX 0.19.0 in Node (not in the gem). KaTeX HTML output stays possible: the stylesheet is then linked only on pages that hold it, and the CSP needs `style-src 'unsafe-inline'`. `math.base: /assets/vendor/katex/` derives `src`, `css` and `auto_render_src` for the client loader. The docs site uses static math on the Math and diagrams recipe (en, ko, ja), which no longer claims that KaTeX's HTML passes a strict `style-src`.
- Charts from Markdown tables (adr:modootoday/20261105075724): with `modootoday.chart: {enabled: true}`, a paragraph holding only `` `chart:<type>` `` (`bar`, `line`, `area`, `pie` or `doughnut`, then `stacked` or `horizontal`) right before a table, or a `c: chart` section with its own table or `data: <name>` from `_data/charts/<name>.yml` (`{label, labels, series: [{name, values}]}`, written out as a table), renders `figure.mt-chart` around the table, with an emphasis-only paragraph as its caption. The table stays the figure's text, so readers without JavaScript, screen readers, github.com and Markdown twins get the numbers. Colours are the `--mt-chart-1` to `--mt-chart-8`, `--mt-chart-grid` and `--mt-chart-text` hooks, read with a default per scheme (every series at least 3:1 on the page background) in the new `chart` sheet (`data/chart.css`, linked only by pages with a chart; the core sheet is unchanged). `modootoday-check` checks types and options, the table after a `chart:` line, section data files, number cells and an unconverted `chart:` paragraph in the build; the label `chart.data` is in all 23 catalogs. Without the setting a `chart:` code span stays a code span. The Charts recipe (en, ko, ja), the components page and the kitchen sinks show both forms.
- Charts are drawn by the site's Chart.js (adr:modootoday/20261105093428): `modootoday.chart.src` names Chart.js 4, a version-pinned https URL with `integrity` or a site path (the theme still bundles no renderer), and pages with a chart load it and then the new `data/chart.js` module (with `data/chart-table.js` and `theme/current.js` preloaded), only when charts are on and the page does not set `chart: false`. The module draws a `canvas` with `role="img"` named by the caption, folds the table into a `details` labelled `chart.data`, takes its colours from the `--mt-chart-*` hooks, redraws with the other scheme's colours on the theme toggle or a system change without a reload, draws without animation under reduced motion, gives line series dash patterns, and leaves the table as it is under forced colours or without Chart.js. It works under the strict CSP (Chart.js sizes the canvas through the CSSOM). `data/chart.js` is 1,423 bytes gzip (cap 1,664) and `data/chart-table.js` 440 (cap 512); the chart sheet grows from 516 to 634 bytes gzip (cap 640 to 768). `modootoday-check` checks `chart.src` and `integrity` with the Mermaid and KaTeX rules. The docs site self-hosts Chart.js 4.5.1 (MIT) and draws the recipe and kitchen-sink charts; the docs QA gains a chart page type (left out of the page targets, as Chart.js is about 70 KB gzip), a CSP, contrast and feature check of the charts page, and the page in the visual and Lighthouse lists.
- Widgets (adr:modootoday/20261105105733): a `c: widget` section (params `widget`, `props`) or a paragraph holding only `` `widget:<element>` `` (props from front matter `widget_props`) places a site custom element registered with `element:` in `modootoday.scripts`, with its props as JSON in `data-props` and a light-DOM fallback (`div.mt-widget-fallback`: the section text, or the new `widget.fallback` sentence, in all 23 catalogs) that the new `widget` sheet (`media/widget.css`, 149 bytes gzip, cap 256) hides once the element is defined, with no `<noscript>`. The entry's module and sheet load only on pages that contain the element. The theme ships no widget code. `modootoday-check` reports an unregistered element, props that are not plain values, a section without a lead paragraph, an `element` with the theme's `mt-` prefix and an element named by two entries. A `widget:` line for an unregistered element stays a code span. The Widgets recipe (en, ko, ja) with a demo `x-counter` element, the components page and the kitchen sinks show both forms; the docs QA checks fallbacks, chart tables and diagram images with JavaScript off.
- Starter demo showcase (adr:modootoday/20261104170401, adr:modootoday/20261105122632): `modootoday.showcase: {enabled, style, starter, docs_url, use_url}`, set in a demo-only config file (`_config.demo.yml`), draws a 44 px bar above the header (or, with `style: pill`, a floating pill at the bottom centre) in the page's inverted colours, naming the theme and the starter and linking to the documentation and the template in a new window. It is a named region right after the skip link; the sticky header, anchor offset and sticky sidebar move down by the bar, which scrolls away in windows under 30rem tall, and the pill pads the page bottom. The hide button keeps it off for the visit in that tab: a pre-paint line (inline, or in `theme-init.js` with `csp: strict`) sets `html[data-mt-showcase=off]` before the next page paints, so nothing shifts. Every page of such a build carries `<meta name="robots" content="noindex">`. The `chrome/showcase.css` sheet (919 B gzip, cap 1,024) and `chrome/showcase.js` module (326 B, cap 384) load only when it is on; the core sheet is unchanged and a site without the key builds the same HTML. Labels `showcase.*` are in all 23 catalogs; `modootoday-check` validates the key in `_config.yml` and `_config.demo.yml`, warns when `_config.yml` itself turns it on, and, in a build that shows the showcase, warns about pages without the noindex tag (a site made from a starter keeps `_config.demo.yml` but builds without it).

### Changed

- Rendered starters (`rake starters:render`) also hold `_config.demo.yml`, the showcase settings of the starter's live demo, and their Pages workflow merges it into `_config.yml` for the build only when `github.repository` is the starter's own repository, so a fork or a repository created from the template builds as before (adr:modootoday/20261104170556, adr:modootoday/20261104171142). Each README names the live demo address. For contributors: `example/starters.yml` gains `demo.docs_url` and, per starter, `description`, `showcase: {style}` and `qa:` pages; `rake starters:demo` builds a demo as it deploys, `rake starters:repos` prints each repository's description, website and topics, and the Starters workflow runs the showcase audit on every demo build.

- `modootoday-check` now checks typed objects nested in JSON-LD and reports problems as warnings (errors in 2.0) (adr:modootoday/20261103053804, adr:modootoday/20261105112439). A single object under a property (`offers`, `organizer`, `acceptedAnswer`) was skipped before; it now gets the rules of its `@type` (required properties, vocabulary, absolute URLs, ISO 8601 dates), and each finding ends in "(a warning in a nested object, an error in the next major version)"; a finding under `offers` first names the front matter that fixes it, `schema: {offers: {type: Offer, price: ..., priceCurrency: ...}}`, since `tickets:` alone gives only its url. Objects in arrays and top-level nodes keep their errors, a nested object without `@type` is not asked for one, and an empty answer stays an error. An event's `tickets:` gives an `offers` with only a `url`, which now warns about the missing price: the Detail layouts page shows `schema: {offers: ...}` with `price` and `priceCurrency`, and the docs event demo uses it. The Structured data and Upgrade guides (en, ko, ja) say so.

- Docs (en, ko, ja) after the 1.6.0 usability audit (audit:modootoday/20261105135021): the Math and diagrams recipe says that rendering diagrams needs a browser and math does not, and shows how `diagrams.mjs` drives a remote browser through any Chrome DevTools endpoint (`--cdp=URL`, `CDP_AUTHORIZATION`) and a CI job that fails on uncommitted renders; `digest.mjs` is linked. The Charts recipe names the licence file `chart.LICENSE.txt`; the Widgets recipe shows the `readConfig` import and why a site's own module gets the theme's `?v=` (use `asset_version: build` when your files change between releases), which Performance also lists. Configuration shows the guarded workflow steps that merge `_config.demo.yml` on classic GitHub Pages. The Event demo shows its front matter and that admission is free, its offer gains `url` and `availability`, and it and the Events directory demo now have Markdown twins. The README documentation lists name Charts and Widgets.

### Fixed

- `modootoday-check` misreported a licence saved beside a vendored script as Markdown (`js/chart.LICENSE.md`): two errors, one of them that its "math key" was not a data file name. Such a file without front matter is now one error that says the Pages builder renders it as a page and names the `.txt` file to save instead. The static-math key rule now applies only to a page with math blocks, and "stale math" mentions a shared data file only on a translation or a page with its own `math_key:`.
- `modootoday-check SRC` without SITE printed only the usage; it now says that the checker reads the built site and prints the build-and-check command, with the usage below.
- A `chart:` line with an unknown type gave a source error and a second "unconverted chart" error in the build, and hid the table's non-number cells until the type was fixed. It is now one error, the cell warnings still appear, and the build error, which now quotes the line, is left for valid lines only.
- Scroll-region names read oddly in two cases: a heading that only repeated the label gave "Table, Tables 1" ("표, 표 1"), and numbers counted blocks that did not scroll at that width, so a page could expose "Code, ruby 2" with no "Code, ruby 1". `content/scroll-region.js` now leaves such a heading out and numbers only the regions that exist, renumbering when the width changes. It also handles figure scrollers (diagrams, SVG figures, static math): they stay regions in the HTML for readers without JavaScript, and stop being tab stops once the script sees their content fits. The module is 1,445 bytes gzip (cap 1,280 to 1,664), and it also loads on pages whose only scroller is a figure.
- A diagram or SVG figure region was named by the full alt text, which the image inside it also carries, so screen readers read the sentence twice. The region is now named by `diagram.label` and the caption ("Diagram, The build flow."), or by the label alone.
- Every chart's disclosure was named "Chart data", so two charts on a page gave two identical toggles. Each summary is now named after its chart ("Chart data, Visits", through `region.named`), numbered when two charts share a caption, and keeps its visible text.
- The legend key of a dashed line series was a box outlined with the dash, which read as a scribbled block. Line and area charts now draw each key as a short stroke in the series' colour and dash; bar and pie legends keep their filled box. `data/chart.js` is 1,900 bytes gzip (cap 1,664 to 2,176).
- A long page with charts blocked input while loading: every chart was drawn at once and each draw laid out the whole page (Components page, mobile Lighthouse performance 77). A chart is now drawn when it comes within 200px of the viewport, and scroll regions measure every block before they change any, so one layout serves them all.
- Two or more code blocks that scrolled sideways on one page were all named "Code" (and tables "Table"), which axe reports as `landmark-unique` and screen readers list as identical regions (adr:modootoday/20261105110246). `content/scroll-region.js` now names each region by its `file:` title, caption, code language or nearest heading, numbered while names repeat ("Code, yaml 2"), through the new `region.named` and `region.nth` patterns in all 23 catalogs; tables follow the same rule. The module is 1,129 bytes gzip (cap 640 to 1,280).
- A `list` post list (the author page, `variant: list`) shifted the page down as its covers loaded in windows 48rem and wider: the cover dropped its 16:9 ratio there, so each row grew from the text's height to the image's (a layout shift of about 0.014 on the blog starter's author page). The cover keeps the ratio and fills the row as before.
- The list form of a `c: timeline` section (an ordered list instead of `###` headings), documented since 1.0, showed as a plain numbered list: the timeline sheet styled only headings. The list now draws the same line, with a dot on it for each item, in both schemes, right to left and under forced colours.
- A `c: widget` section whose body ends in a `[data-mt-result]` box, the hook a `c: cta` section already honours, now puts the element and its fallback in that box only. Before, the element wrapped the whole section body, so on the Components page the widget example's description, front matter and source were hidden with the fallback as soon as the element ran.

## [1.5.0] - 2026-11-04

Visual: every page differs from 1.4.1 by design (flat overhaul); see [The 1.5 look](https://modootoday.github.io/jekyll-theme-modootoday/guides/upgrade/#the-15-look) in the Upgrade guide.

### Added

- On screens narrower than 30rem a site with a `logo` shows only the logo in the header, since the menu, search, language and theme buttons leave the name 73 to 127 px between 360 and 414 px. The name is hidden visually (`.mt-compact-title`), so it stays the link's accessible name, and the link keeps a 40 px target; a site without a logo is unchanged. `modootoday.header: {compact_title: false}` keeps the name, and `modootoday-check` validates the key (adr:modootoday/20261104115309).
- Site footer from data (adr:modootoday/20261104173945): `_data/nav/footer.yml`, or `footer-<lang>.yml` for a language, with `columns: [{title, items: [{title, url}]}]` and `copyright:`, printed by `modootoday/chrome/footer.html`, which the theme's `footer-custom.html` now includes (a site's own `footer-custom.html` still replaces it). Columns are lists labelled by their titles inside the footer landmark, not `nav` landmarks of their own, so a column titled Docs no longer repeats the sidebar's name (axe `landmark-unique`), in an auto-fit 10rem grid; their styles are the new `footer` component (`chrome/footer.css`), linked only when the footer has columns. With `language_switcher: footer` the switcher closes the footer. The docs site defines one in en, ko and ja.
- Search highlights the matched words (adr:modootoday/20261104173946): `chrome/search.js` wraps each occurrence of the query (or of each word with `match: terms`) in the result title and snippet in `mark`, built from text nodes, so the strict CSP holds and index text stays text; `.mt-search-results mark` has the `accent` fill. `search.js` grows from 1,279 to 1,500 bytes gzip and its cap from 1,408 to 1,664 bytes; it still loads on first use only.
- A site as `jekyll new` writes it (minima) builds with only its theme line changed. `layout: page` is a new layout, the `doc` layout under the name Jekyll, minima and jekyll-default-layout use, so `about.markdown` and a front-matter-less page on GitHub Pages get the doc pipeline instead of no layout. The CI builds such a site (`test/fixtures/sites/minima-shaped/`) on github-pages 232, Jekyll 4 and `remote_theme` and checks the About link, the home post list, the doc page, the post's author and date, no layout warning and a clean `modootoday-check`.
- The `home` layout lists the latest posts under the body when the page has no `hero:` and no `sections:` and the site has posts, as minima does; front matter `posts: true` or `false` decides on any home page, `list_title:` names the list and `show_excerpts:` (page, then site) shows or hides excerpts. It uses jekyll-paginate's paginator on `index.html`, else `modootoday.blog.per_page` posts and an archive link, and such a page loads the blog sheet. `modootoday-check` validates `posts` and `list_title`.
- Header navigation without `_data/nav`: `site/nav.html` reads `main` in `_data/navigation.yml`, then `header_pages` (page paths, minima), then, on sites of up to 100 HTML pages, every top-level HTML page (`/about/`) with a `title` in the page's language (`nav_order` first, then by title; `nav: false`, `nav_exclude: true`, hidden pages, the home page and machine layouts left out). `modootoday.nav: false` turns the titled-page list off, and `modootoday-check` now validates `modootoday.nav`. Lists built from pages make no nav groups, sidebar or previous/next links.
- Authors in every shape: `site/author.html` is the one reader of `authors`, `author` (a `_data/authors.yml` key, a name, a comma list, a list or a `{name, url, picture}` map), `modootoday.schema.author` and the site's `author:` (a name or minima's `{name, email}`). The byline, the Atom feed and JSON-LD use it, so a map no longer prints as pairs and posts without an author show the site's.
- Collection self-detail: when `defaults` or front matter give a collection document a list layout (`_portfolio/x.md` with `layout: portfolio`), a directory layout rendering a collection document without `items:`, `data:` or `records:` now draws it as the detail page of its family (`project`, `job`, `event` or `detail`, set by `mt_self_detail` on the layout) with that page's main class, `detail` bundle and structured data. The `detail` layout's markup moves to `modootoday/detail/page.html` (same output).
- `modootoday-check` reports, as an error, a layout that neither the site nor the theme has, in front matter of any source file (Markdown, HTML, posts, collections) or in `defaults`, and names the replacement for Minimal Mistakes layouts (`lib/modootoday/schema/compat/`); it warns about collection documents without a layout, which Jekyll writes without the theme because jekyll-default-layout covers only pages and posts, and names the layout to put in `defaults` (the detail page for a collection named like a theme list layout, else `doc`).
- Layouts in subfolders: `_layouts/<group>/<name>.html` is `layout: group/name` on Jekyll 3.10, Jekyll 4 and `remote_theme`, from front matter or `defaults`; tests pin it (`test/fixtures/sites/nested-layouts/`) before the theme ships layouts that way.
- Layout hooks, read as `var(--mt-<name>, <default>)` and never set by the theme, so a plain rule in a site stylesheet changes them: `--mt-sidebar-width` (18rem), `--mt-toc-width` (15rem), `--mt-doc-gap` (2rem), `--mt-doc-container` (90rem) and `--mt-code-radius` (`var(--mt-radius)`). Their defaults live in `_sass/modootoday/registry/_hooks.scss`, read through `mt-hook()`; the Customize guide (en, ko, ja) lists them. `modootoday-check` reports an undefined `var(--mt-…)` in the built CSS only when it has no fallback.
- Per-language font stacks: Korean, Japanese and Chinese (`zh-CN`, `zh-TW`) pages get their own `font-sans` (the system fonts of the script; for Korean, Pretendard first when the site loads it, which the theme does not ship), printed as `:root:lang(<code>)` only for the languages the site declares in `lang` and `modootoday.languages`. An English-only site prints none, and a site that sets `font-sans` in the token bridge or in `modootoday.tokens` keeps its font in every language. The default `font-sans` no longer lists Noto Sans KR and Noto Sans JP.
- Two semantic tokens: `border-input`, the border of form fields (#8a8a8a light, 3.45:1 on white; #737373 dark, 4.18:1 on the dark page), and `narrow` (40rem), the reading width for short single-column pages. The checker accepts both in `modootoday.tokens`, and `tokens.json` lists them. The docs QA now also measures `border-input` on the background (3:1), `border` on `card` (1.2:1) and `muted-foreground` on `accent`, the hover fill (4.5:1).
- Translations beside their sources: `guides/install.ko.md` next to `guides/install.md`, with `lang: ko` and `permalink: /ko/guides/install/` in front matter, is that page's Korean translation, as `ko/guides/install.md` still is. A language that translates only the home page can keep it as `home/index.<lang>.md`. `modootoday-check --i18n-pages` finds both layouts and reads each translation's `source_rev:`, the revision of the source it was translated from (`sha256:` and 12 hex digits of the source's `title`, `description`, `nav_title` and body, ignoring line endings and the generated page lists). A translation without one, or whose source changed since, is a warning that prints the current value, so sites with translations in `<lang>/` now see these warnings too. A translation beside its source whose `permalink` is not the source's URL under `/<lang>` is an error, and one without a source is a warning. Posts, record pages, lists of records and pages at a file URL such as `/404.html` need no translation. `modootoday-check --twins` finds a translation's twin by its URL, and both it and the optional plugin give an `llms.txt` and `llms-full.txt` to each language that has pages (before: each language folder); only the default language's root `llms.txt` lists the translations.
- Pages from data: `modootoday.records` declares record sets (`data`, `key`, `dir`, `permalink`, `layout`, `title`, `description`, `facts`, `labels`, `body`, `lang`), and `modootoday-stubs SRC --records[=SET,...]` writes one front-matter-only page per record of a `_data` JSON or YAML list (`<dir>/<key>.md` with the title, description, permalink, `record: <set>/<key>`, `record_index` and `twin: false`). The `detail` and `reference` layouts (and the detail layouts built on `detail`) read the record through `record_index` without scanning the data, fall back to a scan when the index is stale, and render the `facts` fields (lists as tags, values escaped) and the Markdown `body` field. A `reference` record page needs no `members:`. A directory page with `records: <set>` lists the set and links each card, and its JSON-LD list item, to the record page. Record keys must be URL-safe and unique, and a hand-written page is never replaced (exit 3). Running `--records` with `--twins` or `--aliases` plans the other stubs for the new record pages in the same run. `modootoday-check` reports a missing, stale or orphan record page with the same verdict as `--records --check`, and a `record:` naming no set. `modootoday-check --byte-exact=DIR[,DIR]` compares the SHA-256 of every file under the folders with the build and rejects folders under `_` or `.` (unless `include:` lists them) or in `exclude:`, files with front matter and files Jekyll converts. The example site has five sample records (`plugins/`) and a byte-exact `api/`; the docs site has a records demo and a Generated pages recipe (en, ko, ja); a `record` page type budget and a CI benchmark (`test/system/bench/records.rb`: 250 and 1,000 records with the Pages builder image, failing over 300 s) guard the cost. Sites without `modootoday.records` build the same HTML as before.
- `modootoday-stubs`, a second executable (Ruby standard library only) that writes the stub pages classic GitHub Pages needs. `modootoday-stubs SRC --twins` plans one `<name>.md.txt` per page, `--aliases` the URL aliases `modootoday.aliases: {md: true, html: true}` declares: `<name>.flat.md.txt` serves the twin again at `/<name>.md` and `<name>.html.md.txt` redirects `/<name>.html` to the page (meta refresh and canonical, no plugin, clean under a strict CSP). By default it only lists the creates, updates and deletes; `--write` applies them and touches only files whose content changes, `--check` exits 1 on drift for CI, `--no-prune` keeps orphan stubs and `--json` prints the plan. Exit codes: 0, 1 drift, 2 usage or `_config.yml`, 3 data (front matter, unsafe permalink, two pages with one alias, an alias over a source file). `modootoday-check --aliases` checks that every declared alias is in the build, that a flat alias is byte-identical to the twin and that an HTML alias points at the page, and reports the same conflicts; the checker rejects the flat alias with `twins: source`. Sites without `modootoday.aliases` build as before. RULES.md §5a and the Agents guide (en, ko, ja) describe both aliases.
- JSON-LD from page content: `modootoday.schema.faq: auto` (or `schema: {faq: auto}` on one page, `schema: {faq: false}` to opt out) makes a page with a `c: faq` section an `FAQPage` whose `Question`s and `Answer`s are read back from that section's details, so they match the visible text (code blocks left out); `schema.type` and `schema.mainEntity` still win. `schema: {type: DefinedTerm}` makes a page one term, linked to its glossary with `term_set:` and coded with `term_code:`; a glossary entry's `url:` adds that term page's URL. `LearningResource` (per page or through `schema.layouts`) takes `level`, `minutes`, `teaches` and `resource_type`, the course properties now shared with `Course`. `modootoday-check` validates `schema.faq` and reports an `FAQPage` without questions, a question with an empty answer and a `term_set` that is not a built glossary page. The Components page (en, ko, ja) turns `faq: auto` on.
- Search options under `modootoday.search`. For the index: `words` (default 300 words of each page's text, `0` for all of it), `collections` (collections with `output: true`, indexed after the posts), `fields` (front matter such as `[description, tags]`, put before the text) and `exclude` (URL prefixes left out, such as `[/v1/]`). For matching: `match: terms` (every word, in any order), `compact: true` (also compares with the spaces taken out, for Korean spacing) and `results` (default 8), which reach `search.js` as `data-match`, `data-compact` and `data-results` on the search box. Without the key the index, the search box and the results are as before. `modootoday-check` validates the keys, that each collection exists and has output, and warns when the built `search.json` is over 1.5 MB. New recipe: Search (en, ko, ja).
- List and table filter: `filter: true` or `filter: {facet: <column>}` on a `sections:` item (or on a page without `sections:`, or `filter_text: true` on a directory layout) adds `data-mt-filter` and a hidden search field with a count (`output[aria-live]`, i18n `filter.label` and `filter.count` in all 23 languages). `assets/js/modootoday/filter/filter.js`, an ES module that only those pages load, shows the field before the first list or table, hides the items that do not contain every word typed (NFC, case and spacing ignored, shared with `text/normalize.js`), and with `facet` adds one `button[aria-pressed]` per value of that table column; Escape clears the field. Without JavaScript every item stays visible. The optional `filter` sheet (about 0.4 KB gzip) is linked only on those pages. `modootoday-check` validates the value, that a list or table is there, that `facet` is within the table's columns, and rejects page `filter:` with `sections:` and `filter:` on `c: split`. New demo page: Filter (en, ko, ja), served under the strict CSP in the docs QA.
- Module scripts for section visuals: `modootoday.scripts` registers the site's ES modules by name (`{src, css, preload, element}`, site paths only), and `script: <name>` on `hero:` or a `sections:` item loads one on that page only: its sheet, a `modulepreload` hint per `preload` path and a `<script type="module">` in `<head>`, once per name. `poster:` (a path or `{path, srcset, sizes, width, height}`, the `hero.image` shape) puts `img.mt-visual-poster` first in the visual column, fetched with high priority on the hero and lazily in sections, so the first paint and the largest contentful paint come from a plain image. The module draws into a `.mt-visual-stage` and sets `data-mt-ready` on the `[data-mt-script]` column to hide the poster; without JavaScript, under reduced motion or when the module fails, the poster stays. A split item with `script:` or `poster:` needs no `visual:`. The new optional `visual` sheet (about 0.3 KB) is linked only on those pages. `modootoday-check` validates the entries, that their files are in the build, that `script:` names an entry and that a poster has `width` and `height` and exists. New demo page: Hero module (en, ko, ja), served under the strict CSP in the docs QA, measured by Lighthouse and shot by the visual run with reduced motion (poster only).
- `mt:themechange`: the theme toggle sends it on `document` after a click (`source: "toggle"`) and after a system colour-scheme change while the reader has not chosen one (`source: "system"`), with `detail.theme`. Two small ES modules for site scripts, loaded only when a module imports them: `assets/js/modootoday/theme/current.js` (`currentTheme()`, and `onThemeChange(callback)`, which also works without the toggle and calls back once per real change) and `assets/js/modootoday/dom/config.js` (`readConfig(element, defaults)` reads `data-*` settings). Both are public API.
- Token bridge: a site sets `$mt-overrides-base` (fonts, sizes), `$mt-overrides` (light) and `$mt-overrides-dark` in `_sass/modootoday/_site.scss`, which the theme imports before its settings in the core sheet and in every optional sheet. No inline style and no shadowed `assets/css/modootoday.scss` are needed, so it works under a strict CSP. `modootoday-check` allows only those three maps in the file, with token names the theme defines. The hook file and its maps are now public API.
- New semantic tokens `font-heading` and `heading-weight` (for `h1` to `h4`) and `link` and `link-hover` (links in running text). They default to `font-sans`, 650 and `primary`, so the default look is unchanged; `tokens.json` lists them, as DTCG aliases where they point at another token.
- `modootoday.site_css` (and front matter `site_css:`) links the site's own stylesheets after the theme sheets, with the same `?v=` query; `modootoday.preload` (and front matter `preload:`) adds `<link rel="preload">` hints before the stylesheets, with `crossorigin` for fonts and no query, so the URL matches the `@font-face` request. Both take site paths only. `modootoday-check` validates their shape and that each file is in the build. New recipe: Brand tokens, with a made-up teal palette and a self-hosted open-licence heading font (docs only); the docs QA checks its contrast in light and dark mode and serves it under the strict CSP.
- `modootoday.code_theme: github` colours code blocks with GitHub's light and dark palettes (github-light-default and github-dark-default from tm-themes 1.12.12, editor background and text included); the default `theme` keeps the theme palette. Rouge classes its tokens differently from the editor, so the palette matches GitHub's, not every word. Ten finer code tokens join the five existing ones: `code-background`, `code-foreground`, `code-variable`, `code-type`, `code-number`, `code-operator`, `code-tag`, `code-attribute`, `code-inserted` and `code-deleted`; they default to the colours those Rouge classes had, so the default look is unchanged. The token bridge overrides the preset. `modootoday-check` validates the value and warns when the site does not highlight with Rouge. The docs QA checks every code colour against the code background in light and dark mode, on the default palette and on a new GitHub code colours demo page.
- `modootoday.asset_version` (`theme`, `build` or `false`) sets the `?v=` query on the theme's CSS and JavaScript URLs, so a CDN can cache them for long and still pick up a new release; `build` adds the commit (`site.github.build_revision`, or the build time where the Pages builder does not pass one). `modootoday-check` validates the value. New guide: Performance (what each page loads, versioned URLs, a CDN cache rule, the size budgets).
- Docs QA: a CSP audit opens sample pages, among them a new strict CSP demo page, with a strict `Content-Security-Policy` response header and fails on any violation or console error. Size budgets now also cover, per page type (docs, landing, blog, component showcase), the gzip bytes of the CSS and JavaScript one page loads.
- Starter sites: `example/` holds three, `docs`, `blog` and `landing`, each a Jekyll site that builds on its own, listed in `example/starters.yml` (repository, languages, stacks, `modootoday-check` flags). `rake starters:render` writes each one for the `github-pages` stack (`remote_theme` pinned to this version) and the `jekyll4` stack (the theme gem) to `pkg/starters/<stack>/<name>/`, adding a `Gemfile` from `gemfiles/`, a `README.md` and a Pages workflow (build, `modootoday-check`, deploy) from one template each, and the stubs from `modootoday-stubs`; it copies no interface catalog, so starters pick up the theme's strings from each release, and the docs starter's catalogs keep only the strings it changes. Two renders are byte-identical; `rake starters:check` fails on drift and `rake starters:build` builds and checks every starter. Publishing them to their own repositories comes after 1.5.0; there is no `starters:publish` task yet.

### Changed

- Layout widths (adr:modootoday/20261104174902): running text on the detail, directory, search, marketing and docs-extra layouts stops at `measure` (45rem) through `kit/_measure.scss`; legal pages (one centred column; the body was 44rem), the resume (46rem), the link page (30rem) and the search form use `narrow` (40rem). Grids, tables and covers keep the container. The docs QA checks that no paragraph on the audited wide pages is wider than the measure at 1440px.
- Blog in the flat style. A post page (an `.mt-doc` holding the post header) reads at 18/28 (18/32 for Korean, Japanese and Chinese) on the `narrow` measure, its title is `clamp(2.5rem, 2rem + 2vw, 3rem)` on a `calc(1em + .5rem)` line, and cover and body figures get 8px corners and a hairline border; the byline and captions are 14/20. The post footer's terms no longer draw a top rule, so the page meta line is the only one. Post cards have no border, fill or padding: the 16:9 cover carries an 8px, hairline-bordered frame, the title is 18/28 at weight 600 (underlined on hover), the excerpt is 14/20 clamped to two lines, and grid and magazine lists use `repeat(auto-fill, minmax(min(100%, 18rem), 1fr))` with a 2rem gap; the focus ring still outlines the card. The `blog` layout renders the breadcrumb (`modootoday/breadcrumb.html`), as posts do. The docs QA checks post grids for cards under 18rem.
- Heroes and pricing in the flat style. Hero titles (`.mt-hero h1`, `.mt-mk-head h1`) read the new hook `--mt-hero-title-size` (default `clamp(2.5rem, 1.5rem + 3vw, 3.5rem)`, was a fixed clamp up to 3.5rem at weight 750) at weight 600 with a `calc(1em + .5rem)` line height and -0.04em tracking (none for Korean, Japanese and Chinese); the lead is 18/28 with a 36rem limit. The showcase hero uses two equal columns, a solid 85% background panel behind the copy instead of the gradient, a text-link second action, and a 16:9 full-width scene below 48rem; forced colours hide the photo and the panel. Pricing plans are one bordered grid with 1px dividers on `muted` cells; the recommended plan is a `card` cell with its label at the top end corner (no reserved row, no 2px border), prices are 40/48 at weight 600 with the period in the mono font, feature rows are 14/20, the button spans the plan and sits at its bottom, a following paragraph keeps 1.5rem, and a container query stacks the plans below 44rem. The selected billing option is filled with `foreground`. Marketing grid cards have 1.5rem padding, and link-list hovers use `border-input`. The docs QA checks that plan buttons in one row end together and that no row holds a lone plan.
- Buttons, badges, tabs and cards in the flat style (adr:modootoday/20261104172146). Buttons are 40px (48px in a hero), 14/20 at weight 500, 8px corners; the primary action (the first link of `p.mt-actions`, the first `.mt-mk-btn` and `.mt-detail-btn`) is neutral, filled with `foreground` and lettered in `background`, through two new hooks, `--mt-button-primary-bg` and `--mt-button-primary-fg`; a hover darkens or lightens it by 10% instead of a lift. Badges are 20px chips (12/16, weight 500) on the `accent` fill with no border or tint; `available`, `partial` and `planned` show a 6px dot drawn as a border, so it stays visible in forced colours, and a badge link is not underlined. Pagination links have 8px corners, a 12/16 muted label over a 16/24 title and a `border-input` hover border; the breadcrumb is 14/20 and each chevron ends the item before it, so a wrapped line starts with a name. Tabs are 40px, 14/20 at weight 500 with a 1rem gap and a 2px `foreground` bar (the pre-script heading has the same metrics). Feature and link cards have 12px corners, 1.5rem padding and a `border-input` hover border, and the grid is `repeat(auto-fit, minmax(min(100%, 16rem), 1fr))`; `cols-2` to `cols-4` count the section's width in a container query, so no row ends in one cramped card. A link card draws its focus ring round the card. Section decor is hidden below 48rem, and the timeline dot is drawn in `CanvasText` in forced colours.
- Docs: the upgrade guide explains how 1.5 pages load the theme (component and context sheets, ES modules, search on first use) and what a site that shadows `assets/css/modootoday.scss` or links theme files by hand changes; the performance guide covers module imports behind a CDN (no `?v=` on imports, stable export names within a minor release); the customization guide says when to refresh a shadowed core sheet. In English, Korean and Japanese.
- The header search loads on first use (adr:modootoday/20261104053147): pages get only `chrome/search-keys.js`, which shows the box and imports `chrome/search.js` (an ES module, was the classic `search.js`) the first time the reader focuses the box or presses `/`, Ctrl+K or Cmd+K; `search.json` is fetched then too. A visit that never searches loads 1,217 bytes gzip less script. `search.js` now imports its matching from `text/normalize.js`, so the rules the filter uses have one owner and the parity test is gone; `normalize.js` adds `squash` and `includesAll`.
- Theme scripts are ES modules (adr:modootoday/20261104053147): every page's script tags change from `<script src="…" defer>` to `<script type="module" src="…">`, which run at the same time (after parsing, in order) and pass `script-src 'self'` as before. Each feature is one module at a context path with `export function init(root)`, run on `document` when it loads: `chrome/menu.js`, `chrome/theme-toggle.js`, `chrome/search-keys.js`, `content/code-copy.js`, `content/scroll-region.js`, `structure/tabs.js`, `structure/accordion.js`, `data/table-stack.js`, `data/filter.js` (was `filter/filter.js`, with `data/filter-chips.js`, was `filter/chips.js`) and `blog/share.js`. A module's imports get a `<link rel="modulepreload">` from its registry row, without `?v=`, so the URLs match. The pre-paint `theme-init.js` stays a classic blocking script, now at `chrome/theme-init.js`. A site that copied a theme script tag by hand adds `type="module"` and the new path.
- The core sheet is capped at 4,608 bytes gzip (4,116 measured; was 6,528), and a test lists the partials it may import: settings and tools, the tokens, the base element rules, the layout shell, the header, the nav and the theme toggle. A component that needs a place in core needs a decision record.
- The rest of the components leave the core sheet (adr:modootoday/20261104053143): `chrome/doc-nav.css` (page meta, breadcrumb, previous and next), linked when the page shows a "Last updated" date or an edit link, is listed in the nav, or has a breadcrumb or a post pager; `chrome/banner.css` (the announcement banner and the back-to-top link), linked when `modootoday.banner.text` or `modootoday.back_to_top` is set; `marketing/hero.css` (hero, sections and call-to-action buttons); and the base table rules join `data/table.css`. The core sheet keeps the tokens, the base element rules, the layout shell, the header, the nav and the theme toggle. `_core.scss` no longer imports `base/table` and `layout/page-meta`; `_sass/modootoday.scss` imports them right after the core.
- Code styles leave the core sheet for the component sheet `content/code.css` (adr:modootoday/20261104053143): the base rules for `code`, `pre` and `kbd` with the syntax colours (`base/_code.scss`), the code title bar and the copy button, linked by pages whose body has `<pre`, `<code` or `<kbd`. `_core.scss` no longer imports `base/code`; `_sass/modootoday.scss` (everything in one file) imports it right after the core.
- The core sheet sheds the inline content components (adr:modootoday/20261104053143). Component sheets, linked right after the core sheet and before the blog sheet and layout bundles, only by pages whose body uses them: `content/inline.css` (callouts, badges and `.mt-kbd`), `content/extras.css` (reveal, footnotes, progress) and `media/figure.css` (figures, illustrations, embeds and SVG figures). Each family sheet imports the parts of its registry row through the new `modootoday/assets/imports.html`, which `modootoday.css: bundle` uses too, so both modes hold the same rules (a test pins it). The partials keep their `components/core/inline/` paths.
- The optional theme sheets move once to their final context paths, `assets/css/modootoday/<ns>/<id>.css` (adr:modootoday/20261104053143): `docs/doc.css`, `chrome/search.css`, `chrome/terminal.css`, `content/loading.css`, `content/lists.css`, `content/inline.css` (was `content.css`), `media/figure.css`, `media/visual.css`, `structure/bleed.css`, `data/filter.css`, `data/table.css` and `data/table-stack.css`. Only the `<link href>` of pages that use them changes; the rules, the link order and the names that front matter `css:` and layout `mt_sheets` take are the same, except that the unreleased `content` name is now `inline`. Sass partial paths do not move.
- Callouts, quotes and figures in the flat style. A callout is a hairline box with 1rem padding; its type colour reaches only the 16px icon and the 14/20 title (weight 600, was 650). Body quotes have a 2px start rule (was 3px), and a `c: quote` section is no longer a filled card but a larger quote (18/28) with the same rule and a muted 14/20 attribution. Figure images, SVG figure frames and embeds have 8px corners (`radius`, was `radius-lg`), captions are 14/20, and `.mt-illustration-tag` sits above the picture instead of covering it. The news correction note takes the warning colour its `data-variant` names. Horizontal rules get 3rem around them (was 2.5rem). The callout, figure and embed rules move from the core sheet to a new context sheet, `content/inline.css`, which only pages whose body has a callout, a figure, an illustration or an embed link; the partials keep their `components/core/inline/` paths, so a site that shadows one still changes it, and `modootoday.css: bundle` still folds them into the core sheet. The core sheet shrinks from 26,833 to 25,102 bytes; `content/inline.css` is 1,686 bytes (budget 2 KiB).
- Tables: every table in the page body is wrapped in `div.mt-table` when the page is rendered, and its styles move from the core sheet to two context sheets that only pages with a table load: `data/table.css` (probe `<table`) and `data/table-stack.css` (probe: a variant class on a table). The core sheet shrinks from 27,132 to 26,833 bytes; `table.css` is 2,318 bytes and `table-stack.css` 914. The look is flat: 14/20 text with tabular figures, horizontal rules only, header cells in weight 500 and the muted colour with no fill, and no outer border or radius. The wrapper scrolls instead of the table, and a shade at an edge shows that more is there. Tables of two or three columns keep each column at least 5rem wide (the last one 9rem) and scroll past that; tables of four or more columns may grow to about 9rem per column (36, 45 and 54rem for four, five and six), scroll, and keep the first column in view. Code in the first column and right- or center-aligned cells stay on one line. `scroll-region.js` makes the wrapper, not the table, the labelled focusable region. `modootoday.components` gains `table` and `table-stack`, always included. The download layout's table and the reference package table use the same wrapper (`table.mt-mk-table`, `table.mt-dx-pkgs`; their own `div` wrappers are gone), and the filter puts its controls before the wrapper.
- Opt-in table variants by kramdown attribute list: `{: .mt-table--stack}` turns rows into blocks with each cell labelled by its column below 40rem, `{: .mt-table--dl}` puts each key above its value, and `{: .mt-table--fixed}` gives equal columns that wrap anywhere. `c: params` tables stack by default. The stacked forms apply once `table-stack.js`, a script only those pages load, has set the table roles and the labels, so without JavaScript the table scrolls. `modootoday-check` still reports attribute lists as not portable.
- Docs QA budgets are per file: every theme stylesheet and script has a gzip cap on its row in `assets/registry.html` (measured plus 10%, rounded up to 128 bytes), and a page type's limit is the sum of the caps of what its pages load (adr:modootoday/20261104053146). A row without a cap fails with the value to use, and so does a theme file without a row. The total of all theme scripts, the CSS one page links, the showcase limit and the hand-kept page-type limits are gone; 8 KiB CSS, 6 KiB JavaScript and six theme sheets per page are guide targets that warn. `scroll-region.js` grows from 482 to 501 bytes gzip; the stacked-table labels are a separate 519-byte `table-stack.js`.
- Code blocks are 14px on a 24px line with 1rem padding, and their corners follow the new hook `--mt-code-radius` (default `var(--mt-radius)`, 8px; was `radius-lg`). A `file:` title is a 40px bar on the code background. The copy button is a 32px icon button at the top end of the block, in the title bar when there is one, named by its `aria-label` (the `code.copy` string, as before) with no visible text; a polite status region says "Copied" (`code.copied`) after a copy. On an untitled block the button overlays the top-end corner on the code background instead of an empty strip above the code, and never covers code (adr:modootoday/20261103210503, amended): the block keeps 3rem of end padding, and a block whose first line would reach the button at its current width gets the 40px strip from the first paint (the new `markdown/code.html` records the first line's width as `data-mt-line`, and container queries on `div.highlight` compare it with the block); on touch screens the 44px button keeps a strip. A bare `pre` (the `reference` layout's signatures) gets a `div.mt-code-box` around it, so the button no longer scrolls with the code. The `code` sheet's cap rises from 1,152 to 1,408 bytes gzip. Inline code is a chip on the `accent` fill with tighter padding. `code-copy.js` grows by 69 bytes gzip. Package names in reference package tables are plain code, underlined on hover only.
- Doc pages use wider columns: from 64rem an 18rem sidebar beside the 45rem text column, from 80rem the 15rem "On this page" column as well, with a 2rem gap (was 12rem, 12rem and 14rem with gaps of 2.5 to 3.5rem), and pages with a sidebar widen the header, main and footer to 90rem. A doc page without a sidebar or TOC centres the 45rem measure (was 52rem). The page meta line, the pager and the back-to-top link start on the text column at every width. Sidebar links are 14px in 32px rows, the current one filled at weight 500; group titles are 12px, muted, without capitals; TOC links are 14px in 28px rows under a 14px title. Every hero clears the page actions menu.
- The header is one row of `header-height` (4rem) at every width. Below 64rem the header links give way to a menu button (`details.mt-menu.mt-nav-sheet` inside `nav.mt-nav`, labelled by the new interface string `nav.menu` in all 23 languages) that opens a full-width sheet with the top-level links and each group's links under the group title; Escape, the arrow keys and an outside click close it as in the other menus. The row no longer scrolls sideways or wraps onto a second and third line, and the inline copies of group links, `li.mt-nav-flat`, are removed (a site that styled them styles `.mt-nav-sheet` instead). Below 48rem search is a 2.5rem icon field that covers the header row while it has focus, with the results under it; from 48rem it is 2rem high and 15rem wide. The language and theme buttons are 2.5rem (were 2.25rem). The header rules move from `layout/_shell.scss` to `components/core/chrome/_header.scss`, which the core sheet always includes. Anchors are offset only by `scroll-padding-top`: headings, legal headings and the reference pages' members, letters and terms no longer add a `scroll-margin-top`. The visual regression run adds 600 and 720px, and the docs QA checks the header height at four widths on four layouts, the last anchor of two long pages and the menu sheet by keyboard.
- A role-based type scale on a 4px baseline: `h1` 32/40, `h2` 24/32, `h3` 20/28 and `h4` 16/24 at every width (the smaller phone sizes are gone), with -0.02em tracking and balanced line breaks (`text-wrap: balance`); Korean, Japanese and Chinese headings have no negative tracking and a taller line (44, 36 and 32). The scale, tracking and motion defaults are Sass maps read at build time, so the core sheet prints no new custom property. Japanese text uses `line-break: strict` and, where the browser supports it, `word-break: auto-phrase`.
- A flat, neutral default look; token names stay, values change. The gray ramp is neutral (#fafafa to #0a0a0a; muted text #6b6b6b, 4.89:1 on the #f5f5f5 hover fill), and dark mode has three layers: page #0a0a0a, cards #171717, hairlines #2e2e2e. Headings and `strong` use weight 600 (was 650), body text a 1.75 line height (was 1.7), and `measure`, `container` and `header-height` become 45rem, 75rem and 4rem (were 46rem, 76rem and 3.75rem); `space-section` is 4rem (was 3rem). `shadow-sm` is `none`, and `shadow` is a soft overlay shadow left only on menus and search results. The header is opaque (no blur), callouts are plain bordered boxes with the type colour on the title only, and buttons, keyboard keys, pager links, cards, link cards, plans and post cards lose their shadow and lift. The dark `theme_color` default follows the page background to #0a0a0a. The Migrate and upgrade guide (en, ko, ja) has a 1.4 to 1.5 row and a token bridge snippet that restores the 1.4 values.
- The example site is split by content into the three starters: the guide, records and Korean and Japanese pages go to `docs`, the posts, news, author and feed to `blog` (its home is the former `/blog/` page), and `landing` is new. The sources no longer commit twin stubs, record pages or a `Gemfile`; the render writes them. The front-matter-less site moves to `test/fixtures/sites/source-mode/`. CI builds the starters in a new `starters.yml` workflow (each starter on github-pages 232 and Jekyll 4, with `remote_theme` at the pushed commit, and on the GitHub Pages builder image), which replaces the example steps and the `pages-action` job of `ci.yml`; `rake` runs `starters:build` instead of the `example` task.

- The docs site keeps each translation beside its English page: `docs/guides/install.ko.md` and `docs/guides/install.ja.md` next to `docs/guides/install.md`, and the home pages of the 20 languages that translate only the home page in `docs/home/` (`docs/home/index.vi.md`). `script/docs-index` writes their `lang:` and `permalink:`, and `script/docs-index --stamp PATH...` records the `source_rev:` a translator has caught up with; every translation is stamped at its current source. The per-language `defaults` scopes are gone, and `modootoday.full_languages: [ko, ja]` turns on the `--i18n-pages` report. Every URL is unchanged. The "Edit this page" links of the translations point at their new paths. The Korean and Japanese Resume and Links demos show the new file name where the person's name belongs (`resume.ko.md` for `resume.md`); that comes from a known layout bug, where `page.name` is always the file name. On the classic builder a few links in translations stay relative instead of being made absolute, with the same targets. Three links now name their target by URL: the Korean and Japanese feed links on the Blog and news page, which would otherwise reach the English feed, and the Japanese kitchen-sink image, which was broken on Jekyll 4.
- `search.json` lists pages in URL order. Before, it followed the order Jekyll read the files in, so renaming or moving a source file could reorder the index. The entries are the same; only their order changes, once. Posts and collections keep their own order after the pages.
- `script/docs-index` writes the docs site's twin stubs through the same code as `modootoday-stubs --twins`; the stubs it writes are unchanged. The docs site keeps every file a tool writes under `docs/generated/`: the twin stubs and the per-language `llms.txt` and `llms-full.txt` stubs, which `script/docs-index` now also writes. Each stub sets `path:` to where it used to sit, so every URL is unchanged and the built site is byte-identical, with one exception. On the classic builder, the `llms.txt` links in the Korean and Japanese Agents guides now reach that language's `llms.txt`, as they always did on Jekyll 4. `modootoday-check --twins` also finds a page's stub there. User sites and `modootoday-stubs` are unchanged. `script/readme-commands` also generates the `modootoday-stubs` table in the READMEs.
- `search.js` is rewritten one statement per line and compares the query and the text in Unicode NFC, so text written in decomposed form (an accent or a Hangul syllable as separate code points) now matches; otherwise its results are unchanged. It grows from 856 to 1,217 bytes gzip, and its size limit from 1 to 1.2 KiB. The core scripts total 8,586 bytes gzip (was 6,432), with `filter.js`, `chips.js` and `text/normalize.js`, which no page loads unless it uses a filter; the budget rises from 7 to 9.25 KiB, the blog page type (which also loads `search.js`) from 4.25 to 5 KiB, and the filter demo gets its own page type.
- `modootoday.components` gains `filter`, always included like `visual`; with `css: bundle` its rules fold into the core sheet.
- `theme-toggle.js` is rewritten one statement per line; apart from the new `mt:themechange` event it behaves as before. The total of the core scripts grows from 5,228 to 6,432 bytes gzip (the two helper modules, which no theme page loads by itself, and the longer toggle); its budget rises from 5.75 to 7 KiB.
- `modootoday.components` gains `visual`, always included like `lists`, `bleed` and `terminal`; with `css: bundle` its rules fold into the core sheet.
- The core sheet adds the four new tokens to `:root` (`link` and `link-hover` also to the dark-scheme rules); headings take `font-family` and `font-weight` from them and links their colour, so the built CSS changes while the rendered pages look the same. An empty `_sass/modootoday/_site.scss` builds byte-identical CSS and HTML to having none.
- The Customize guide recommends the token bridge and `site_css` instead of shadowing `assets/css/modootoday.scss`; the docs starter ships a commented-out `_sass/modootoday/_site.scss`.
- The core sheet adds the ten code tokens to `:root` and the dark-scheme rules, and `pre` takes its background and text colour from `code-background` and `code-foreground`; the computed colours of the default theme are unchanged.
- Theme stylesheet and script URLs now end in `?v=<theme version>` by default (`asset_version: theme`), which changes the built HTML of every page. GitHub Pages ignores the query. Set `modootoday.asset_version: false` to keep the previous URLs.
- `code-copy.js` loads only on pages with a code block (or with the page actions menu), and `scroll-region.js` only on pages with a code block or a table; before, both loaded on every page. What they do is unchanged.
- The docs site sets `modootoday.csp: strict`, so its pre-paint theme script comes from `theme-init.js` instead of an inline script.
- Ruby 3.3 is now the oldest supported Ruby (`required_ruby_version >= 3.3`); Ruby 3.2 has reached end of life. CI tests Jekyll 4 on Ruby 3.3 and 3.4, and also runs Ruby 4.0 as an allowed-failure entry.
- Faster builds on large sites: the layouts and includes no longer scan `site.pages` once per lookup on every page. Each layout builds one list of page URLs per page (`modootoday/lookup/urls.html`); existence checks (twin, language home, `llms.txt`, feed, `search.json`) read it, the breadcrumb and its JSON-LD take the home and parent pages by their position in it (`lookup/page.html`, `lookup/crumbs.html`), and `ref-url.html` searches only the pages that have a `ref`. On a synthetic 1,000-page site the GitHub Pages build took less than half the time. The built output is unchanged.
- CI: pushes to `main` run only the fast jobs (the Ruby and Jekyll matrix, the classic Pages builder, JS and tokens), and a newer push cancels the older run. Docs QA, Lighthouse and visual regression run on pull requests and in the release check; the visual run compares with the latest release tag (`RELEASING.md` step 3).
- The optional stylesheets and theme scripts now come from one table, `modootoday/assets/registry.html` (one row per file: its triggers, separated by `^`, its Sass parts, its gzip size cap and a module's imports; section sheets are rows too, and the files the layouts link themselves are listed for their caps). `stylesheets.html` links context sheets through `assets/sheets.html` and the `default` layout writes its script tags through `assets/scripts.html`. `mt_context_sheets` and `mt_section_sheets` are derived from it. The built output is unchanged.
- `modootoday-check` source is grouped by context under `lib/modootoday/check/` (`config/`, `page/`, `build/`, `registry/`, `source/`, `layouts/`), and the `modootoday:` settings in `_config.yml` are validated from a declarative key schema (`config/schema.rb`, one file per key group in `config/keys/`) instead of one chain of checks. Messages, their order and exit codes are unchanged; a new snapshot test pins the full output on sample sites.
- Contributors: the system audits moved from `qa/` to `test/system/` (adr:modootoday/20261104164007), with the same subdirectories. `npm run qa`, `npm run qa:visual` and `npm run qa:visual:update` keep working and still write to `qa-out/`; scripts run by path (`test/system/site/build-docs.sh`, `test/system/lighthouse/lighthouse.sh`, `test/system/bench/records.rb`) have the new prefix, and the visual baseline is `test/system/visual/baseline/`. The gem is unchanged.

### Deprecated

- `--mt-p-space-3` (0.75rem): the theme no longer uses it. It stays in the core sheet for sites that read it and goes in the next major version.

### Fixed

- `modootoday-check --twins` asked a 404 page made as Layouts > Page shells shows it for a twin at `/404/index.md`, and told the user to enable the plugin that was already on, while the plugin had written `/404.md`. Error pages (`layout: error`) now have no twin: the plugin, `modootoday-stubs --twins` and the checker skip them, and `llms.txt` leaves them out (adr:modootoday/20261104223510). The missing-twin message also names `twin: false`.
- Migrate and upgrade and the README said a `jekyll new` site needs only its theme line changed; Jekyll 4 then stops with "theme could not be found" because the `Gemfile` still lists `minima`. They now say to replace `gem "minima"` with the theme gem and run `bundle install` (or use `remote_theme` on GitHub Pages), and to add the `sass: silence_deprecations` line.
- "Skip to content" landed on `main`, so on a doc page the next Tab stops were the sidebar's links; it now lands on the text column past the sidebar (`#mt-content`, adr:modootoday/20261104223511). The sidebar and On this page `aside` columns take `role="none"`, since the `nav` inside each is the landmark; two unnamed complementary landmarks failed axe `landmark-unique`.
- The Korean, Japanese and Chinese search hints said two characters were needed, though one Han, kana or Hangul character now searches; they now just invite a query.
- A search snippet cut by its ellipsis through a match left a small tint chip past the ellipsis; marks in the one-line snippet keep the underline and weight without the fill.
- A doc page's flat `c: cta` section was left out of the section rule, so it sat about twice as far below the section above with no hairline; it now has the same rule and spacing (adr:modootoday/20261104223512).
- Below 64rem the Guides and On this page disclosures kept the native triangle while the sidebar group titles use a chevron; they now use the same chevron, mirrored in RTL.
- A `reveal: true` section stayed invisible until it scrolled into view, so a page that is never scrolled (a full-page capture, a reader view) showed a blank band where it sat. The scroll-driven fade has no backwards fill now: below the viewport the section keeps full opacity and turns transparent only as it starts to enter, where none of it is visible yet. Print already showed it.
- `modootoday-check` printed "OK (0 pages)" on a `jekyll new` site, whose pages are `.markdown` files it does not read. It now warns about each `.markdown`, `.mkd` or `.mkdn` page ("not checked (the rules read .md pages); rename it to .md"), and the Upgrade guide says so.
- The error page's home button, and the buttons of the minimal and home shells and the search page's submit button, kept the old accent fill and 44px size; they now follow the flat buttons: 40px, 14/20 at weight 500, the primary one neutral through the `--mt-button-primary-bg` and `--mt-button-primary-fg` hooks. The Layouts page shows the quick-link paragraph of an error page, and the docs 404 page drops its Home chip, which repeated the button.
- The stacked-table classes no longer contradict the rules. The Components page and the Public API documented `{: .mt-table--stack}` in page bodies while First page and the checker forbid kramdown attribute lists. Now a page relies on automatic stacking (any table that does not fit stacks below 40rem, `c: params` tables always), and `table.mt-table--stack`, `--dl` and `--fixed` are documented as hooks for tables in a site's own layouts and includes. The checker message says why and what to do: "kramdown IAL/ALD `{: ...}` (kramdown-only; GitHub shows it as text); remove it", plus the automatic stacking when the line names a table class.
- `modootoday-check --twins` names what to add: a missing twin gives the stub's file name and the values of `twin_of` and `permalink` and points to `modootoday-stubs SRC --twins --write`, and a missing `llms.txt` or `llms-full.txt` gives the file to add (`ko/llms.txt` for a language), its `layout:` and `lang:`. The Install guide now says, before its verify command, what `--twins` needs on a fresh site; it adds the `sass: silence_deprecations` line to the minimal configuration (as the README has), and says that a `remote_theme` site built locally with the github-pages gem needs `repository: <owner>/<name>` (or `PAGES_REPO_NWO`), quoting the "No repo name found" error. The Agents guide names the `llms.txt` files, and the Upgrade guide gives `modootoday-check . _site --strict` its arguments.
- A short code span in running text no longer splits at a hyphen at the end of a line (`news-article` over two lines in a Japanese post): a code span in a paragraph or list item is an inline block that moves to the next line whole, and one longer than the line still wraps inside it.
- A scrolling table showed almost no hint at its edge when code chips or the sticky first column reached it, because they paint over the scroll shades. Where scroll-driven animations exist, the table region now also fades its content at the side with more to scroll (a mask moved by `animation-timeline: scroll(self inline)`, no script), never over a sticky first column, mirrored in RTL; other browsers keep the shades.
- A doc page with a sidebar and `toc: false`, such as the docs home, kept the 45rem text column and left the contents column empty, a third of a 1440px screen. From 80rem its text column now also takes the contents column's track (`.mt-doc-layout.mt-toc-off`, 62rem by default), so the showcase hero and the card grids get the room; pages with a contents list are unchanged.
- A `jekyll new` site switched to the theme lost its page headings: `layout: page` (the `doc` layout) did not print `title:`, so the About page had no `h1`, and nor did a `home` page without a hero (axe page-has-heading-one). The `doc`, `page`, `home` and `search` layouts now print the title as the `h1` when the body has none; `home` uses the site title when the page has none (adr:modootoday/20261104200336). The `search` page's form is a search landmark named by its label, apart from the header box (axe landmark-unique), and without a host in `url:` (`jekyll new` writes `url: ""`) the form is left out instead of sending an unfiltered query to an outside engine.
- Search results: the `mark` around each matched word was the accent fill, about 1.1:1 on the popover, so only the bold weight showed the match; it is now underlined in the text colour on a light tint of the primary colour. One Han, kana or Hangul character (표, 表) now searches; before, every query needed two characters. The results close when Tab moves focus out of the search box and return with focus; a click elsewhere leaves them. The Search recipe describes all three.
- The header name no longer hides a dotted brand at 360px: "modoo.today theme" showed as "modoo…" over "theme", because a token wider than its 73px ended in an ellipsis on the first line. The name now has `<wbr>` after every dot and `overflow-wrap: anywhere`, so a long token breaks after a dot (or anywhere as a last resort) before the two-line clamp applies: "modoo." over "today…" (adr:modootoday/20261104115309, amended).
- Footer: at desktop widths about 260px of blank space sat between the link columns and the copyright line. The footer row is a wrapping flexbox, and turned into a column it sized the column grid at its min-content height, every column stacked (352px for 136px of links at 1440px); the column footer no longer wraps, so the copyright sits 2rem under the columns. The column titles also get back their .75rem bottom margin, which the shell rule `.mt-footer p { margin: 0 }` overrode.
- A `c: cta` section was the last tinted surface in the flat docs: a centred panel with a radial primary gradient and 2.5rem padding. It is now flat, with no panel or gradient; its heading and buttons sit on the start edge under the usual heading rule on a doc page and are centred elsewhere. The docs drop the "Next" call to action from Install, Configuration, Customize, Agents and Components, where the Previous/Next links below already lead on.
- `cols: 3` and `cols: 4` card grids showed two columns in a doc page's 45rem text column, because they switched on only in a section 48rem or 64rem wide (adr:modootoday/20261104195533). The count now follows the section's width and adds a column only when every card can stay 16rem wide: two from 33rem, `cols: 3` three from 50rem, `cols: 4` four from 67rem (two by two before), one column below; in two columns an odd last card of `cols: 3` spans the row. So a doc text column shows `cols: 3` as two plus one full-width card, and the docs home on a wide screen three across.
- A status badge showed two symbols before its label, the CSS dot and the old text glyph (● ◐ ○) on a different baseline. The glyph span is gone: `span.mt-badge-<status>` holds only the label, and the dot is the `::before` border, which stays visible in forced colours.
- Doc sidebar group titles (`summary.mt-sidebar-title`, which open and close a group) were 20px tall targets and failed WCAG 2.5.8 target size in axe and Lighthouse; they are now 28px (`.25rem` above and below a 20px line), and the group's top margin is `.25rem` smaller. A group title is also no longer smaller and lighter than the links under it: it is set at the links' 14/20 size at weight 600 in the text colour, with a chevron at the end (pointing down when open) in place of the small native triangle.
- In a table of two or three columns, a short code span such as `header` no longer breaks inside the word at desktop widths: from 40rem, text and code after the first column break only a word longer than the column (`overflow-wrap: break-word`). Below 40rem they still break anywhere, as before.
- A table of four or more columns whose later cells hold long code no longer scrolls inside the text column with its last column cut off (the API reference's component table was 817px in a 720px column at 768 and 1440px): code after the first column may break, with a 6rem floor per cell, so the table fits (adr:modootoday/20261104174901). Also fixed, the four reflow failures of the accessibility audit: event and job rows of a directory wrap their body under the date tile and image at 320px or 200% text, and previous/next links break a word longer than their half of the row.
- Starters: the docs starter, which ships English, Korean and Japanese pages, sets `modootoday.languages: [en, ko, ja]` and `language_switcher: header`, so each language home shows the switcher; every starter has a footer from `_data/nav/footer.yml` (and `footer-ko.yml`, `footer-ja.yml` for docs); and the landing and blog homes set `pagination: false`, so they no longer end in the docs pager. The starter README names the footer file, and `test/starters/chrome_test.rb` builds each starter and checks the footer, the pager and the switcher.
- The error layout ran a body paragraph of links (the docs 404 page's quick links) together as plain text; such a paragraph is now `p.mt-error-links`, a row of 32px bordered chips. The status code is `foreground` at weight 600 (was `primary` at 800), and the footer drops its `muted` fill for 3rem/2rem padding.
- `url: ""` (what `jekyll new` writes) counts as no `url`: JSON-LD, the canonical and Open Graph URLs, `hreflang`, the own-site link test and the `llms.txt` links no longer print relative URLs where absolute ones belong, so `modootoday-check` passes on such a site.
- A long site name no longer ends in a cut letter in the header ("modoo.t" at 360px, "modoo.today t" beside the nav at 1024px): the name is now `span.mt-site-name` inside `.mt-site-title`, which may take a second line in the 4rem row and ends a word that still does not fit with an ellipsis (adr:modootoday/20261104115309). Below 64rem the name is 15px, so a two-word name shows in full from 390px. A site rule for the title's `white-space` or `text-overflow` now targets `.mt-site-name`.
- Below 40rem a body table that does not fit now stacks into labelled blocks, as `mt-table--stack` does (adr:modootoday/20261104115652): a two- or three-column table that would scroll (a configuration key table showed about 60px of its description column at 360px, because the key column, which never breaks, took about 165px), or a table of four or more columns with a cell over six lines (the API reference's component table had 7 to 15-line cells). `table-stack.js` adds the class and the labels, so it and the `data/table-stack` sheet are now linked by every page with a body table; code inside a stacked cell may break. `mt-table--fixed` keeps a table from stacking, and without JavaScript a table scrolls as before. The docs QA also fails a short table that shows less than 9rem of its last column before scrolling, and audits the API reference. In a stacked block a label sits 4px above its value, fields are 14px apart and a block has 20px above and below it, so each block reads as one record.
- An empty `.mt-illustration-tag` no longer draws an empty pill above the art (`:empty` hides it). The docs site's demo illustration renders no tag, and no label starting with ": ", when its item has no `tag:`.
- On touch screens (`pointer: coarse`), an accordion trigger now gets the 44px minimum height with `modootoday.css: split` too: the rule sat in the core sheet, and the accordion sheet linked after it reset it (`all: unset`). The touch-target and forced-colour rules of the code copy button, pagination, tabs and the accordion now close their own partials, and `_access.scss` keeps the header, menu and theme toggle part (adr:modootoday/20261104053143). The rules are the same.
- Diff blocks showed each added line beside the removed one, off screen, because the line spans were inline blocks; they now stack. From 48rem the copy button covered the end of long first lines.
- With a doc sidebar, "Edit this page" and its rule sat 8px off the text column; a split hero was squeezed beside the page actions menu; the focus ring of "On this page" links was clipped by the scrolling column.
- Below 64rem the header showed only the first group's links and grew to two or three rows (105 to 139px, depending on the layout), so anchor targets landed under it on phones; between 30rem and 48rem the search icon sat outside its field.
- Inline code in table cells no longer breaks letter by letter (even at 1440px): the table scrolls instead. A five-column Korean table at 360px had cells 18 lines tall and "고객, 역할" one syllable per line; English configuration keys broke inside the word.
- Korean table columns no longer shrink to one syllable at narrow widths (a configuration key 49px wide, a 26-line description cell at 360px). Korean text kept `word-break: keep-all` with `overflow-wrap: anywhere` on every element, and `anywhere` lets a box shrink below its longest word; it now uses `overflow-wrap: break-word` on the element that carries `lang="ko"`, which still breaks a word that would overflow its line.
- The Japanese showcase hero no longer cuts off its heading at narrow widths: the hero applied `word-break: keep-all` in every language, so a long Japanese line could not break and the hero's clip hid the rest. Keep-all now applies to Korean only, as in running text, and the docs QA checks the Korean and Japanese home heroes at 360px.
- `llms.txt` names each translation with the theme's language name (`日本語`, `한국어`) when the site's `_data/i18n/<lang>.yml` has no `language:` key, as the language switcher already did. Before, it printed the bare code.
- `modootoday-check` no longer reads a Markdown file that `exclude:` names, such as a repository `README.md`, as a page. Before, it skipped only excluded folders, so a site that excluded its `README.md` failed with front matter and badge errors for a file Jekyll never builds.

- The `resume` heading and the Person or Organization `name` in the JSON-LD of `resume` and `links` pages showed the page's file name (`resume.md`, `resume.ko.md`) instead of the documented `name:`, on Jekyll 4 and on GitHub Pages, because Jekyll replaces `name:` on a page with its file name. The key is now `display_name:`; without it the title is used, never the file name. A `name:` that Jekyll keeps (on a collection document) is still read. `modootoday-check` warns on a `resume` or `links` page with `name:` (rename it) or with neither key, and a `resume` without `display_name:` or a title is an error. The Documents, Marketing, Personal site and Migrate pages (en, ko, ja) and the demo pages use `display_name:`.
- The Customize guide no longer says any theme `_sass/` file can be replaced by a site file at the same path. Only the partials the theme imports through the Sass load path can: the token hook, `_access.scss` and the component partials. The others are imported relative to the theme file, so Sass reads the theme's copy on GitHub Pages and on Jekyll 4, and a site copy of `_core.scss`, `_sheet.scss` or a per-layout `_index.scss` stops the build. A consumer test pins this on both stacks.
- `modootoday-check` accepts `figure-svg` in `modootoday.components`. The theme already ships it as the SVG figure sheet part, but a site with a shorter component list could not turn it on because the checker rejected the name.
- The feature request form and a JSON-LD test fixture quote flow-mapping values that hold `, ` or end in `?`, so they also parse with older libyaml (0.2.2, the system copy on Ubuntu 22.04).

## [1.4.1] - 2026-10-31

### Fixed

- Markdown twins and `llms-full.txt` now include a `reference` page's `packages:` table as a Markdown table (with `packages_title`, before or after the body as `packages_position` sets, without the text when `packages_compact: true`); pipes in cells are escaped. `modootoday-check --twins` accepts that table around the byte-identical body. Pages without `packages:` are unchanged.

## [1.4.0] - 2026-10-31

### Added

- `reference` layout: `packages_compact: true` leaves out the `text` under each package name, for pages whose body already describes the packages, and `packages_position: after` puts the package table below the body (default `before`). The include takes `compact=true` as well.

### Fixed

- `reference` layout: GitHub alerts (`> [!TIP]` and the rest), badges, `kbd:` and figures in the body are converted as in the `doc` layout; before, they stayed as plain quotes and `modootoday-check` reported unconverted alert markers.
- Package table: the caption now sits inside the table border on wide screens (the border moved to a wrapper `div.mt-dx-pkgs`).
- Docs: the package table include is for your own layouts and HTML pages; Markdown pages set `packages:` in front matter, since `modootoday-check` rejects Liquid in page bodies.

## [1.3.0] - 2026-10-31

### Added

- `reference` layout, opt-in API sidebar: `sidebar: true` puts the member list in a side column that stays in view from 64rem up, with members grouped under their `group:` label (in order of first use); narrower screens show the same list above the page. CSS only, in the docs-extra bundle.
- `reference` layout, opt-in package table: `packages: [{name, version, text, url, links: [{label, url}]}]` (and an optional `packages_title:` caption) lists packages or crates with name, version, description and links before the body; rows stack into cards on small screens. The table is also available as `{% include modootoday/docs-extra/packages.html items=… %}`. A page with `packages:` may leave out `members:`.
- `modootoday-check` reports a `sidebar:` that is not true or false, a package with no `name`, and a package link with no `url`.
- API reference demo (en, ko, ja) and docs for both parts; the docs audit covers the new demo page.

## [1.2.3] - 2026-10-31

### Changed

- In a `c: features` card, the separator after a bold title written as `**Title**: text` or `**Title**：text` is not shown, the same as ` — ` already was. Only the one separator right after an item's opening title goes; `**Title**::`, `**Title**:text` with no space, colons later in the text and bold text mid-item are unchanged.

### Fixed

- The `redirect` layout reads the target from `page.redirect.to`, where jekyll-redirect-from 0.16 puts it, as well as from `redirect_to`; redirect stubs had an empty refresh `url=`, an empty canonical and an empty "Continue to the new page" link. The refresh, canonical and link use the same target, and the docs audit flags empty ones.
- On a site without search the header's language menu and theme toggle sit at the inline end of the row (the first trailing control takes `margin-inline-start: auto`), in LTR and RTL; headers with search are unchanged. The docs audit checks the gap at 1440px and 390px.
- `modootoday-check` accepts a link whose text is a code span, such as [`file.tsx`](…); the code text is its accessible name. Links with no text, or only emphasis marks, are still an "empty link text" error.

### Documentation

- README (English and Korean): the page layout families, section options (`c: split`, `bleed:`, `reveal:`), the 23 label languages with RTL, and the optional extras (search, light/dark toggle, Mermaid, KaTeX, JSON-LD); the guide list links Layouts, Recipes, Math and diagrams, Translation rules and Structured data. The gem description names the layouts and languages.
- Migrate and upgrade: a 1.0/1.1 → 1.2 row (en, ko, ja). The example home page shows a `bleed:` band.
- Install (en, ko, ja): running the checker on a `remote_theme` site, where `bundle exec modootoday-check` is not available: `gem install jekyll-theme-modootoday -v '~> 1.2'`, `ruby -S` when the script is not on `PATH`, `GEM_PATH="$(gem env gemdir)"` for `Gem::GemNotFoundException`, and running `exe/modootoday-check` from the release source without installing a gem.

## [1.2.2] - 2026-10-31

### Fixed

- Long inline code (`:not(pre) > code`) wraps inside the column with `overflow-wrap: anywhere` in paragraphs, lists, links, headings, callouts, quotes and table cells, so narrow screens such as 390px no longer scroll sideways; fenced code blocks keep their own horizontal scroll. The docs audit adds a 360px inline-code wrap check.

## [1.2.1] - 2026-10-31

### Fixed

- `hero.c` with a site's own component name (such as `c: cta` or `c: prose`) passes `modootoday-check` and renders the plain hero with no extra sheet, as in 1.1.1; the split checks (`visual:`, `side`, `ratio`) and the split sheet apply only to `hero: {c: split}`, whose wrong values are still errors.
- With a `modootoday.components` list, the `lists`, `bleed` and `terminal` sheets were empty unless the list named them, so `chrome: terminal`, `bleed:` and `modootoday.lists` lost their styles. These three names are now always included; their sheets are linked only by pages that use them, so other pages are unchanged.

## [1.2.0] - 2026-10-31

### Added

- `bleed: true` / `bleed: wide` on `hero:` or a section item (`.mt-bleed`, `.mt-bleed-wide`): a full-width background band in `--mt-bleed-bg` with the content kept in its column (`wide` widens it up to the container); no wrapper, so existing markup and selectors are unchanged and the default is as before; its own optional `bleed` sheet. `modootoday-check` accepts only true, false or wide.
- `hero: {c: split, visual: <name>, side: start|end, ratio: "1:1"|"5:7"}`: the hero in the split wrappers (`.mt-c-split`, `.mt-section-in`, `.mt-section-body`, `.mt-section-visual`), with the title, lead (`.mt-hero-lead`), check row and actions in the text column; heroes without `c:` render as before. Split sheet only; `modootoday-check` checks `c`, `visual:`, `side` and `ratio` on `hero:`.
- `visual: code` on a `c: split` section or a split hero: the first fenced block (with its `file:` title) moves into `.mt-section-visual.mt-split-code`, keeping the code styles, copy button and focusable `pre`; optional `chrome: terminal` adds a border and a decorative `aria-hidden` bar from a terminal sheet linked only by pages that use it. No include needed; elsewhere `visual: code` still names `_includes/sections/code.html`. `modootoday-check` requires a fence and checks `chrome`.

## [1.1.1] - 2026-10-31

### Added

- Release workflow: after the gem is pushed to RubyGems, a GitHub Release is created for the tag with its `CHANGELOG.md` entry as the notes (`script/release-notes`); skipped when the Release already exists.
- `mt-flat-list`: put it on an ancestor of an unclassed Markdown list that a layout makes a grid or flex row (`.c-body > ul`) to drop the gap between list items (RULES.md §6, Customize).
- `badge: bottom` on a `c: features` section (`.mt-badge-bottom`): a status badge at the end of a card item sits at the card's bottom edge, so badges line up across a row.
- `reveal: true` on `hero:` or a section item (`.mt-reveal`): a CSS-only fade-in on scroll, inside `@supports (animation-timeline: view())` and `prefers-reduced-motion: no-preference`. Without support, or when the reader prefers less motion, the content is shown as is. No script.
- Optional list styles: `modootoday.lists: {link_chips: true, titled_items: true}` turns link-only lists on plain sections and pages into `ul.mt-chips` and `- **Title**: text` items into `strong.mt-item-title` + `span.mt-item-sep`; `hero: {checks: true}` makes the hero's first list a row of ✓ marks (`--mt-ok`). They use a new `lists` sheet (under 1.25 KiB) linked only where used; core CSS is unchanged. The hero lead paragraph gets `.mt-hero-lead`.
- `decor: <include>` on `hero:` or a section item: an `aria-hidden` ornament in `.mt-section-decor`, placed in the top end corner. `modootoday-check` reports a missing include.
- `.mt-illustration` convention: `figure[role=img]` with a non-empty `aria-label` and an optional `.mt-illustration-tag` badge; `modootoday-check` reports any other markup in the built site.
- `ref:` in front matter links translations that live under different paths: `hreflang` and the language switcher use it, and `modootoday/link.html` with `ref=` gives that page's URL in the current language, or in the default language. `modootoday-check` reports a `ref=` that no page defines.
- `modootoday.full_languages` and `modootoday-check --i18n-pages`: warnings for default-language pages with no translation in those languages; `--strict` makes them fail.
- `c: split` section: text and its `visual:` include side by side from 48rem, stacked below; params `side: start|end` and `ratio: "1:1"|"5:7"`, inner wrappers `.mt-section-in`, `.mt-section-body`, `.mt-section-visual` (split only, so other sections keep their markup), its own section sheet. `modootoday-check` requires `visual:` on a split.
- `visual:` include: any other key on the section item reaches the include as `include.section.<key>`, and `modootoday-check` accepts such keys on a section that has `visual:`.
- Docs: moving from `jekyll-seo-tag` to the kit's SEO tags (Migrate), and what to run when `modootoday-check` is not on `PATH` after `gem install` (Install).

### Changed

- Brand: the visible site name is now **modoo.today theme** (Korean **모두의오늘 테마**, Japanese **modoo.today テーマ**, other languages localized) in the docs header, `<title>`, `og:site_name`, JSON-LD and breadcrumbs, so it is not confused with the modoo.today service. A new optional `site_title` in `_data/i18n/<lang>.yml` sets the header name per language and falls back to `site.title`. The gem name, repository paths, CSS classes, config keys and `modootoday-check` are unchanged.
- Size budgets have a little more headroom (QA, `qa/audit/config.mjs`): core CSS sheet 24 → 27 KiB, core JS 10 → 11 KiB, CSS one page links 32 → 35 KiB, `loading.css` 2 → 2.5 KiB, `figure.css` 1 → 1.25 KiB, each renderer script 2 → 2.5 KiB. Section sheets stay at 2 KiB. The built sizes did not grow (core CSS 24531 B, core JS 10227 B).

### Fixed

- Checker: specfold value markers with arguments after the name (`<!-- spec:graph format=mermaid source=tutorial -->`, `<!-- spec:count rows="All commands" -->`) are no longer reported as HTML comments (RULES.md, HTML comments row). The HTML comment error now quotes the first comment it found.
- Checker: JSON-LD between the `jekyll-seo-tag` comments (sites with `seo: false` that bring the plugin) is checked only for valid JSON and reported as a warning, so its `WebPage` without `name` is no longer an error; the kit's own block is still checked in full and not counted as a second block (Structured data).

## [1.1.0] - 2026-10-31

### Added

- Checker: one-line specfold value markers `<!-- spec:name -->` and `<!-- /spec:name -->` are allowed in page bodies, on their own line or inline in a sentence (RULES.md, HTML comments row).
- Cards: `cols: 4` for `c: features` sections (`.mt-cols-4`): four columns from 64rem, two from 48rem, one below.
- Diagrams: `modootoday.mermaid` (off by default) renders ```` ```mermaid ```` fences on the pages that have one, from a version-pinned URL with SRI `integrity` or a self-hosted path, through the separate `assets/js/modootoday-mermaid.js` bundle. Light or dark Mermaid theme follows the page, reduced motion is honoured, a wide diagram scrolls in a labelled focusable region (`diagram.label`, all 23 catalogs), and the source stays readable without JavaScript. Front matter `mermaid: false` skips a page.
- Math: `modootoday.math` (off by default) renders ```` ```math ```` fences and `$$` blocks with KaTeX (`inline: true` adds `$…$`) on the pages that have one, through `assets/js/modootoday-math.js`. Front matter `math: false` skips a page.
- Checker: validates `modootoday.mermaid` and `modootoday.math` (https, exact version, SRI hashes), reports any third-party script or stylesheet in built pages unless it is a declared renderer URL with matching `integrity` and `crossorigin="anonymous"`, and warns about inline `$…$` when `math.inline` is false.
- Figures: an `.svg` figure (a diagram) reads in dark mode from one file (`--mt-diagram-filter-dark`, built on `--mt-img-filter-dark`; `none` turns it off, a `#light` path keeps one image as drawn) and, on narrow screens, keeps `--mt-figure-min-width` and scrolls sideways in a focusable region named by its alt text. Raster figures are unchanged. The rules live in the optional `assets/css/modootoday/figure.css` sheet, linked only by pages with an SVG figure.
- Budgets: each `assets/js/modootoday-<name>.js` bundle has its own 2 KB budget and does not count toward the core script.

### Documentation

- Math and diagrams: the built-in loaders, math notation, and their CSP and privacy impact (CDN origin in `script-src`, `style-src`, `font-src`; visitors' IP addresses go to the CDN; self-hosting avoids both).
- Install guide: running `modootoday-check` on a `remote_theme` site (gem install, CI step) and the harmless `github-pages` warnings (`faraday-retry`, Sass `@import` notices).
- Page shells: `home` renders the body as written and does not read `sections:`; use `layout: doc` with `hero:` and `sections:` for a home page with sections.
- Twins: `twin_of` examples, relative to the stub; a path from the site root fails the build (RULES.md, agents guide).

## [1.0.0] - 2026-10-30

First public release, published on RubyGems on 2026-10-30. Nothing was published on RubyGems before 1.0.0. The changes directly below were made last; [Pre-release history](#pre-release-history) lists the earlier development milestones (0.1 to 0.5), which were internal and never released.

### Added
- **Links that open a new window:** `new_window: true` or `target: _blank` on nav items, cards, buttons, link cards, directory items, pricing calls to action and footer links, `[text](url "new-window")` on Markdown links (portable; kramdown `{: .mt-new-window}` also works), and `modootoday.external_links.new_window: true` for every external link. Each gets `rel="noopener noreferrer"`, a translated hidden hint (`new_window.hint`, in all 23 catalogs) through `aria-describedby`, and a CSS-only arrow (`external_links.icon: false` hides it). No script, so a strict CSP keeps working. Bare `#` sample links now stay `#` instead of pointing at the site root.
- **Blog and news demos:** blog index, blog post, news front page, news article and yearly archive (`layout: archive` with `archive: years`) demo pages in en/ko/ja, each with an Open in new window link. Demo pages are `noindex` and left out of the sitemap, search and sidebar.
- **Screen readers:** search results are announced (`aria-live`). `modootoday-check` reports `<img>` without `alt`, empty links and duplicate ids as errors, and empty Markdown alt, vague link text ("click here") and skipped heading levels as warnings. The [Accessibility page](https://modootoday.github.io/jekyll-theme-modootoday/guides/accessibility/) has an authoring checklist (images, links, headings, tables, ids, language).
- **Accessibility:** safe areas on notched phones (`viewport-fit=cover` with `--mt-safe-top|right|bottom|left` padding the header, side gutters and footer; `modootoday.viewport_fit: auto` opts out), `theme-color` meta tags matching the light and dark background (`modootoday.theme_color`), 44 px touch targets and 16 px search text on touch screens, forced-colors borders on icon buttons and search. Keyboard: `/` and `Ctrl`/`Cmd`+`K` focus search, arrow keys and `Esc` in results, wide code blocks and tables become labelled focusable regions, focus rings drawn inside tabs and scroll regions. Labels `code.label` and `table.label` ship in all 23 catalogs. See the [Accessibility page](https://modootoday.github.io/jekyll-theme-modootoday/guides/accessibility/).
- **Docs site structure:** pages are grouped by context into Guides, Components, Layouts, Recipes and Reference, each with an index page. The sidebar collapses groups you are not reading and shows at most three levels. Old page addresses such as `/install/` now live under their section, such as `/guides/install/`.
- **Structured data:** every page gets one schema.org JSON-LD `@graph` (WebSite, publisher, WebPage subtype per layout, main entity, BreadcrumbList) with stable `@id`s, `inLanguage`, ISO 8601 dates and absolute URLs, printed only when `url:` is set. Configure with `modootoday.schema` (`publisher`, `search_url`, `layouts`), extend per page with front matter `schema:`, turn off with `schema: false`. `modootoday-check` validates the blocks offline against the schema.org vocabulary and Google's required properties (`--schema-recommended` for recommended ones). See the Structured data docs page.
- **Per-component stylesheets:** the CSS is split into a core sheet (under 24 KiB) plus context sheets (`doc`, `search`, `loading`; the blog bundle stays separate) and one sheet per section component (each under 2 KiB). A page links only what it uses. `modootoday.css: bundle` links one combined sheet instead.
- **Content components:** file tree, details, FAQ (with FAQPage data), parameter table, link cards, quote, gallery (`:target` lightbox, no script), pricing (`recommended`), subscribe form; inline code titles (`file:`), progress (`progress:`), embeds (`embed:`), accessible footnote back-links; site banner and back-to-top link. Each has en/ko/ja docs examples, i18n keys in all 23 catalogs, a checker rule and a slot entry.
- **Loading and skeleton UI:** CSS-only spinner, thin top bar and skeletons (text, card, image, avatar, row) with `role="status"` and a translated label, reserved aspect-ratio placeholders (`.mt-ratio-*`, embeds, gallery thumbnails, sized images), reduced-motion, forced-colors and RTL support, in an optional `loading` sheet.
- Tabs and accordion scripts load only on pages that use them.
- **Page shells:** layouts `minimal`, `wide`, `home`, `error` (`status: 404 | 410 | 500`), `redirect` (`redirect_to:`) and `search` (no-JS fallback form, `modootoday.search.fallback`). They load the optional `modootoday-pages.css` bundle through `mt_bundle`; core CSS and JS do not grow. Labels in all 23 catalogs; `modootoday-check` checks their front matter. See [Layouts](https://modootoday.github.io/jekyll-theme-modootoday/layouts/shells/).
- **Detail layouts:** `project`, `case-study`, `job`, `event` and `episode` on one `detail` engine: header with kicker and lead, a facts list from front matter, the body and one call to action (Apply, Tickets with an `.ics` file, or `cta:`); episodes get the browser's own audio player. JSON-LD main entity from the same front matter: `CreativeWork`, `Article`, `JobPosting` (hiring organization = publisher, `employmentType`, `validThrough`, place or remote with `applicantLocationRequirements`, `baseSalary`), `Event` (place and/or `VirtualLocation`, attendance mode, offers) and `PodcastEpisode`; `schema:` overrides any property. Styles are the optional `modootoday-detail.css` bundle; `modootoday-check` checks the front matter. See [Detail pages](https://modootoday.github.io/jekyll-theme-modootoday/layouts/detail/).
- **Marketing layouts:** `feature`, `pricing`, `download`, `brand`, `links` and `contact` with the optional `modootoday-marketing.css` bundle and no JavaScript. Pricing reuses the pricing component cards with a CSS-only Monthly/Yearly radio switch; brand swatches are SVG fills (no inline style under CSP); `links` drops the site chrome and prints a `ProfilePage` whose Person/Organization `sameAs` lists the links; `contact` prints a `ContactPage` and a labelled form posting to an external https `form.action`. A new `mt_css:` layout list lets a layout load component sheets. `modootoday-check` checks plans, colors, downloads, links and the form. See [Marketing pages](https://modootoday.github.io/jekyll-theme-modootoday/layouts/marketing/).
- **Docs extras:** `reference` (member list with signatures and anchors, TechArticle), `changelog` (releases with Added/Changed/Fixed/Removed/Security in the page language), `roadmap` (now/next/later columns), `glossary` (sorted terms with a letter bar, DefinedTermSet), `hub` (card grid, CollectionPage with `hasPart`), `course` (modules, lessons and total time, Course with provider and `timeRequired`) and `book` (cover, author, ISBN, chapters, Book). Styles are the optional `modootoday-docs-extra.css` bundle; `modootoday-check` checks statuses, terms, cards, minutes, pages and ISBNs. See [Docs extras](https://modootoday.github.io/jekyll-theme-modootoday/layouts/docs-extra/).
- **Documents:** `legal` (required `effective` date, `updated`, `version`, contents list; `datePublished`/`dateModified`; in the pages bundle) and `resume` (print-first CV in its own `modootoday-resume.css` bundle with `@page` margins and h-card markup; ProfilePage whose Person gets `worksFor`, `alumniOf` and `knowsAbout`). Both hide the site chrome when printed. See [Documents](https://modootoday.github.io/jekyll-theme-modootoday/layouts/documents/).
- **Recipes by site type:** product, company, documentation, personal, community and system page sets in en/ko/ja under `docs/recipes/`.
- **Directory layouts:** `directory` with presets `portfolio`, `team`, `jobs`, `events`, `sponsors` and `integrations`: a card grid from `items:` or `data:` (a file in `_data`), with a filter made of radio buttons that needs no JavaScript (`filter: <field> | false`, up to 12 values), round team photos, event date tiles with an `.ics` file in a `data:` link, and schema.org `ItemList` of `Person` or `Event` (online events get `VirtualLocation`). Styles are the optional `modootoday-directory.css` bundle; `modootoday-check` checks the items. See [Directory layouts](https://modootoday.github.io/jekyll-theme-modootoday/layouts/directory/).
- **Doc sidebar:** `doc` pages get a sidebar built from the nav groups (`modootoday.sidebar: auto | true | false`, default `auto` = on when the nav has groups; `sidebar: false` in front matter). From 64rem it is a sticky column; below, a collapsed menu above the page shows the current group, replacing the horizontally scrolling link row. With a sidebar the header drops the flat group links.
- **Page actions:** on pages with a Markdown twin, a menu offers View as Markdown, Copy page and Copy for AI (source URL, then the Markdown). `modootoday.page_actions: false`, front matter `page_actions: false`, or leaving `page-actions` out of `components` removes it. Labels (`page_actions.*`, `sidebar.label`) ship in all 23 catalogs.
- `color_scheme: auto-dark` and `auto-light` start in that scheme and keep the toggle; the start is printed as `data-theme` in the HTML, so there is no flash and no `head-custom.html` script.
- **Blog and news layouts:** `blog` (paginated index of post cards with `variant: list | grid | magazine`, featured first, per-language), `news` (front page with lead, secondary stories and `news_sections` blocks), `news-article` (dateline, deck, breaking/live badges, correction, sources), `author` (profile and posts) and `feed` (per-language Atom). The `post` layout gains a byline from `_data/authors.yml` (`author:` or `authors:`), published/updated dates, reading time, cover image, series box, previous/next, related posts, a share button, `BlogPosting`/`NewsArticle` JSON-LD and OG `article:*` tags. Settings live under `modootoday.blog` and `modootoday.news`; labels are translated in all 23 catalogs. Liquid only (classic GitHub Pages and Jekyll 4). The styles (`modootoday-blog.css`) and `share.js` are a separate optional bundle loaded only by these layouts, with their own size budgets; the core bundles are unchanged. `modootoday-check` validates the settings, `_data/authors.yml` and post front matter. See [Blog and news](https://modootoday.github.io/jekyll-theme-modootoday/layouts/blog-news/).
- **Result container for CTA sections:** when a `c: cta` section holds an element with `data-mt-result`, the `.mt-cta` box (centering, gradient, border) goes on that element instead of the whole section. Sections without one render exactly as before. The docs Components page uses it, so the Buttons example card matches the other cards and only its result is framed.
- `visual: <name>` on a `sections:` item and `hero: {visual: <name>}` render a site-provided `_includes/sections/<name>.html`; `modootoday-check` fails when it is missing.
- `full_width: true` front matter removes the reading-column width of `main` (`.mt-main-full`).
- Breadcrumb: the home crumb uses the home page `short_title:` when set.
- `modootoday-check` accepts tool region markers alone on a line (`<!-- spec:toc:begin -->` / `<!-- spec:toc:end -->`); other HTML comments are still errors.
- `modootoday.hreflang` keeps `hreflang` alternates when `seo: false`.
- **Icons:** `modootoday/brand/icon.html` renders inline SVG icons (`name`, `size`, `label`, `class`) in `currentColor`, decorative unless labelled, with directional icons mirrored in RTL. Every former text, emoji or CSS-drawn icon (language globe, theme sun/moon, search, nav chevron and external link, breadcrumb separators, alert types, copy/check, edit link, previous/next, tag and category badges) now uses it. See the [API page](https://modootoday.github.io/jekyll-theme-modootoday/reference/api/#stable-names).
- **Logo and favicon:** `modootoday.logo: brand | <path>` shows the modootoday mark (or your image) before the site title through the overridable `modootoday/brand/logo.html`; `modootoday.favicon: brand | <path>` links an SVG, 32 px PNG and Apple touch icon. The docs site uses both.
- **Built-in translations:** set `lang:` and the theme's labels (skip link, navigation, callouts, status badges, table of contents, pagination, code copy, search, language menu) are localized for 23 languages with nothing to copy, on GitHub Pages and Jekyll 4. A site `_data/i18n/<lang>.yml` overrides individual keys; unknown languages use English. `modootoday/t.html` prints a label by key. `modootoday-check --i18n-init` copies a catalog to edit, and `--i18n` checks keys and placeholders; `.yaml` catalogs are rejected.
- **Language switcher:** `modootoday.language_switcher: header | footer` renders a theme-level switcher from `languages` (the same alternates as `hreflang`), linking to the translation of the current page or that language's home page. In the header it is a globe button with a `<details>` dropdown (localized accessible name, `aria-current`, `lang`/`hreflang` on each link) that keeps the same width however many languages there are; in the footer, a list. Nothing renders with fewer than two languages. `modootoday/lang-switch.html` can be included from a custom footer. The docs site uses the header menu in place of its footer list.
- `menu.js` (small, CSP-safe): Esc closes a `<details class="mt-menu">` and returns focus, arrow keys move between items, an outside click or opening another menu closes it. Used by the language menu and the nav "More" group.
- On screens under 30rem, search takes its own row under the site title.
- **Tag and category archives:** the `archive` layout (`archive: tags | categories`) and the `modootoday/archive.html` include list terms with post counts and one anchored section per term, filtered by language (`archive_lang: all` for every post). With `modootoday.archive: {tags: /tags/, categories: /categories/}` the `post` layout adds a footer linking each tag and category. Liquid only, so it works on classic GitHub Pages; one page per taxonomy, not per term. `modootoday-check` validates `modootoday.archive` and skips twins for `_posts/`. The post and archive styles ship in the optional `modootoday-blog.css` bundle (loaded by the `post`, `archive` and blog/news layouts; `blog_css: true` opts any other page in, for example one that uses the `modootoday/archive.html` include). See the [API page](https://modootoday.github.io/jekyll-theme-modootoday/reference/api/#posts-and-archives).
- Slot contract: `slots:` in `_data/components.yml` declares the named parts of a section (`lead`, `items`, `panels`, `actions`, `code`, `figures`) with `required`/`min`/`max`; `modootoday-check` counts them per section. Markup is unchanged. See the [API page](https://modootoday.github.io/jekyll-theme-modootoday/reference/api/#slot-contract).
- Slot contract: `slots:` can be a list of alternative forms (a section passes when it satisfies one; `steps` and `timeline` accept a list or `###` panels), and `parts:` declares the stable selectors of a component, checked against the component structure table of `api.md` when the site has one. See the [API page](https://modootoday.github.io/jekyll-theme-modootoday/reference/api/#slot-contract).
- **Right-to-left:** `dir="rtl"` from `lang` for RTL languages, `direction:` front matter override, logical properties in component CSS, LTR code inside RTL text, RTL-aware tab arrow keys, and an RTL kitchen sink checked in docs QA.
- [Math and diagrams](https://modootoday.github.io/jekyll-theme-modootoday/recipes/figures/math-diagrams/) guide (en, ko, ja): KaTeX and Mermaid under a strict CSP, rendered at build time or self-hosted. The theme bundles neither.
- Japanese documentation on the docs site (`/ja/`), with hreflang, Markdown twins, `llms.txt` and a footer language switcher on the docs site.
- Guide pages in Korean and Japanese on the example site, with twins and `llms.txt` entries.

### Fixed
- Pages no longer flash on load: the header search box and light/dark toggle are drawn from the first paint instead of popping in when their scripts run (the header used to jump, most visibly after clicking the logo), and the toggle icon matches the colour scheme immediately. QA checks the first frames after a logo click.
- Tabs: the tab list no longer shows a vertical scrollbar (the active-tab underline overflowed it by 1px); it scrolls sideways only, and the focus ring sits inside each tab. QA fails on any tabs scrollbar at 360/768/1280px.
- Search on a page whose language has no other pages (the RTL sample) now prefers the site's default language instead of every language.
- The table of contents sits a fixed gap after the text at wide widths instead of being pushed to the far edge; the narrow-screen menu row fades at its end to show it scrolls; inline code in cards no longer breaks inside a file name; figures are dimmed slightly in dark mode.
- The header site title links to the current language's home (`/<lang>/`, with `baseurl`) instead of the default-language root, for every language in `languages` including right-to-left ones; it falls back to the site root when that language has no home page.

### Changed
- **Previous/next follows the nav:** pagination walks `_data/nav` in order, a group's own page and then its items, instead of top-level entries only.
- Doc-only includes live under `_includes/modootoday/doc/` (`pagination.html`, `sidebar.html`, `page-actions.html`, `twin.html`); the page-actions script is part of `code-copy.js`.
- **One prefix, no aliases:** every class and custom property is `mt-*` / `--mt-*`; the `md-*` classes, `--md-*` properties, `$mt-md-aliases` and the checker's alias warnings are gone (they were never released). The skip-link target is `#mt-main`.
- Theme includes and scripts live under `modootoday/`: `_includes/modootoday/markdown/{components,sections,raw-body,llms-pages}.html` and `assets/js/modootoday/tabs.js` (were `_includes/md-*.html` and `assets/js/md-tabs.js`); tab ids are `mt-tabs-*`.
- `since:` version badges are not part of 1.0: they are no longer rendered and `modootoday-check` reports any `` `since:…` `` code span as an error.
- The docs site and the README quick start build CSS with `sass: {style: compressed}` (Ruby Sass 3.7 and Dart Sass): the stylesheet is about 10 % smaller with identical rendering. `qa/css-sizes.rb` reports the size of the core and each component.
- Header, navigation, search, theme toggle and code copy use logical properties, so they mirror in right-to-left pages; the code Copy button sits at the inline end and never covers code. The docs navigation lists the math and diagrams guide.
- `modootoday-check` validates `_data/components.yml` itself: unknown keys in a component entry (allowed: `params`, `i18n`, `slots`, `parts`) or a slot rule (allowed: `required`, `min`, `max`), non-integer or negative counts and `min` greater than `max` are errors, reported once per registry instead of once per section. Registries that use only these keys are unaffected.
- `modootoday-check` also looks up each `parts:` selector in the built HTML of the pages that use the component (inside its `section[data-c]`), when Nokogiri is available as it is under `github-pages`; parts added by component scripts (`role=`, `aria-*`) are checked after the scripts run by the docs site QA. The kitchen sink now shows `timeline` in both forms.
- The `caution` token is now rose (`#b8174a` light, `#ff7b9c` dark) instead of red, so caution alerts no longer read as the orange-red brand link colour. New primitives `--mt-p-rose-400/600`.
- Search results show the current language first, title matches before body matches, and a muted text snippet; on narrow screens the results panel spans the header width.
- Footnotes are rendered after the last section instead of inside it (they no longer land in a call-to-action card).
- On screens under 48rem, code blocks with a Copy button start below the button so it never covers the first line.
- The rules are final: `RULES.md` and every file header now say `md-components v1` instead of `md-components v1 (draft)`. No rule changed.
- The public API is documented on the docs site; changes are listed in this CHANGELOG.
- `modootoday-check` also warns on `md-*` classes and `var(--md-*)` in the site's own includes, layouts, CSS and pages (code is ignored), not only in Sass.

### Pre-release history

Internal development milestones, never released. They are all part of 1.0.0.

#### Release readiness

##### Changed
- Layout: header, content and footer share one alignment line; footer text no longer truncates; kitchen sink sections are separated by rules; aside TOC lists h2 only; dark `muted`/`card` raised to `#1a212b` for contrast; footnotes styled.

##### Added
- Brand colour: `primary` and `ring` use the 모두의오늘 brand red (light `#b94022`, dark `#e96346`); new semantic `brand` token (`#d94925`) for the logo mark. Nav entries with `items:` render as a dropdown group at 64rem and up and as flat links below.
- Head metadata on by default: canonical URL (when `url` is set), `hreflang` from `modootoday.languages`, Open Graph and Twitter card tags; `modootoday.seo: false` turns them off for sites that use jekyll-seo-tag. Sitemap and feed stay opt-in plugins (`modootoday.feed: true` adds the feed link).
- `modootoday.csp: strict` loads the pre-paint script from `assets/js/modootoday/theme-init.js`, so no inline script is needed; CSP guide.
- Optional "Last updated" (`last_modified_at`) and edit link (`modootoday.edit_url`, `edit: false` per page).
- Checker validates `seo`, `feed`, `csp`, `languages` and `edit_url`, and warns on `md-*` names in site Sass.
- Docs: public API, migrate/upgrade guide, CSP guide, roadmap with non-goals (RTL, math, Mermaid), 404 page; the docs site uses sitemap, `hreflang` and edit links.
- SECURITY.md (private vulnerability reporting), CODE_OF_CONDUCT.md (Contributor Covenant 2.1), issue and pull request templates, Dependabot for Actions, Bundler and npm, RELEASING.md.
- CI job for the Jekyll 3.9 floor.


#### Milestone 0.5

##### Added
- Front-matter-less twin mode (`modootoday.twins: source`): on classic GitHub Pages, `jekyll-optional-front-matter` renders a page without front matter and copies the raw file to its own path, which becomes the twin without a stub. The `default` layout and `llms.txt` link to it; the generator skips such pages; the checker verifies the rendered page and the byte-identical raw copy and rejects `remove_originals`, `require_front_matter` and redundant stubs. Example site in `example/source-mode/`, built in CI on github-pages and Jekyll 4.
- Checker: `modootoday.twins` value check; directories listed in `exclude:` are skipped.
- Visual refresh: wide container (`container` 76rem) with a sticky, blurred header and a right-hand sticky table of contents from 64rem (a collapsible "On this page" below that); site footer; Rouge syntax-highlighting colors (`code-*` tokens); tinted, rounded alerts; white shadowed cards with hover; neutral secondary buttons; gradient CTA box; soft status badges; styled page meta line (last updated, edit link); polished tabs, accordion, steps, timeline, pagination, kbd and tables.
- Tokens: `line-height`, `container`, `header-height`, `space-section`, `radius-lg`, `shadow-sm`, `shadow`, `code-keyword|string|comment|function|constant`; primitives `radius-lg`, `orange-400/600`, `teal-400/600`, `space-10`, `space-16`.

##### Fixed
- An alert (or any paragraph with text) inside a hero no longer turns into a CTA row with its text hidden; only paragraphs made of links alone become action rows (`modootoday/actions.html`).
- Feature cards no longer show a stray "—" before the description.
- Header nav no longer wraps into several lines on narrow screens; it scrolls horizontally instead.

##### Changed
- QA CSS budget raised from 20 KB to 32 KB (uncompressed, as built); the built CSS is about 28 KB (5.7 KB gzip).

#### Milestone 0.4

##### Added
- P2 components: timeline (`c: timeline`), keyboard keys (`` `kbd:Ctrl+K` ``), client search (`modootoday/search.json` include + `search.js`, under 1 KB compressed), `post` layout.
- Read-only DTCG `tokens.json` generated in CI from the Sass maps (`script/tokens-json`), with a consistency test against the built CSS.
- Checker: `kbd:` value format.
- Example site: i18n keys `theme.toggle`, `breadcrumb.label`, `toc.label`, `search.label`, `post.date_format` (en/ko/ja).

##### Deferred
- `_data/components.yml` slot contract.

#### Milestone 0.3

##### Added
- P1 components: theme toggle (localStorage `mt-theme`, pre-paint script), breadcrumb, table of contents, accordion (`c: accordion`), steps (`c: steps`), figure/figcaption, `tag:` badges. All on by default; `modootoday.components` narrows them.
- Checker: `tag:` value format, images without alt text.

##### Changed
- Status/tag badges are also turned off when `badge` is not in `modootoday.components`.


#### Milestone 0.2

##### Added
- Three-layer design tokens: primitives `--mt-p-*`, shadcn-style semantic tokens (`--mt-background`, `--mt-primary`, …), component tokens (`--mt-callout-accent`, `--mt-badge-*`, `--mt-card-padding`); `data-theme="light|dark"` forcing.
- Sass split into `_sass/modootoday/{_settings,_core}.scss`, `tools/`, `tokens/`, `components/<name>.scss`; `@import` only, compiles on Ruby Sass 3.7 and Dart Sass.
- `modootoday:` config: `color_scheme`, `css_layers` (`@layer mt.*`, off by default), `components` (all P0 components on by default), `nav`, `tokens`, `tokens_dark` (inlined `<style id="mt-tokens">`). Defaults in `_includes/modootoday/config.html`.
- Components: navigation (`_data/nav/*.yml`, `aria-current`), prev/next pagination, code-copy button (`assets/js/modootoday/code-copy.js`); `mt-*` classes for callout, badge, hero, CTA, card (features), tabs.
- `_includes/footer-custom.html` hook; i18n keys `nav.label`, `pagination.*`, `code.*`.
- Checker: rejects `@use`/`@forward`/`@supports selector()` in Sass and built CSS, `--x: $var` literals, undefined `var(--mt-*)`, invalid `modootoday:` settings and token values.
- Tests: theme CSS built with all/minimal/layers configs on both engines (`test/css_test.rb`).
- CI: github-pages job on Ruby 3.3.4 with the production gem set (github-pages 232, jekyll-include-cache 0.2.1, jekyll-octicons 14.2, nokogiri 1.16.7); `remote_theme:` site built by `actions/jekyll-build-pages@v1` and checked; Jekyll 4 on Ruby 3.2 and 3.4.

##### Changed
- `required_ruby_version` is now `>= 3.2`.
- `badges: false` in `modootoday:` is honoured (it was swallowed by `default: true`).


##### Removed
- `_sass/modootoday/{_tokens,_base,_components}.scss` (replaced by the new partials; `_sass/modootoday.scss` still imports everything).

#### Milestone 0.1

##### Added
- Gem-based Jekyll theme layout: `_layouts/{default,doc,twin,llms,llms-full}.html`, `_includes/{md-components,md-sections,head-custom}.html`, `_sass/`, `assets/`.
- Default stylesheet with CSS custom-property design tokens, light and dark (`prefers-color-scheme`) themes, callouts, status badges, sections, CTA buttons, tabs, focus-visible styles and a responsive doc layout.
- `assets/js/md-tabs.js`: Home/End keys, focusable panels (`tabindex="0"`), ids unique across several tab groups.
- `modootoday-check` executable (from the kit's `bin/check`): missing-front-matter error, unregistered alert type error, github-pages lockfile check now opt-in (`--github-pages[=VERSION]`), `--help`.
- Neutral example site (en/ko/ja) with agent-readable Markdown twins.
- Ruby tests (`test/check_test.rb`), jsdom tests (`test/tabs.test.js`), CI for the GitHub Pages stack and Jekyll 4, release workflow with RubyGems trusted publishing.

- md-components v1 amendments from the standards audit (66 fixtures in `test/fixtures/md`, built in-process by `test/build_test.rb`):
  - Alerts: case-insensitive types; standalone `<p>[!TYPE]</p>` (blank `>` line, body starting with code, list or heading); `[!TYPE]<br />` (trailing spaces).
  - Checker: case-insensitive markers, unregistered/empty/titled/formatted alerts and tab after `>` are errors, `<pre>`/`<code>` ignored when scanning build output; fence info string must be one language word; bare URL/e-mail autolinks, abbreviations and HTML comments forbidden; setext, nested, indented and commented `##` are errors; footnotes explicitly allowed.
  - `default` layout: `rel="alternate" type="text/markdown"` link to the twin and `rel="describedby"` link to the nearest `llms.txt`; example `llms.txt` files use llmstxt.org H2 link lists.

- Automatic twins and llms files: opt-in generator `plugins: [jekyll-theme-modootoday]` (`lib/`, Jekyll 3.9+/4, skipped by GitHub Pages safe mode) adds `<name>.md.txt`-equivalent twin pages and `llms.txt`/`llms-full.txt` per language; layouts `llms` and `llms-full` (with includes `md-raw-body`, `md-llms-pages`) generate those files from front-matter-only stubs on GitHub Pages. Example uses them.
- Checker `--twins`: stubs no longer required when the twin exists (plugin); clearer missing-twin hint; `twin: false`; `llms.txt` must start with an H1; `llms-full.txt` must contain every page body.
- `test/consumer_test.rb`: builds real consumer sites (theme gem with stubs, `--baseurl`, stub-less site with the plugin); CI builds the example with `remote_theme` pinned to the pushed commit.

##### Fixed
- Sections split only on top-level `<h2>`; an `h2` inside a quote, list or alert no longer injects `</section><section>` into it.
- Docs: alerts are a GitHub extension outside the GFM spec; the raw-HTML ban is about portability (GitHub renders `details`/`kbd`, strips others; kramdown passes all through), not "GitHub sanitising".
- Checker messages for `##` and alerts nested in quotes/lists explain why and what to use instead.
- `required_ruby_version` raised to 3.0 (the checker uses endless methods).
- Example: `sass.silence_deprecations: [import]` for Dart Sass; `llms.txt` per language generated instead of hand-written.
- Raw `<name>.md` copies in `_site` on GitHub Pages: caused by content files without front matter (rendered by `jekyll-optional-front-matter` and also copied). Front matter is now required and checked.

[Unreleased]: https://github.com/modootoday/jekyll-theme-modootoday/compare/v2.25.0...HEAD
[2.25.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.25.0
[2.24.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.24.0
[2.23.1]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.23.1
[2.23.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.23.0
[2.22.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.22.0
[2.21.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.21.0
[2.20.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.20.0
[2.19.1]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.19.1
[2.19.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.19.0
[2.18.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.18.0
[2.17.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.17.0
[2.16.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.16.0
[2.15.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.15.0
[2.14.1]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.14.1
[2.14.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.14.0
[2.13.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.13.0
[2.12.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.12.0
[2.11.2]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.11.2
[2.11.1]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.11.1
[2.11.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.11.0
[2.10.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.10.0
[2.9.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.9.0
[2.8.1]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.8.1
[2.8.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.8.0
[2.7.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.7.0
[2.6.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.6.0
[2.5.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.5.0
[2.4.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.4.0
[2.3.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.3.0
[2.2.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.2.0
[2.1.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.1.0
[2.0.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v2.0.0
[1.24.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.24.0
[1.23.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.23.0
[1.22.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.22.0
[1.21.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.21.0
[1.20.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.20.0
[1.19.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.19.0
[1.18.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.18.0
[1.17.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.17.0
[1.16.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.16.0
[1.15.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.15.0
[1.14.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.14.0
[1.13.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.13.0
[1.12.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.12.0
[1.11.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.11.0
[1.10.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.10.0
[1.9.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.9.0
[1.8.2]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.8.2
[1.8.1]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.8.1
[1.8.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.8.0
[1.7.1]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.7.1
[1.7.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.7.0
[1.6.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.6.0
[1.5.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.5.0
[1.4.1]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.4.1
[1.4.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.4.0
[1.3.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.3.0
[1.2.3]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.2.3
[1.2.2]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.2.2
[1.2.1]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.2.1
[1.2.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.2.0
[1.1.1]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.1.1
[1.1.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.1.0
[1.0.0]: https://github.com/modootoday/jekyll-theme-modootoday/releases/tag/v1.0.0
