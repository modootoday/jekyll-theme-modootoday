---
nav_order: 20
title: Configuration
description: Every site-wide setting under the modootoday key in _config.yml, with its default value, what it changes and the page that explains it in full.
sections:
  - keys
  - new-window
  - head
  - i18n
  - registry
last_modified_at: 2026-12-30T11:01:25+00:00
---
# Configuration

Everything is optional. Settings live under one `modootoday:` key so they never clash with other plugins.

## Keys

```yaml
modootoday:
  color_scheme: auto  # auto | auto-dark | auto-light | light | dark
  components: [callout, badge, cta, card, tabs]
  tokens: {primary: "#4f46e5", radius: "0.5rem"}
  nav: main
```

A description that starts with a release number in bold marks a key, or the newest form of an older one (such as `edit_url: auto`), that is new in the release that added it; a site pinned to an older gem does not have it yet. The key marked **1.8** is `llms`. The keys marked **1.7** are `heading_anchors`, `og_image`, `pwa`, `edit_url`, `feedback`, `build_link`, `banner` and `print`; the keys marked **1.11** are `color`, `view_transitions`, `embed_consent` and `preset`; the keys marked **1.13** are `feed`, `tabs_sync`, `zoom`, `reading_progress` and `content_visibility`; the keys marked **1.14** are `robots`, `translation_lag`, `webmcp` and `marketplace`; the key marked **1.16** is `comments`; the key marked **1.20** is `versions`; the **1.21**, **1.22**, and **1.23** forms extend `print`; the key marked **1.24** is `backlinks` (plus opt-in extensions to `search` and `marketplace`); the key marked **2.2** is `analytics` (plus `asset_version: hash` CSS hashing and `search.engine: pagefind`); the keys marked **2.5** are `ai_search` and `indieweb`; the key marked **2.8** is `doc_reading_time` (plus opt-in extensions to `page_actions` and `feedback`); the keys marked **2.9** are `link_preview` and `backlinks_graph`; the keys marked **2.10** are `search.hybrid` and `code_run`. **2.11** adds `content_signal` on `layout: robots`, `layout: tdmrep`, offline `search-vec.json` generation (`--search-vectors` / `--emit-vectors`), precompiled CSS bundling, 9 feature CSS sheets, and 30-locale JS labels. **2.12** fixes `doc_reading_time` placement ordering after `sections.html` (and `.mt-summary` when present), ships classic-Pages-safe `SKILL.md.txt`, and adds `modootoday-check --aaa` with `>= 2.12.0` starter stub sync. **2.13** adds `modootoday-stubs --image-dims`, `css: compact`, universal `summary:`/`sources:`, MCP `2026-07-28` + SEP-2640, WebMCP dual-binding, collapsible `c: filetree`, `backlinks_graph: global`, inline static MathML, and native Rust `c:` sections. **2.14** adds `modootoday.comments` `provider: bluesky | mastodon`, deterministic `modootoday-stubs --shortlinks` (`/s/<id>/`, `short_id:`, `"Copy short link"`), OpenAPI 3.2 (`QUERY`, `itemSchema`, tag hierarchy), A2A Agent Card v1.0 (`supportedInterfaces`, `signatures`), Rust `_data/image_dims.yml` & native `c:` section wiring, and 32-locale `backlinks-global` i18n. **2.15** adds opt-in `code_annotations`, Track B `TransformBridge` `image_dims`/`baseurl`/`page_url`/`code_annotations` forwarding, 5 extra Rust standalone `c:` sections & `/s/<id>/` shortlink redirects, declarative edge headers (`script/edge/headers.mjs`), `layout: bot-auth`, and MCP Apps `ui://` metadata (`script/mcp/lib/apps.mjs`). **2.16** adds opt-in `code_line_numbers`, `[!code title:...]` and `[!code word:...]`, standalone Rust `code_annotations`/`code_line_numbers`/shortlink pruning & i18n/`pricing`/`linkcards`/`params`/`gallery` parity, RFC 9842 `Use-As-Dictionary`, A2A RFC 8785 JCS/JWS verification, `modootoday-stubs --ide`, progressive CSS Carousel, `--csl=chicago`, and safer `ipynb` outputs. **2.17** adds `[!code start:N]`, `c: tabs` + `[!code title:...]` compatibility, `page_actions.open_in` `gemini`/`grok`, opt-in zero-tracking `doc_feedback`, standalone Rust final 5 static `c:` sections, offline OpenSSL A2A JWS verification, and strict MCP edge `Origin`/`MCP-Protocol-Version`/`MCP-Session-Id` validation. **2.18** adds zero-JS `[!code collapse]`/`[!code collapse:<label>]`/`[!code collapse:end]`, clean diff/collapse copy (`extractCodeText`), `PillarUx::FEATURE_KEYS` coverage (`code_annotations`, `code_line_numbers`, `doc_feedback`), `dup_attrs.rb`, `rake fix`/`script/ci/fast-gate`, MCP `2026-07-28` cache hints + weak `ETag`/`304`, CSS `reading-flow: grid-rows`/`::target-text`, and standalone Rust `--theme-shell` `webmcp`/`doc_feedback`/`open_in` parity. [Migrate and upgrade](upgrade.md#upgrading) lists what each release added.

| Key | Default | What it does |
|---|---|---|
| `badges` | `true` | Shows status code spans as badges. `false` keeps them as code. |
| `code_theme` | `theme` | Code block colors: the theme's (`theme`) or GitHub's (`github`). See [Code colors](customize.md#code-colors). |
| `code_annotations` | `false` | **2.15** Opt-in syntax-preserving code line annotations with zero JavaScript (`_includes/modootoday/markdown/code/annotations.html`, Rust `TransformRequest` parity). Scans trailing comments (`//`, `#`, `--`, `/* ... */`, `<!-- ... -->`, plain or Rouge `<span class="c...">`) inside `<pre class="highlight"><code>...</code></pre>` for `[!code ++]`, `[!code --]`, `[!code highlight]`, and `[!code focus]`. **2.16** Also supports `[!code title:<label>]` (frame header `.mt-code-title` on line 1) and `[!code word:<term>]` (text-node-only `<mark class="mt-cw">`) plus standalone Rust config/cache support. **2.17** Also supports `[!code start:<N>]` (`1..999999`, zero-JS `data-mt-ln` + CSS `attr(data-mt-ln)`) and `[!code title:...]` inside `c: tabs`. **2.18** Adds zero-JS `[!code collapse]` / `[!code collapse:<label>]` / `[!code collapse:end]` (`<details class="mt-code-collapse">`), clean diff/collapse clipboard copy (`extractCodeText` omits `.mt-cl-del` and summary labels), shared corpus `test/fixtures/code-dx/cases.json`, and `PillarUx::FEATURE_KEYS` tracking. See [Code annotations](../recipes/docs/code-annotations.md). |
| `code_line_numbers` | `false` | **2.16** Opt-in zero-JS CSS counter line numbers for fenced code blocks (`_includes/modootoday/markdown/code/lines.html`, Rust `TransformRequest` parity). Adds `mt-code-lines` to `<pre class="highlight ...">` and renders non-selectable line numbers via `.mt-cl::before` (light, dark, and `forced-colors: active` safe). See [Code annotations](../recipes/docs/code-annotations.md). |
| `code_run` | `false` | **2.10** Opt-in sandboxed JavaScript console runner (`[data-code-run]`, `content/code-run.js`). Zero iframe or execution on load; Run creates `<iframe sandbox="allow-scripts" referrerpolicy="no-referrer">` (no `allow-same-origin`) with Trusted Types `modootoday-code-run`, `3000ms` timeout, `textContent`-only output inside `role="status"`, and Stop/Clear/Escape controls. |
| `color` | none | **1.11** Three color inputs: `accent` (a `#hex` color), `neutral` (`neutral`, `warm` or `cool`) and `contrast` (`standard` or `more`). See [Brand tokens](../recipes/brand-tokens.md#three-color-inputs). |
| `color_scheme` | `auto` | Light or dark mode. `auto` follows the device; `auto-dark` and `auto-light` pick a start; `light` and `dark` fix one. |
| `components` | all | Limits which component CSS and JS the site ships. |
| `css_layers` | `false` | Wraps the theme CSS in `@layer mt.*`. |
| `nav` | `main` | The menu file in `_data/nav/`. An entry with `items:` becomes a group. |
| `sidebar` | `auto` | Side menu on `doc` pages: `auto` when the menu has groups, `true` always, `false` never. |
| `tabs_sync` | `false` | **1.13** Tab groups that share a `group:` key always switch together on their page. `page` also switches groups that have the same tab names; `true` does that too and remembers the reader's pick on later pages of the site, in the browser's local storage. See [Tabs](../components/index.md#tabs). |
| `page_actions` | `true` | A menu to copy the page or view it as Markdown. `false` turns it off. **2.8** Also accepts `{open_in: [claude, chatgpt, perplexity]}` (**2.17** adds `gemini` and `grok`) to emit static "Open in AI" links targeting the page's absolute Markdown twin URL (`rel="noopener noreferrer" target="_blank"`, zero JS). **2.14** Shows a "Copy short link" button (`page_actions.copy_short`) whenever `site.data.shortlinks[page.url]` exists (generated by `modootoday-stubs --shortlinks` using front matter `short_id:` or URL SHA-256). **2.18** Standalone Rust `--theme-shell` renders matching `open_in` links (`claude`, `chatgpt`, `perplexity`, `gemini`, `grok`). |
| `view_transitions` | `true` | **1.11** Crossfades between pages of the site in browsers that support it, keeping the header and the sidebar in place. Readers who ask for less motion get none. `false` turns it off. |
| `embed_consent` | `false` | **1.11** `true` shows each embed as a link that names the other site. The frame, and anything that site sets, loads only when the reader selects it; without JavaScript the link opens the source. |
| `preset` | none | **1.11** One of five looks, each one extra stylesheet; your `tokens` and stylesheets still win. [Presets](customize.md#presets) compares them and links the starter demos that use each. `studio`: square corners, larger and lighter headings, a narrower text column, a text-link primary action. `editorial`: serif headings for Latin scripts, a paper background, an underlined primary link. `product`: rounder corners, heavier and tighter headings a step larger, a brand-filled primary button. `terminal`: monospace headings for Latin scripts, small corners, a wider text column, gray surfaces. `stage`: starts dark unless `color_scheme` is set, heavy uppercase headings, a brand-filled primary button. Not the same as the `preset:` front matter of a `layout: directory` page, which picks a directory kind. |
| `tokens` | theme values | Changes theme colors and other design tokens. On a strict CSP site, use the [token bridge](customize.md#token-bridge). |
| `tokens_dark` | theme values | The same for dark mode only. |
| `site_css` | none | Your own stylesheets, such as `[/assets/css/site.css]`, loaded after the theme's. See [Brand tokens](../recipes/brand-tokens.md). |
| `preload` | none | Files the browser should fetch early, such as fonts: a list of `{href, as, type}`. |
| `scripts` | none | Your own JavaScript modules, loaded only on pages that name them with `script:` or contain their `element` (a widget). See [Module scripts and posters](customize.md#module-scripts-and-posters) and [Widgets](../recipes/figures/widgets.md). |
| `search` | none | Header search settings: how much text is indexed, `headings` anchors, per-language shards and how queries match. **2.10** Also accepts `hybrid: true` (default `false`, emits `data-search-hybrid="1"`) to lazily load `chrome/search/hybrid.js` for offline BM25F (`k1=1.2`, `b=0.75`) plus optional `search-vec.json` cosine similarity (falling back cleanly to BM25F + bigram overlap when absent). See [Search](../recipes/search.md). |
| `webmcp` | `false` | **1.14** Experimental opt-in WebMCP (W3C WebML CG draft, Chrome Origin Trial): adds declarative attributes on `.mt-search-form` and (**2.7**) filter (`filter_items`), subscribe (`subscribe_updates`), and API playground (`api_request`) forms, plus registers a read-only `search_site` tool (**2.13** dual-binding `document.modelContext ?? navigator.modelContext` with optional `waitForToolsUntil`; `search.js` lazy-import guard widened). **2.18** Standalone Rust `--theme-shell` reads `modootoday.webmcp` into `BuildConfig` and `SectionCtx.webmcp`. `Permissions-Policy: tools=()` requires edge headers outside raw GitHub Pages. |
| `ai_search` | off | **2.5** Opt-in BYO Ask-AI facade (`endpoint`, optional `max_chunks`, `model`). Disabled by default (zero bytes and zero network calls on load); `endpoint` must use `https://` with no embedded userinfo or control chars. See [AI search and API playground](../recipes/standards/ai-search-and-playground.md). |
| `twins` | stubs | How each page's Markdown copy is published; `source` uses pages without front matter. See [AI agents](agents.md). |
| `llms` | default | **1.8** `llms.txt`, `llms-full.txt` and (**1.14**) section shard settings: `group_by: nav` groups and orders pages by the nav file, `shards:` lists section shards under `## Sections`, `optional:` adds an `## Optional` section, and `false` turns plugin generation off. See [llms.txt](agents.md#llmstxt). |
| `aliases` | none | Extra URLs for agents: `md: true` adds `/<page>.md`, `html: true` redirects `/<page>.html`. See [URL aliases](agents.md#url-aliases). |
| `marketplace` | none | **1.14** Static Agent Marketplace `0.1.0-draft` generator settings: `source` (`skills` or `marketplace`), `input` (for example `_marketplace`), `base` (default `/.agent-marketplace/`, never under `/.well-known/` or `/.claude-plugin/`), `pages`, `site_url`, `marketplace`, `version`, `license` and `lock`. Run `modootoday-marketplace SRC --write` before Jekyll. See [Static Agent Marketplace](agents.md#static-agent-marketplace). |
| `records` | none | One page for each entry of a `_data` file. See [Generated pages](../recipes/generated-pages.md). |
| `seo` | `true` | `false` removes the built-in canonical, `hreflang` and Open Graph tags. |
| `robots` | none | **1.14** Site-wide snippet defaults, such as `{image_preview: large}`. Front matter `robots:` overrides it per page. See [Snippet controls](#snippet-controls). |
| `hreflang` | follows `seo` | `true` keeps the `hreflang` links when `seo: false`, for sites that use `jekyll-seo-tag`. |
| `schema` | on when `url` is set | Adds schema.org structured data. `false` turns it off; `strict` defaults to `true` in **2.0** (nested object problems are errors; `--no-strict-schema` or `strict: false` opts out during migration). See [Structured data](structured-data.md). |
| `languages` | none | The site's language codes, such as `[en, ko]`, used for `hreflang` and the language menu. The `hreflang` links also need `url:`. |
| `full_languages` | none | Languages that translate every page, such as `[ko, ja]`. `modootoday-check --i18n-pages` warns about missing pages. |
| `lists` | none | `{link_chips: true, titled_items: true}` turns link-only lists into chips and `**Title**:` items into titled items. |
| `heading_anchors` | `false` | **1.7** `true` ends each `##` and `###` heading of a doc or post with a link to itself, shown on hover and focus and always on touch screens. |
| `zoom` | `false` | **1.13** `true` lets a reader open each photo or screenshot that stands alone in its paragraph or figure larger, in a popover, with no script. Front matter `zoom:` sets it for one page. See [Figure](../components/index.md#figure). |
| `language_switcher` | none | A language menu in the `header` (globe button) or the `footer` (list of names). |
| `translation_lag` | `false` | **1.14** Show a warning notice (`data-nosnippet`) on translated pages whose `source_rev` trails `_data/source_revs.yml` (written by `modootoday-stubs --source-revs`). See [Translate your site](translate-site.md). |
| `versions` | none | **1.20** Opt-in versioned docs: `{current, list, switcher, noindex_older, search_older}`. Each `list` item takes `{id, path}` and optional `label`, `status` (`current`, `maintenance`, `eol`, `preview`), and `nav` (per-version `_data/nav/<name>.yml`). Adds a header or sidebar switcher, `data-nosnippet` notices for non-current versions, default `noindex` and sitemap exclusion for older versions, and scoped `search.json` (`include.version`). |
| `og_image` | none | **1.7** (the map form) Default image for link previews: a path, or `{path, alt, width, height}`, which adds the image's text alternative (`og:image:alt`) and size. A page's `image:` wins, then its hero image or poster; a page's `image.alt` or `image_alt` names its own. |
| `feed` | on when `/feed.xml` exists | **1.13** Links the site's feed in the head of every page (`/feed.xml`, or `/<lang>/feed.xml` on pages of a language that has one), as Atom, or as RSS for a `layout: podcast-feed` page, and adds a Subscribe link to blog indexes without `category` or `tag`. It does not write the feed: a `feed.xml` page with `layout: feed` writes it, with no plugin (see [Authors and feeds](../layouts/blog-news/index.md#authors-and-feeds)). Use that page or `jekyll-feed`, not both, since both write `/feed.xml`. Unset, the link appears once that page is in the build; `true` links it always, `false` never. |
| `logo` | none | `brand` shows the theme's mark before the site title; a path shows your own image. |
| `favicon` | none | `brand` uses the theme's mark as the site icon; a path uses your own icon. |
| `pwa` | off | **1.7** `enabled: true` links a web app manifest built from the site title, `theme_color` and the brand mark, so browsers can install the site, and registers a service worker for offline reading; `precache:` lists more site paths to keep (a page can add itself with front matter `pwa: precache`); `shortcuts:` and `screenshots:` add the app icon's menu and the install dialog's pictures; `push:` (**1.20**) adds opt-in BYO Web Push (`vapid_public_key`, `subscribe_url`, optional `unsubscribe_url`) paired with `c: push`. `enabled: kill` ships a worker that removes itself. See [Installable site](../recipes/pwa.md). |
| `header` | `{compact_title: true}` | `compact_title: false` keeps the site name beside the logo on phones. |
| `csp` | none | `strict` loads the early theme script from a file instead of inline. |
| `asset_version` | `theme` | What `?v=` adds to theme file URLs: `theme` the version, `build` also the commit, `hash` (**2.0** ESM, **2.2** CSS) per-file content hash from `_data/esm_manifest.json` and `_data/css_manifest.json` (fallback to `theme`), `false` nothing. See [Performance](performance.md#versioned-asset-urls). |
| `viewport_fit` | `cover` | `auto` keeps the page clear of a phone's notch. See [Accessibility](accessibility.md#settings). |
| `theme_color` | page background | Browser bar color: one `"#hex"`, `{light: "#hex", dark: "#hex"}`, or `false` for none. |
| `edit_url` | none | **1.7** Start of the "Edit this page" link URL, ending in `/`; or `auto`: the repository, branch and folder GitHub Pages builds from (below). |
| `doc_feedback` | `false` | **2.17** Opt-in, zero-JS, zero-tracking documentation feedback bar (`<aside class="mt-feedback">`, rendered before `page-meta.html` in `_layouts/doc.html`, hidden in print). Defaults to `false` (no output change). Accepts `false`, `true` (warns if neither `repo` nor `url` is set), or `{repo: "owner/repo", labels: [...], url: "https://..."}` (strict `owner/repo` without `.`/`..`, HTTPS URL without userinfo/whitespace/control chars, max 10 labels x 50 chars). Set front matter `doc_feedback: false` to hide it on one page. **2.18** Standalone Rust `--theme-shell` renders matching `.mt-feedback` markup, and `PillarUx::FEATURE_KEYS` tracks `doc_feedback`. |
| `feedback` | off | **1.7** A row under the page, a map (example under Head and SEO): `issues` is `auto`, a repository's issues URL such as `https://github.com/OWNER/REPO/issues`, or `false`, and adds a link to report an issue; `helpful` is `true` or `false`, and `true` adds a question with two answers on whether the page helped, which needs `issues`; `discuss` is an http(s) URL, such as the repository's Discussions page, and adds a link to it; `labels` is a list of label names given to the prefilled issues. **2.8** Also accepts `endpoint:` (`https://` only, allows `helpful: true` without `issues:`) and `comment:` (`true` or `false`) for progressive tracker-free JSON feedback (`feedback.js`, static links remain as no-JS fallback). Front matter `feedback: false` hides the row on one page. |
| `analytics` | off | **2.2** Opt-in cookieless analytics (`provider: plausible\|umami\|cloudflare`, optional `src` and `integrity`; `domain` for Plausible, `website_id` and `src` for Umami, `token` for Cloudflare). External `https://` scripts emit `crossorigin="anonymous"` and require SRI `integrity`; self-hosted `/...` paths use `relative_url` without `crossorigin`. See [Analytics, forms, and previews](../recipes/standards/analytics-forms-preview.md). |
| `indieweb` | off | **2.5** Opt-in IndieWeb and Fediverse metadata (`fediverse_creator` `@user@host`, HTTPS-only `webmention` endpoint, optional `h_card: true`). Zero output when unset; emits `<meta name="fediverse:creator">` and `<link rel="webmention">` when configured. See [IndieWeb, slides, and charts](../recipes/media/indieweb-slides-and-charts.md). |
| `comments` | off | **1.16** Opt-in click-to-load comment facade (`provider: giscus`, `repo: OWNER/REPO`, `repo_id`, `category`, `category_id`; optional `mapping`, `strict`, `reactions_enabled`, `emit_metadata`, `input_position`, `lang`, `theme`, `discussion_url`). **2.14** Also supports scriptless `provider: bluesky` (optional `bluesky_handle`, `discussion_url`; per-page `bluesky_uri` or `comments_url`) and `provider: mastodon` (optional `mastodon_host`, `discussion_url`; per-page `mastodon_url` or `comments_url`) with zero scripts and zero requests on load (`createElement`/`textContent` only on click). Shown on `post` and `news-article` unless `comments: false`, or on any `doc` with `comments: true`. `giscus` requires explicit CSP exceptions (`script-src https://giscus.app`, `frame-src https://giscus.app`); see [CSP](../recipes/csp.md#comments). |
| `build_link` | `false` | **1.7** `true` adds "Built from" and the commit the site was built from, linked to it on GitHub. |
| `build` | `false` | **2.6** Opt-in dual-track build engine (`true` or `{index, nav_cache, diff_cache, markdown: kramdown\|native, transport: auto\|ffi\|cli, library, binary, strict}`). Uses precomputed `_data/build_index.json`, `baseurl`-aware `NavCache`, safe page-level diff and full `page.output` `OutputCache` (`.jekyll-cache/jekyll-theme-modootoday/v1/pages/`), and optional native `Fiddle` FFI (`jekyll_modootoday_transform_html` included) or `jekyll-modootoday` CLI execution. **2.7** adds pure-safe Rouge syntax highlighting, `flat_urls` `shard_depth` (`0..=2`), Search v2 shards (`emit_search`), `watch`, `jekyll-modootoday-native`, and 4-target release archives (`+ windows-x86_64`). **2.15** updates Track B `TransformBridge` to trigger on `_data/image_dims.yml` when HTML contains `<img `, forward `image_dims`, `baseurl`, `page_url`, and `code_annotations` to `jekyll_modootoday_transform_html`, and extends the standalone Rust engine with `filetree`, `details`, `quote`, `cta`, `timeline`, and `/s/<id>/` shortlink redirects. **2.16** adds `code_annotations` and `code_line_numbers` to standalone `BuildConfig` (config parsing, cache digest, and invalidation), `prune_shortlinks`, recursive `%252e%252e` decoding guards, 9-locale shortlink redirects, and native `pricing`, `linkcards`, `params`, and `gallery` `c:` renderers (`standalone/sections_showcase.rs`). **2.17** reorganizes standalone section renderers under `standalone/sections/` and adds the final 5 static `c:` components (`install`, `subscribe`, `tabs`, `accordion`, `split`) plus optional `subscribe_action`, `subscribe_method`, `subscribe_field`, and `tabs_sync` config/digest fields. See [Print, academic, and scale](../recipes/standards/print-academic-and-scale.md#4-dual-track-build-engine-and-native-workspace). |
| `archive` | none | Tag and category page URLs, such as `{tags: /tags/, categories: /categories/}`. Post footers link there; see [Posts and archives](../reference/api.md#posts-and-archives). |
| `mermaid` | off | Draws diagrams from ```` ```mermaid ```` blocks. See [Diagram and math loaders](../recipes/figures/loaders.md#built-in-loaders). |
| `diagrams` | `{dir: /assets/diagrams/, dark: true, source: details}` | Where the SVGs of [static diagrams](../recipes/figures/math-diagrams.md#static-diagrams) live, whether each has a dark twin, and whether the Mermaid source stays on the page. |
| `math` | off | Renders ```` ```math ```` and `$$` blocks with KaTeX in the browser, or with `mode: static` shows the MathML committed in `_data/math`. See [Math and diagrams](../recipes/figures/math-diagrams.md#static-math). |
| `external_links` | none | `new_window: true` opens links to other sites in a new window. See [Links that open a new window](#links-that-open-a-new-window). |
| `blog` | none | Blog settings, such as `per_page`. See [Blog and news](../layouts/blog-news/index.md#settings). |
| `authors` | `true` | `false` hides the bylines on posts and post cards; author data stays in `_data/authors.yml`. |
| `news` | none | News settings, such as `sections:` for the front page. See [Blog and news](../layouts/blog-news/index.md#settings). |
| `css` | `split` | `split` loads only the CSS a page uses; `bundle` loads one sheet with everything; (**2.13**) `compact` loads core, `modootoday-components.css`, optional layout bundle, and `modootoday-sections.css` only when section sheets are used. |
| `banner` | none | **1.7** `{text: "…", url: /path/, link: "Read more"}` shows an announcement bar on every page. Without `text`, `release: latest` announces the repository's latest release ("X.Y.Z is out." with its version, and a What's new link, a leading `v` of the tag dropped) from `site.github` at build time, or outside GitHub Pages from a `github:` map with `latest_release` (example under Head and SEO), and `release: {version, url}` does the same from the values given. A map kept in a second config file is passed to the checker too (`modootoday-check --config=_config.yml,<file>`). |
| `back_to_top` | `false` | `true` adds a Back to top link at the end of every page. |
| `backlinks` | `false` | **1.24** `true` lists build-time internal "Linked from" pages across `site.pages` and `site.posts` (zero JS, strict CSP clean). |
| `backlinks_graph` | `false` | **2.9** `true` renders an opt-in radial SVG backlinks graph (max 24 nodes, `createElementNS`, zero `innerHTML`/inline styles; requires `backlinks: true`). **2.13** `"global"` emits a capped site-wide graph (max 120 nodes, live filter, semantic fallback list) via dynamically imported `backlinks-global.js`. |
| `link_preview` | `false` | **2.9** `true` shows lazy hover/focus popovers for internal links on `doc` pages reusing `search*.json` (native `popover="manual"`, CSS-only positioning, zero `innerHTML`/inline styles). |
| `doc_reading_time` | `false` | **2.8** `true` shows reading time on `doc` pages (with Korean character-rate calibration at 400 chars/min; does not duplicate `post` or `news-article` headers). **2.12** Inserted after `sections.html` runs — immediately after `.mt-summary` when present, else immediately after `</h1>` — preserving `.mt-hero-lead`, `.mt-hero-plain`, and `<h1>` -> `.mt-summary` adjacency. |
| `reading_progress` | `false` | **1.13** `true` adds a thin bar along the top of the window that fills as the reader scrolls, drawn by CSS only and hidden from screen readers. Front matter `reading_progress: false` turns it off on one page. See [Reading progress](accessibility.md#reading-progress). |
| `content_visibility` | `false` | **1.13** `true` lets the browser skip drawing off-screen sections of long pages until the reader scrolls near them. See [Long pages](performance.md#long-pages). |
| `print` | `false` | **1.7** `true` adds a print stylesheet, loaded only for printing: it leaves out the header, menus, banner, update notice, install section and page footer links, prints black on white, prints every tab panel, adds each link's address after it, and keeps figures, code and tables on one page. A `details`, accordion or FAQ item prints only its summary unless a reader opens it first. **1.21** A map `{size: A4|Letter, footer: "..."}` (`size` defaults to `A4`; single-line `footer`, escaped in CSS) also enables paged extensions: page front matter `print: workbook` or `paper` (with optional `affiliations:` and `keywords:` alongside `author:`/`authors:` for `paper`), section `print: false` (screen only), `only` (print only; stays in HTML and Markdown twins, never secret), `{break: none}`, or `{page: landscape}`, expanded `details`/FAQ answers, and `---` as a print page break on styled pages. **1.22** Whenever `print` is enabled (`true` or a map), the `page-actions` menu also shows an opt-in "Print / Save as PDF" button (`print.js`, `data-mt-print-act`, works with or without a Markdown twin, hidden when JS or `window.print` is unavailable). **1.23** The map also accepts single-line `header: "..."` (suppressed on cover pages, same escaping rules as `footer`) and `pdf: true` (opts into the `>= 1.23.0` starter workflow two-pass PDF build), while pages accept `tables: [{index, caption}]` (semantic `<caption>` with `mt-t` counter) and `edition:`/`date:`/`author:`/`authors:` cover metadata on `print: workbook`. See [Print and PDF migration](../recipes/print-migration.md). Existing `print: true` output without `page-actions` is unchanged. |
| `loading` | `false` | `true` loads the spinner and skeleton styles on every page, for your own scripts. |
| `showcase` | off | `{enabled: true, style: bar, starter:, docs_url:, use_url:}`: on a starter's demo build, a bar (or with `style: pill` a floating pill) that links back to the theme's documentation. Set it in a demo-only config file. See [Starter demo showcase](../reference/showcase.md). |
| `chart` | off | `{enabled: true, src:, integrity:}`: a line holding only `chart:<type>` right before a table makes the table a chart figure, which your Chart.js (`src`) draws. See [Charts](../recipes/figures/charts.md). |
| `subscribe` | none | `{action: https://…}`: where the `c: subscribe` email form sends sign-ups. |

`modootoday-check` validates every key. The full list of stable names is in [Public API](../reference/api.md).

### More about some keys

- `color_scheme`: `auto-dark` and `auto-light` keep the toggle and remember the reader's choice; `light` and `dark` have no toggle. The starting scheme is printed in the HTML, so nothing flashes.
- `components`: `lists`, `bleed`, `terminal`, `visual`, `filter`, `table`, `table-stack` and `showcase` are always included. Their sheets reach only pages that turn them on with `lists:` or `hero: {checks: true}`, `bleed:`, `chrome: terminal`, `script:` or `poster:`, `filter:` or `filter_text:`, or `modootoday.showcase`, or have a table in the body. With a shorter list, add `figure-svg` next to `figure` to keep the SVG figure styles (dark tone, horizontal scroll, also the region around static math), and `diagram` to keep the light and dark swap of static diagrams.
- `nav`: previous and next links walk the file in order: a group's own page, then its items. Without that file the header reads `main` in `_data/navigation.yml`, then `header_pages` (a list of page paths, as in minima), then, on sites of up to 100 HTML pages, lists every top-level page (such as `/about/`) with a `title` (`nav_order` first, then by title; `nav: false` or `nav_exclude: true` leaves a page out). `nav: false` turns that last list off.
- `sidebar`: below 64rem it folds into a menu above the page. `sidebar: false` in front matter hides it on one page.
- `page_actions`: the menu appears on pages with a Markdown twin and offers View as Markdown, Copy page and Copy for AI (the source URL, then the Markdown). When `modootoday.print` is enabled, it also offers Print / Save as PDF (even on pages without a Markdown twin). When `site.data.shortlinks[page.url]` exists (**2.14**, generated by `modootoday-stubs --shortlinks` with optional front matter `short_id:`), it also offers Copy short link. `page_actions: false` in front matter turns it off on one page; leave `page-actions` out of `components` to drop it entirely.
- `search.palette`, `schema.strict`, `layout: speculation-rules`: opt-in **1.17**/**1.19** features enabled live on this docs site (`docs/_config.yml` and `docs/speculation-rules.json`).
- `tokens`, `tokens_dark`: the values go into an inline `<style>`.
- `site_css`, `preload`: `site_css` sheets get the same `?v=` query as the theme sheets. A `preload` `href` is a site path and `as` is one of `font`, `image`, `style`, `script`, `fetch`; fonts and fetches add `crossorigin`, and no `?v=` query is added. Front matter `site_css:` and `preload:` add more on one page.
- `scripts`: each entry is `{src, css, preload, element}` with site paths: `src` a `.js` file, `css` a sheet, `preload` the modules to `modulepreload`, `element` the custom element it defines (lowercase with a hyphen, not `mt-`, one entry per element), which `c: widget` and `widget:` place.
- `aliases`: `modootoday-stubs --aliases` writes the stub files and `modootoday-check --aliases` checks them. `md` is not available with `twins: source`.
- `records`: each set takes `{data, key, dir, permalink, layout, title, description, facts, labels, body, lang}`. `modootoday-stubs --records` writes the pages and `modootoday-check` checks them.
- `schema`: the graph takes `publisher`, `search_url`, `layouts` and `faq`.
- `languages`: the header site title links to the page language's home (`/<lang>/`) when it exists.
- `lists`: on plain sections and pages, a list of links only becomes `ul.mt-chips` and an item starting with `**Title**:` gets `strong.mt-item-title`. The optional `lists` sheet styles them (and `hero: {checks: true}`) and is linked only where used.
- `heading_anchors`: the link is `a.mt-anchor` at the end of the heading, after its text, named "Link to section: [heading]" in the page language; it needs no script. Headings in component sections (`c:`) stay as they are, and the table of contents, search and the Markdown twins do not change. A `components` list keeps it only when it names `anchor`. The optional `anchor` sheet styles it and is linked only where used.
- `language_switcher`: each link goes to this page's translation, or that language's home page. The header menu's globe button shows the current language code (`EN`, or `ZH-CN` and `ZH-TW` when two listed languages share a base), keeps the same width however many languages there are, and nothing renders with fewer than two. The menu opens without JavaScript; `menu.js` adds Esc, arrow keys and closing on an outside click.
- `logo`, `favicon`: the `brand` mark is drawn in `currentColor` (the `brand` token, so it follows light and dark); the `brand` logo is the plain hexagon below 48 px, where its lettering cannot be read; your own logo image is decorative (`alt=""`). Override `modootoday/brand/logo.html` to draw something else. The `brand` favicon links an SVG, a 32 px PNG and an Apple touch icon.
- `header`: on screens narrower than 30rem (480 px), a site with a `logo` shows only the logo in the header. Screen readers still read the site name. Without a `logo` the name always shows.
- `diagrams`: a page lists its diagrams in front matter `diagrams:`, one entry per ```` ```mermaid ```` fence. `dir` is a site path; `dark: false` uses one SVG per diagram, darkened like other `.svg` figures; `source: none` drops the fence from the HTML.
- `mermaid`, `math`: the settings are `{enabled: true, src:, integrity:, theme: auto}` and `{enabled: true, engine: katex, src:, css:, integrity: {js:, css:}, auto_render_src:, auto_render_integrity:, inline: false}`, and they load only on pages with a block. `src` is a version-pinned https URL with an SRI `integrity` hash, or a path on your site. `inline: true` also renders `$…$`. `base: /assets/vendor/katex/` stands for `src`, `css` and `auto_render_src` of a self-hosted copy of KaTeX's `dist/` folder. `mode: static` (default `client`) loads no script: each block (**2.13**: and single-line `$…$` inline formula outside code, `$$` blocks, `\$`, and currency) is replaced by the matching entry of `_data/math/<key>.yml`, which `modootoday-check SRC --math` lists and `script/figures/math.mjs` writes; it needs no `enabled`, `src` or `integrity`, and `enabled: false` turns it off. A CDN adds its origin to `script-src` (math also to `style-src` and `font-src`) and sends visitors' IP addresses to it.
- `chart`: `src` is Chart.js 4 (`dist/chart.umd.min.js`) with the same URL and `integrity` rules; it and the theme's chart module load only on pages with a chart. Without `src` charts stay tables.
- `banner`: the bar sits under the skip link.
- `loading`: pages that use the spinner or skeleton in Markdown load the sheet on their own.

## Links that open a new window

Opening a new window is opt-in. Set it per link or for every external link (a link that does not start with the site's `url:`).

```yaml
# _config.yml: every external link
modootoday:
  external_links:
    new_window: true
    icon: true        # false hides the arrow
```

```yaml
# per link: nav items, cards, buttons, link cards, directory items, pricing cta, footer links
- {title: "Status page", url: "https://status.example.com", new_window: true}
- {title: "Forum", url: "https://forum.example.com", target: _blank}
```

```markdown
[Release notes](https://github.com/modootoday/jekyll-theme-modootoday/releases "new-window")
```

Each such link gets `target="_blank"`, `rel="noopener noreferrer"`, a small arrow drawn in CSS, and a hidden hint ("opens in a new window", translated into the page language) that screen readers read through `aria-describedby`. There is no script, so a strict Content Security Policy keeps working. `new_window: false` on a link turns it off even when the site setting is on.

## Head and SEO

With `url:` set, every page gets a canonical link and Open Graph tags; no plugin is needed. The home page, and a page whose title is the site title, print the site title once in `<title>`, `og:title` and the JSON-LD page name; other pages read "Page · Site". With `languages:` and `url:` set, pages that exist in several languages link each other with `hreflang`; without `url:` there are no `hreflang` links, because they need full addresses. Posts pair by a shared `ref:` or `translation_key:`, else by file name: `2026-10-01-release.md` in the site language and `2026-10-02-release-ko.md` with `lang: ko`. `og:locale` names the territory (`en_US`, `ko_KR`; a code with a region such as `pt-BR` keeps it), and `og:locale:alternate` lists the page's other languages. GitHub Pages fills in `url` when `_config.yml` leaves it out; set it for any other build. A sitemap is an opt-in plugin that GitHub Pages allows (`jekyll-sitemap`, kept default in 1.x); for reciprocal `xhtml:link` hreflang alternates, `<image:image>`, and automatic exclusion of `noindex` and localized error pages without leaving GitHub Pages, use a `sitemap.xml` stub with `layout: sitemap` instead. The Atom feed needs no plugin (the `feed` key above):

```yaml
url: https://example.github.io
modootoday:
  languages: [en, ko]
  edit_url: https://github.com/OWNER/REPO/edit/main/docs/
plugins: [jekyll-remote-theme, jekyll-sitemap]
```

The feedback row takes a map; every key is optional:

```yaml
modootoday:
  feedback:
    issues: auto        # or https://github.com/OWNER/REPO/issues, or false
    helpful: true       # true or false; needs issues
    discuss: https://github.com/OWNER/REPO/discussions
    labels: [docs, feedback]
```

Each feedback link opens a prefilled GitHub form: the issue title is the page title ("Helpful: " or "Not helpful: " before it for the two answers), and the body is the page URL. The theme adds no script and sends nothing: a reader's browser makes no request until they click, and GitHub asks them to sign in before anything is filed. Labels apply only when the reader may label issues in that repository, and a label that does not exist is ignored.

`edit_url: auto`, `build_link: true` and `feedback.issues: auto` read `site.github`, which GitHub Pages fills in from the repository it builds; the link is left out when the repository or commit is unknown. Elsewhere add the `jekyll-github-metadata` plugin, or set a `github:` map in `_config.yml` with `repository_url`, `source: {branch, path}` and `build_revision`, which stands in for it; `modootoday-check` warns when none of these is there. An explicit `edit_url` URL always wins over `auto`. When GitHub Pages cannot read the repository's Pages settings (a build outside GitHub, or without a token), `source` falls back to the `gh-pages` or `master` branch at the root, so set the URL by hand there.

Outside GitHub Pages the `github:` map looks like this. `source.path` is the site's folder in the repository, with a leading slash and no trailing one: `/` for the root, `/docs` for a `docs` folder. Every key is optional; a link whose value is missing is left out.

```yaml
github:
  repository_url: https://github.com/OWNER/REPO
  source:
    branch: main
    path: /docs  # / for the repository root
  build_revision: 0123456789abcdef0123456789abcdef01234567  # the full commit SHA, for build_link
  latest_release:  # for banner: {release: latest}
    tag_name: v1.2.0
    html_url: https://github.com/OWNER/REPO/releases/tag/v1.2.0
```

To use `jekyll-seo-tag` instead, set `seo: false` and put the jekyll-seo-tag `seo` tag in `_includes/head-custom.html`. A page can show its date with `last_modified_at:` in front matter, which [`modootoday-stubs --last-modified`](#last-updated-from-git) can write from git. The first breadcrumb shows the home page `short_title:` (front matter) when set, otherwise its `title`. Strict Content Security Policy: see [CSP](../recipes/csp.md).

### Snippet controls

A page sets how search results quote it with `robots:` in front matter. The theme prints one `<meta name="robots">` from it, together with `noindex: true`; with neither there is no tag. Only directives search engines document are printed: `noindex` (or `index: false`), `nofollow`, `noimageindex`, `notranslate`, `indexifembedded`, `none`, `all` (each `true` to print it), `nosnippet`, `max_snippet` (characters; `0` is no snippet, `-1` no limit), `max_image_preview` (`none`, `standard` or `large`), `max_video_preview` (seconds, `-1` no limit), `noarchive` and `unavailable_after` (a date). Google's AI Overviews and AI Mode follow the same controls. `modootoday-check` reports any other key or value, such as `noai`, which no search engine documents (adr:modootoday/20261217004808).

```yaml
---
title: Release notes
robots: {max_snippet: 160, max_image_preview: large, unavailable_after: 2027-06-30}
---
```

For every page of a folder, put the map in `defaults:`. Site-wide, `modootoday.robots.image_preview` (`none`, `standard` or `large`, unset by default) prints `max-image-preview:<value>` unless a page sets `robots.max_image_preview` (or `false` to leave it out). To keep only part of a page out of snippets, add `nosnippet: true` to a `sections:` entry, which adds `data-nosnippet` to that `<section>`; theme chrome outside the article body (translation notes, showcase banners, page actions and feedback, sidebars and tables of contents) also marks its text with `data-nosnippet` on `<span>`, `<div>` or `<section>` elements. Page bodies stay plain Markdown, so that attribute cannot be written directly in Markdown.

### Summary and sources

Two front matter keys help answer engines and readers who skim. `summary:` is a one-line answer printed under the header of any supported content layout (**2.13**: `doc`, `detail` covering `project`/`case-study`/`job`/`event`/`episode`/`record`, `directory`, `reference`, `course`, `book`, `changelog`, `glossary`, `roadmap`, `feature`, `download`, `pricing`, and `legal`; `answer.rb` `SUPPORTED` also includes `status`), in a block labeled "Summary". `sources:` lists what the page draws on, printed at its end (before detail/feature CTAs) as a numbered Sources section: each item is a `{title, url}` map (the title is linked when the URL is an `http(s)` address or a site path) or a plain string. Duplicate emission is skipped when body content already contains `mt_mark_summary` or `mt_mark_sources`. Both are escaped and printed as text. The summary also becomes `abstract` in the JSON-LD and the sources `citation`; the page's Markdown twin and `llms-full.txt` start with the summary as a quoted line and end with the Sources list. News articles keep printing `sources:` in their end notes, now also as `citation`. `modootoday-check` reports a summary that is not text (and warns past 300 characters) and sources that are not a list of strings or maps with a valid `url` (adr:modootoday/20261217053059).

```yaml
---
title: Install the theme
summary: Add the gem to your Gemfile, set theme in _config.yml and build; GitHub Pages users set remote_theme instead.
sources:
  - {title: GitHub Pages dependency versions, url: "https://pages.github.com/versions/"}
  - {title: Install the theme, url: /guides/install/}
  - Jekyll documentation, "Themes", 2026
---
```

Search engines need none of this to show a page, and Google says its AI features use no special markup. Research on generative engines found that cited sources, quotations and figures made pages more visible in AI answers, so the keys help you write that way.

### robots.txt and AI crawlers

A `robots.txt` stub at the site root with `layout: robots` writes the file from front matter. `ai:` picks an AI crawler policy:

| `ai:` policy | Disallows |
| --- | --- |
| `allow-all` (default) | No AI crawler. |
| `block-training` | The crawlers that gather training data: `GPTBot`, `ClaudeBot`, `Google-Extended`, `Applebot-Extended`, `CCBot`, `meta-externalagent`, `Amazonbot`, `Bytespider`, `AI2Bot`, `Webzio-Extended`. |
| `block-all-ai` | Those, and also the AI search and answer crawlers and the fetchers a user starts: `OAI-SearchBot`, `ChatGPT-User`, `Claude-SearchBot`, `Claude-User`, `PerplexityBot`, `Perplexity-User`, `meta-externalfetcher`, `Amzn-SearchBot`, `Amzn-User`. |

Fetchers a user starts, such as `ChatGPT-User`, `Perplexity-User`, `meta-externalfetcher` and `Amzn-User`, may not follow robots.txt, by their operators' own account; robots.txt asks and does not enforce. No preset blocks Googlebot or Applebot, so search results are unchanged; blocking an AI search crawler can keep the site out of that service's answers. `disallow:` lists paths no crawler may fetch, `sitemaps:` lists sitemap paths or URLs (by default `/sitemap.xml` when `jekyll-sitemap` is a plugin; `false` for none; a path needs `url:`, and `modootoday-check` warns when the line is left out for want of it), and anything in the body is added at the end (adr:modootoday/20261217005009).

```yaml
---
layout: robots
ai: block-training
usage_ai_training: true
content_usage: {train_ai: "n", search: "y"}
schemamap: /schemamap.xml
disallow: [/drafts/]
---
```

**1.14 AI usage preferences (`adr:modootoday/20261219144502`):** `modootoday.robots` also accepts `bing_grounding` (`allow`, `disallow`, `disallowextended`) and `bing_training` (`disallow`) ahead of Bing's February–March 2027 `NOARCHIVE` transition (overridable or suppressible with `false` per page via front matter `robots:`). `layout: robots` emits `User-agent: __usage_ai-training` by default in `block-training` and `block-all-ai` (override with `usage_ai_training: true|false`), optional IETF `aipref` `content_usage:` (`train_ai`, `ai_use`, `search` with `"y"`/`"n"`), and optional `schemamap:` for NLWeb Schema Feeds. HTTP `Content-Usage` response headers require an edge proxy outside raw GitHub Pages.

Crawlers read robots.txt only at the root of a host, such as `https://example.com/robots.txt`. A project site at `https://OWNER.github.io/REPO/` has no host root of its own, so its robots.txt is ignored and `modootoday-check` warns when `baseurl` is set. To set a policy there, use a custom domain for the project, or put the robots.txt in the `OWNER.github.io` user or organization site and list each project's sitemap in its `sitemaps:`. Either way, submit the sitemap in Google Search Console and Bing Webmaster Tools too.

### IndexNow

[IndexNow](https://www.indexnow.org/documentation) lets a site tell Bing, Yandex, Seznam, Naver and the other participating engines (not Google) which URLs changed, instead of waiting for a crawl; one ping reaches all of them. The engines check a key file on the host first. Make one: pick a key of 8 to 128 letters, digits or `-` (a random hex string is fine) and add an empty stub named after it at the site root, such as `3f9c2a7e5b1d4c8a.txt`, with `layout: indexnow`. The layout writes the key into the file, taken from the file name, so the two cannot differ. The key is public by design: anyone can read it and send pings with it. The file only proves that whoever controls the host authorized this key; an engine still crawls each URL it is sent. `modootoday-check` reports a name that is not a valid key and warns about a key file in a folder, a second key file and a `baseurl`, where engines do not look without a `keyLocation` (adr:modootoday/20261217053444).

```yaml
---
layout: indexnow
---
```

GitHub Pages cannot send the ping itself. When the site deploys with GitHub Actions, add a job after the deploy job that posts the pages the push changed. It reads every commit of the push (the last commit alone on a first push, a forced push or a manual run), takes each page's `permalink:`, as translations such as `start.ko.md` set it, or else the path with the `permalink: pretty` scheme, and skips files under `_` folders, `README` and permalinks with `:` placeholders. A renamed page sends its old URL too, so engines drop it. A permalink that comes only from the site's `permalink:` setting or from `defaults:` is not read: the job assumes pretty URLs such as `/guides/start/`. If your URLs end in `.html` or follow another pattern, change the line in `url_of` that builds the URL from the path, or give those pages a `permalink:`. No secret is needed.

```yaml
  indexnow:
    needs: deploy
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0                # the whole push range, not only the last commit
      - name: Ping IndexNow with the pages this push changed
        env:
          SITE: https://example.com     # your url:, at the host root
          KEY: 3f9c2a7e5b1d4c8a         # the key file's name; public by design
        run: |
          set -euo pipefail
          # The push's previous head, from the event; first push (all zeros), a force push or a manual run: the last commit.
          base=$(jq -r '.before // empty' "$GITHUB_EVENT_PATH")
          if ! git cat-file -e "$base^{commit}" 2>/dev/null || ! git merge-base --is-ancestor "$base" HEAD; then
            base=$(git rev-parse -q --verify HEAD~1 || git hash-object -t tree /dev/null)
          fi
          # A page's URL from its text on stdin (LF or CRLF): its permalink: (translations set one), else its path ($1), pretty style.
          url_of() {
            local p
            p=$(tr -d '\r' | sed -E -n -e '1{/^---$/!q;}' -e '2,/^---$/{/^permalink:/{s/^permalink:[[:space:]]*//;s/[[:space:]]+#.*$//;s/[[:space:]]*$//;s/^(["'\''])(.*)\1$/\2/;p;q;};}')
            [ -n "$p" ] || p=/$(printf '%s' "${1%.md}" | sed -E 's#(^|/)index$#\1#; s#[^/]$#&/#')
            case $p in *:*) ;; *) printf '%s\n' "$p" ;; esac
          }
          skip() { case /$1 in */_*|/README*) return 0 ;; esac; return 1; }
          git -c core.quotePath=false diff --name-status -M --diff-filter=AMR "$base" HEAD -- '*.md' \
            | while IFS=$'\t' read -r st a b; do
                # A renamed page: the old URL too, so engines drop it.
                case $st in R*) skip "$a" || git show "$base:$a" | url_of "$a"; a=$b ;; esac
                skip "$a" || url_of "$a" < "$a"
              done > paths.txt
          # Percent-encode what a URL cannot hold as is; an existing %XX stays, a bare % becomes %25.
          urls=$(jq -R -s -c --arg site "$SITE" 'split("\n") | map(select(. != "") | gsub("%(?![0-9A-Fa-f]{2})"; "%25") | gsub("(?<c>[^A-Za-z0-9._~!$&()*+,;=@/%-])"; .c | @uri) | $site + .) | unique' paths.txt)
          if [ "$urls" = "[]" ]; then echo "no page changed"; exit 0; fi
          jq -n -c --arg host "${SITE#https://}" --arg key "$KEY" --argjson urls "$urls" '{host: $host, key: $key, urlList: $urls}' > body.json
          curl -sS --fail-with-body -X POST https://api.indexnow.org/indexnow \
            -H 'Content-Type: application/json; charset=utf-8' --data-binary @body.json
```

A `200` or `202` answer means the URLs were accepted, and any other fails the job with the engine's message; `403` means the key file was not found or did not match, `422` that a URL is not on the host. A project site under a `baseurl` serves the key file below the host root, so add `"keyLocation"` with the file's full URL to the JSON; IndexNow then accepts only URLs under that folder.

### Last updated from git

`last_modified_at:` in front matter feeds the "Last updated" date in the page meta row, the post byline, `article:modified_time`, `dateModified` in the JSON-LD and, with `jekyll-sitemap`, the sitemap's `lastmod`. GitHub Pages runs no git, so the theme cannot read the date itself; `modootoday-stubs` writes it into the source instead (adr:modootoday/20261217005305):

```sh
bundle exec modootoday-stubs . --last-modified --write
git commit -am "chore: stamp last_modified_at"
```

It sets `last_modified_at:` on every page with front matter, every post and every document of a collection with `output: true`, to the author date of the newest commit that changed the file in any other line, so the commit that carries the stamp does not move it. Run it after committing your changes; files git does not track yet keep their front matter. A page with `last_modified_at: false` is left alone and shows no date, and so is a `layout: redirect` page. In CI, `--last-modified --check` fails while a stamp is missing or stale; it needs the whole history (`fetch-depth: 0` in `actions/checkout`), and a shallow clone is refused.

## Languages

For the steps in order, see [Translate your site](translate-site.md); this section is the full reference.

Put interface strings in `_data/i18n/<lang>.yml`; translated pages sit beside their source or in `<lang>/` (see below):

```yaml
language: 한국어
site_title: 모두의오늘 테마   # header, <title>, og:site_name and JSON-LD name; falls back to site.title
callout: {note: 참고, tip: 팁, important: 중요, warning: 경고, caution: 주의}
tabs: {label: 설치 방법}
status: {available: 사용 가능, partial: 일부 구현, planned: 계획}
skip: 본문으로 건너뛰기
```

Set `lang:` and the theme's own labels (skip link, navigation, callouts, status badges, table of contents, pagination, code copy, search, language menu) are already localized for 23 languages: en, zh-CN, zh-TW, ja, ko, tr, ru, vi, th, de, es, fr, uk, pl, pt-BR, ar, fa, id, it, el, ml, ur-Latn, ro. Nothing needs to be copied, on GitHub Pages or with Jekyll 4. A code with a region the theme does not ship uses its base language (`pt` → pt-BR, `zh` → zh-CN); any other language shows English.

Each label is resolved in this order:

1. your `_data/i18n/<lang>.yml`, key by key
2. the theme's catalog for that language
3. English

So a site catalog only needs the keys you want to change, plus anything your own components read. Use the `.yml` extension; the checker rejects `.yaml`. To start from the theme's wording, copy a catalog and check it:

```sh
modootoday-check . _site --i18n-init=ko   # optional: copy the theme's ko.yml to edit
modootoday-check . _site --i18n           # unknown keys and placeholder mismatches
```

For a language the theme does not ship, add `_data/i18n/<code>.yml` with the keys of the English catalog and list the code in `languages`. Pages get `dir="rtl"` for Arabic, Persian, Hebrew, Urdu and other right-to-left languages (`ur-Latn` stays left-to-right); `direction: rtl` or `ltr` in a catalog or in front matter overrides it. Page content is translated as Markdown, not in the catalogs, in one of two layouts. Beside the source: `guides/start.ko.md` next to `guides/start.md`, with `lang: ko` and `permalink: /ko/guides/start/` in front matter, because Jekyll cannot derive that URL from the file name. Or in a folder: `ko/guides/start.md`, with a `defaults` scope (`path: ko`, `lang: ko`). A language that translates only the home page can keep it as `home/index.<lang>.md` (`permalink: /<lang>/`).

Every language in `languages` other than the site's `lang` needs a home page at `/<lang>/`. The language menu (`language_switcher`) sends a reader there from any page that has no translation in that language, so without it the link is broken on every such page, and `modootoday-check --links` reports it. Make one as `index.<lang>.md` beside `index.md`, with `lang: <lang>` and `permalink: /<lang>/` in front matter (or `<lang>/index.md` in the folder layout); it can be as short as a title and a line that links the pages you have translated.

Pages that translate each other under different paths share a `ref:` in front matter, such as `ref: guide` on `guides/start.md` and `ko/guides/sijak.md`. `hreflang` links and the language switcher then use that page; a page with `ref:` and no translation is left out of `hreflang`, and the switcher sends that language to its home page. In includes and layouts, `modootoday/link.html` with `ref="guide"` gives the URL of the `ref: guide` page in the current language, or in the default language when there is none (add `exact=true` for no fallback, `absolute=true` for a full URL); `modootoday-check` reports a `ref=` that no page defines. With `full_languages` set, `modootoday-check . _site --i18n-pages` lists default-language pages that have no translation in those languages (same `ref:`, `<name>.<lang>.md` beside the page, or the same path under `<lang>/`); they are warnings, and `--strict` makes them fail. Posts, record pages, lists of records and pages at a file URL such as `/404.html` are not translated page by page and are left out. The same option reads each translation's `source_rev:`, the revision of the source it was translated from (`sha256:` and 12 hex digits of the source's `title`, `description`, `nav_title` and body). A translation without one, or whose source changed since, is a warning that prints the current value. The offline pages that `modootoday-stubs --pwa` writes for each language have nothing to translate, so they need no `source_rev`. A translation beside its source whose `permalink` is not the source's URL under `/<lang>` is an error.

Some labels are your site's, not the theme's: `tabs.label` names the tab list on pages that use tabs (for example `tabs: {label: Install method}`), so screen readers announce what the tabs choose between. Put it in each language's catalog.

In your own includes, `modootoday/t.html` with `key="nav.label"` prints a label with the same resolution.

## Component registry

An optional `_data/components.yml` lets the checker validate `sections:` parameters:

```yaml
features: {params: {cols: {allowed: [2, 3, 4], required: false}, badge: {allowed: [bottom], required: false}}}
tabs: {i18n: [tabs.label]}
cta: {}
```
