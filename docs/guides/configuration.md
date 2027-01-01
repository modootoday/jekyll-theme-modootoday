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
last_modified_at: 2027-01-01T09:23:50+00:00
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

A description starting with a bold release number marks a key, or a newer form of an older key, added in that release; sites pinned to an older gem do not have it yet. See [Migrate and upgrade](upgrade.md#upgrading) for release-by-release changes.

### Theme, colors, and layout

| Key | Default | What it does |
|---|---|---|
| `badges` | `true` | Shows status code spans as badges. `false` keeps them as inline code. |
| `color_scheme` | `auto` | Light or dark mode: `auto` follows the device; `auto-dark`/`auto-light` set the start; `light`/`dark` fix one. |
| `color` | none | **1.11** Three color inputs: `accent` (`#hex`), `neutral` (`neutral`, `warm`, `cool`), and `contrast` (`standard`, `more`). See [Brand tokens](../recipes/brand-tokens.md#three-color-inputs). |
| `preset` | none | **1.11** One of five visual looks: `studio`, `editorial`, `product`, `terminal`, or `stage`. Distinct from front matter `preset:` on directories. See [Presets](customize.md#presets). |
| `tokens` | theme values | Overrides theme colors and design tokens. On strict CSP sites, use the [token bridge](customize.md#token-bridge). |
| `tokens_dark` | theme values | Overrides theme design tokens for dark mode only. |
| `site_css` | none | Custom stylesheets such as `[/assets/css/site.css]`, loaded after the theme's sheets. See [Brand tokens](../recipes/brand-tokens.md). |
| `css` | `split` | `split` loads only used CSS; `bundle` loads one combined sheet; (**2.13**) `compact` loads core, components, and conditional layout/section bundles. |
| `css_layers` | `false` | Wraps theme CSS rules inside `@layer mt.*` cascade layers. |
| `components` | all | Limits which component CSS and JS modules the site ships. |
| `logo` | none | `brand` draws the theme mark before the site title; a path shows your own image. |
| `favicon` | none | `brand` uses the theme mark as the site icon; a path uses your own icon. |
| `header` | `{compact_title: true}` | `compact_title: false` keeps the site name visible beside the logo on phones. |
| `theme_color` | page background | Browser bar color: a `"#hex"`, `{light: "#hex", dark: "#hex"}`, or `false` for none. |
| `viewport_fit` | `cover` | `auto` keeps the page clear of a phone notch. See [Accessibility](accessibility.md#settings). |
| `preload` | none | Early-fetch resources such as fonts: list of `{href, as, type}` entries. |
| `scripts` | none | Custom JS modules loaded only on pages naming them via `script:` or using their `element`. See [Widgets](../recipes/figures/widgets.md). |
| `loading` | `false` | `true` loads spinner and skeleton styles on every page for your own scripts. |
| `showcase` | off | `{enabled: true, style: bar, starter:, docs_url:, use_url:}` adds a demo bar or pill linking back to docs. See [Showcase](../reference/showcase.md). |

### Navigation and reading UX

| Key | Default | What it does |
|---|---|---|
| `nav` | `main` | Menu file in `_data/nav/`. Entries with `items:` become navigation groups. |
| `sidebar` | `auto` | Side menu on `doc` pages: `auto` when the menu has groups, `true` always, or `false` never. |
| `tabs_sync` | `false` | **1.13** Syncs tab groups sharing a `group:` key; `page` also matches labels, and `true` persists picks in local storage. See [Tabs](../components/index.md#tabs). |
| `heading_anchors` | `false` | **1.7** `true` adds hover/focus self-links at the end of `##` and `###` headings on docs and posts. |
| `zoom` | `false` | **1.13** `true` opens standalone photos and screenshots in a script-free popover. Override per page with `zoom:`. See [Figure](../components/index.md#figure). |
| `lists` | none | `{link_chips: true, titled_items: true}` styles link-only lists as chips and `**Title**:` items as titled entries. |
| `view_transitions` | `true` | **1.11** Crossfades between same-site pages while keeping header and sidebar steady. Respects reduced motion. |
| `back_to_top` | `false` | `true` appends a Back to top link at the end of every page. |
| `reading_progress` | `false` | **1.13** `true` draws a CSS-only scroll progress bar at the top edge. Override per page with `reading_progress: false`. See [Accessibility](accessibility.md#reading-progress). |
| `content_visibility` | `false` | **1.13** `true` lets browsers defer off-screen section rendering on long pages. See [Performance](performance.md#long-pages). |
| `external_links` | none | `new_window: true` opens external links in a new tab with accessible hints. See [Links that open a new window](#links-that-open-a-new-window). |
| `link_preview` | `false` | **2.9** `true` shows lazy hover/focus popovers for internal `doc` links using `search*.json` and native popovers. |
| `backlinks` | `false` | **1.24** `true` prints a build-time "Linked from" list of internal references with zero JS. |
| `backlinks_graph` | `false` | **2.9** `true` draws a radial SVG graph (max 24 nodes; needs `backlinks: true`). **2.13** `"global"` adds a 120-node filterable site graph. |
| `doc_reading_time` | `false` | **2.8** `true` shows estimated reading time on `doc` pages (with Korean pace calibration), placed right after the title or summary (**2.12**). |
| `page_actions` | `true` | Menu to copy a page or view Markdown. Supports `open_in` AI links (**2.8**; **2.17** adds `gemini`, `grok`) and short links (**2.14**). |
| `versions` | none | **1.20** Versioned docs: `{current, list, switcher, noindex_older, search_older}` with per-version nav, notices, and scoped search. |

### Code, math, diagrams, and charts

| Key | Default | What it does |
|---|---|---|
| `code_theme` | `theme` | Code block palette: the theme's (`theme`) or GitHub's (`github`). See [Code colors](customize.md#code-colors). |
| `code_annotations` | `false` | **2.15** Zero-JS line markers (`++`, `--`, `highlight`, `focus`); adds `title`/`word` (**2.16**), `start:N` (**2.17**), and `collapse` (**2.18**). See [Code annotations](../recipes/docs/code-annotations.md). |
| `code_line_numbers` | `false` | **2.16** Opt-in zero-JS CSS line numbers for fenced code blocks, safe in light, dark, and forced-colors modes. See [Code annotations](../recipes/docs/code-annotations.md). |
| `code_run` | `false` | **2.10** Opt-in click-to-run JS console inside a sandboxed iframe (`allow-scripts` only) with timeout and stop controls. |
| `mermaid` | off | Renders ```` ```mermaid ```` blocks in the browser. See [Diagram and math loaders](../recipes/figures/loaders.md#built-in-loaders). |
| `diagrams` | `{dir: /assets/diagrams/, dark: true, source: details}` | Directory, dark-mode pairing, and source visibility for [static diagrams](../recipes/figures/math-diagrams.md#static-diagrams). |
| `math` | off | Renders math with KaTeX in the browser, or `mode: static` emits committed MathML from `_data/math`. See [Static math](../recipes/figures/math-diagrams.md#static-math). |
| `chart` | off | `{enabled: true, src:, integrity:}` turns tables preceded by `chart:<type>` into Chart.js figures. See [Charts](../recipes/figures/charts.md). |
| `embed_consent` | `false` | **1.11** `true` replaces embeds with a consent link that loads the frame only when selected. |

### Search, AI agents, and discovery

| Key | Default | What it does |
|---|---|---|
| `search` | none | Header search indexing, `headings`, language shards, `hybrid: true` offline BM25F + optional vector ranking, and (**2.23**) opt-in cookieless `zero_endpoint`. See [Search](../recipes/search.md). |
| `ai_search` | off | **2.5** Opt-in BYO Ask-AI facade (`endpoint` HTTPS only, `max_chunks`, `model`). **2.21** adds `palette`, `stream` (SSE/NDJSON), and `allow_origins` citation allowlist. Zero load-time requests. See [AI search](../recipes/standards/ai-search-and-playground.md). |
| `webmcp` | `false` | **1.14** Experimental opt-in WebMCP tool annotations for search, (**2.7**) filter/subscribe/API forms, and (**2.13**) dual-binding registration. |
| `twins` | stubs | How each page's Markdown copy is published; `source` serves front-matter-free source files. See [AI agents](agents.md). |
| `llms` | default | **1.8** Controls `llms.txt`, `llms-full.txt`, section shards (`group_by: nav`, `shards:`, `optional:`, or `false`), and (**2.23**) default `--llms-budget` token cap (`budget:`). See [llms.txt](agents.md#llmstxt). |
| `aliases` | none | Agent-friendly extra URLs: `md: true` serves `/<page>.md`; `html: true` redirects `/<page>.html`. See [URL aliases](agents.md#url-aliases). |
| `marketplace` | none | **1.14** Static Agent Marketplace generator settings (`source`, `input`, `base`, `pages`, `site_url`, `version`, `license`, `lock`). See [Marketplace](agents.md#static-agent-marketplace). |
| `robots` | none | **1.14** Site-wide snippet defaults such as `{image_preview: large}`. Overridden per page by `robots:`. See [Snippet controls](#snippet-controls). |

### SEO, feeds, and languages

| Key | Default | What it does |
|---|---|---|
| `seo` | `true` | `false` disables built-in canonical, `hreflang`, and Open Graph tags. |
| `hreflang` | follows `seo` | `true` keeps `hreflang` links even when `seo: false` (for sites using `jekyll-seo-tag`). |
| `schema` | on when `url` is set | JSON-LD structured data. `strict` defaults to `true` (**2.0**); use `strict: false` temporarily when migrating. See [Structured data](structured-data.md). |
| `og_image` | none | **1.7** Default link-preview image: path or `{path, alt, width, height}`. Page `image:` or hero image takes priority. |
| `feed` | on when `/feed.xml` exists | **1.13** Links the Atom feed (or podcast RSS) in every page head and blog index. Requires a `layout: feed` page. |
| `archive` | none | Tag and category index URLs such as `{tags: /tags/, categories: /categories/}`. See [Posts and archives](../reference/api.md#posts-and-archives). |
| `blog` | none | Blog settings such as `per_page`. See [Blog and news](../layouts/blog-news/index.md#settings). |
| `authors` | `true` | `false` hides bylines on posts and cards while keeping `_data/authors.yml`. |
| `news` | none | News layout settings such as front-page `sections:`. See [Blog and news](../layouts/blog-news/index.md#settings). |
| `languages` | none | Site language codes such as `[en, ko]` for `hreflang` and the language switcher. Requires `url:` for `hreflang`. |
| `full_languages` | none | Languages that translate every page (e.g., `[ko, ja]`). Checked by `modootoday-check --i18n-pages`. |
| `language_switcher` | none | Places the language menu in the `header` (globe button) or `footer` (name list). |
| `translation_lag` | `false` | **1.14** Displays a notice on translated pages whose `source_rev` trails `_data/source_revs.yml`. See [Translate your site](translate-site.md). |
| `records` | none | Generates one page per entry in a `_data` file. See [Generated pages](../recipes/generated-pages.md). |
| `banner` | none | **1.7** Site-wide announcement bar: `{text, url, link}`, `release: latest`, or `release: {version, url}`. |

### Feedback, comments, analytics, and privacy

| Key | Default | What it does |
|---|---|---|
| `doc_feedback` | `false` | **2.17** Opt-in zero-JS, zero-tracking feedback bar on docs (`true` or `{repo: "owner/repo", labels, url}`). Hide per page with `doc_feedback: false`. |
| `feedback` | off | **1.7** Page-footer row (`issues`, `helpful`, `discuss`, `labels`). **2.8** Adds HTTPS `endpoint:` and `comment:` for tracker-free JSON feedback. |
| `comments` | off | **1.16** Click-to-load `giscus` comments (needs CSP allowlist). **2.14** Adds scriptless `bluesky` and `mastodon` providers. See [CSP](../recipes/csp.md#comments). |
| `analytics` | off | **2.2** Opt-in cookieless analytics (`plausible`, `umami`, or `cloudflare`); external HTTPS scripts require SRI `integrity`. See [Analytics](../recipes/standards/analytics-forms-preview.md). |
| `indieweb` | off | **2.5** Opt-in `fediverse_creator`, HTTPS `webmention` endpoint, and optional `h_card: true`. See [IndieWeb](../recipes/media/indieweb-slides-and-charts.md). |
| `subscribe` | none | `{action: https://…}` target URL for the `c: subscribe` email form. |
| `edit_url` | none | **1.7** Prefix URL (ending in `/`) for "Edit this page" links, or `auto` from GitHub Pages repository metadata. |
| `build_link` | `false` | **1.7** `true` prints "Built from" with a link to the build commit on GitHub. |

### Build, caching, CSP, PWA, and print

| Key | Default | What it does |
|---|---|---|
| `build` | `false` | **2.6** Opt-in dual-track build engine (`index`, `nav_cache`, `diff_cache`, `markdown`, `transport`, `strict`). See [Scale guide](../recipes/standards/print-academic-and-scale.md#4-dual-track-build-engine-and-native-workspace). |
| `asset_version` | `theme` | Cache-busting `?v=` query: `theme`, `build` (with commit), `hash` (**2.0** ESM, **2.2** CSS), or `false`. See [Performance](performance.md#versioned-asset-urls). |
| `csp` | none | `strict` loads the early theme script from an external file instead of inline. |
| `pwa` | off | **1.7** Installable app manifest and offline worker (`enabled: true\|kill`, `precache`, `shortcuts`, `screenshots`, **1.20** `push`). See [PWA](../recipes/pwa.md). |
| `print` | `false` | **1.7** Print stylesheet; map form adds `size`/`footer` (**1.21**), menu PDF button (**1.22**), and `header`/`pdf: true` (**1.23**). See [Print migration](../recipes/print-migration.md). |

`modootoday-check` validates every key. The full list of stable names is in [Public API](../reference/api.md).

### More about some keys

- `color_scheme`: `auto-dark` and `auto-light` keep the toggle and remember the reader's choice; `light` and `dark` hide the toggle. The initial scheme is written into HTML to avoid flashes.
- `components`: `lists`, `bleed`, `terminal`, `visual`, `filter`, `table`, `table-stack`, and `showcase` are always registered and loaded only when used. When trimming `components`, keep `figure-svg` next to `figure` and `diagram` for static SVG dark/light swaps.
- `nav`: Previous and next links follow menu order. Without a `_data/nav/` file, the header falls back to `_data/navigation.yml`, then `header_pages`, then top-level titled pages (up to 100 HTML pages). `nav: false` disables that fallback.
- `sidebar`: Below 64rem it collapses into a menu above the page. Set `sidebar: false` in front matter to hide it on one page.
- `page_actions`: Appears on pages with a Markdown twin (View as Markdown, Copy page, Copy for AI), adds Print / Save as PDF when `modootoday.print` is enabled, and adds Copy short link when shortlink data exists (**2.14**). Leave `page-actions` out of `components` to remove it site-wide.
- `tokens`, `tokens_dark`: Values are emitted in an inline `<style>`. Strict CSP sites should use the [token bridge](customize.md#token-bridge).
- `site_css`, `preload`: `site_css` gets the same `?v=` query as theme sheets. A `preload` entry takes `{href, as}` (`font`, `image`, `style`, `script`, or `fetch`); fonts and fetches include `crossorigin`. Front matter `site_css:` and `preload:` extend a single page.
- `scripts`: Each entry is `{src, css, preload, element}` using site paths. `element` must be a lowercase custom element name containing a hyphen (not starting with `mt-`), placed with `c: widget` or `widget:`.
- `aliases`: Run `modootoday-stubs --aliases` to generate stub files and `modootoday-check --aliases` to verify them. `md` cannot be combined with `twins: source`.
- `records`: Each set takes `{data, key, dir, permalink, layout, title, description, facts, labels, body, lang}`. Run `modootoday-stubs --records` to write pages.
- `schema`: Accepts `publisher`, `search_url`, `layouts`, and `faq`.
- `languages`: The header site title links to `/<lang>/` when that language home page exists.
- `lists`: Converts link-only lists to `ul.mt-chips` and `**Title**:` items to titled items on plain pages and sections.
- `heading_anchors`: Renders `a.mt-anchor` after `##` and `###` headings with localized labels and zero JS. Headings inside `c:` sections are unchanged; keep `anchor` in `components` to retain the stylesheet.
- `language_switcher`: Links to this page's translation or the language's home page. Opens without JS; `menu.js` adds keyboard and outside-click handling. Hidden when fewer than two languages are listed.
- `logo`, `favicon`: `brand` follows `currentColor` for light/dark contrast; custom logo images are decorative (`alt=""`). `brand` favicon links SVG, 32px PNG, and Apple touch icons.
- `header`: Below 30rem (480px), sites with a `logo` show only the icon visually while keeping the site name accessible to screen readers.
- `diagrams`: Lists one front matter `diagrams:` entry per ```` ```mermaid ```` fence. Set `dark: false` for a single SVG or `source: none` to omit the fence from HTML.
- `mermaid`, `math`: Both accept `{enabled, src, integrity}` and load only on pages with matching blocks. KaTeX also supports `base: /assets/vendor/katex/` for self-hosting and `inline: true` for `$…$`. With `mode: static`, zero JS loads and blocks (plus inline `$…$` formulas, **2.13**) render MathML from `_data/math/`.
- `chart`: Uses Chart.js 4 (`dist/chart.umd.min.js`) with pinned URL and SRI `integrity`; loads only on pages with a chart. Without `src`, tables remain plain tables.
- `banner`, `loading`: `banner` appears directly beneath the skip link; `loading` styles load automatically on pages that use spinners or skeletons in Markdown.
- Live docs flags: This documentation site enables `search.palette`, `schema.strict`, and `layout: speculation-rules`.

## Links that open a new window

Opening a new window is opt-in. Set it per link or for every external link (any link that does not start with the site's `url:`).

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

Each such link gets `target="_blank"`, `rel="noopener noreferrer"`, a CSS arrow, and a localized screen-reader hint via `aria-describedby`. No script is needed, so strict Content Security Policies keep working. Set `new_window: false` on a link to opt out even when enabled site-wide.

## Head and SEO

With `url:` set, every page gets canonical and Open Graph tags with no plugin. The home page (and pages titled like the site) print the site title once; other pages use "Page · Site".

With `languages:` and `url:`, translated pages emit `hreflang` alternates. Posts pair by `ref:` or `translation_key:`, or by filename (e.g., `2026-10-01-release.md` and `2026-10-02-release-ko.md`). `og:locale` uses territory codes (`en_US`, `ko_KR`).

GitHub Pages populates `url` automatically; set it explicitly elsewhere. For sitemaps, use `jekyll-sitemap`, or add a `sitemap.xml` stub with `layout: sitemap` for reciprocal `hreflang` links and automatic `noindex` exclusion without plugins.

```yaml
url: https://example.github.io
modootoday:
  languages: [en, ko]
  edit_url: https://github.com/OWNER/REPO/edit/main/docs/
plugins: [jekyll-remote-theme, jekyll-sitemap]
```

The feedback row accepts an optional map:

```yaml
modootoday:
  feedback:
    issues: auto        # or https://github.com/OWNER/REPO/issues, or false
    helpful: true       # true or false; needs issues
    discuss: https://github.com/OWNER/REPO/discussions
    labels: [docs, feedback]
```

Each link opens a prefilled GitHub form with no scripts and no requests until clicked. Labels apply only if the reader can label issues in that repository.

`edit_url: auto`, `build_link: true`, and `feedback.issues: auto` read `site.github`. Outside GitHub Pages, install `jekyll-github-metadata` or define a `github:` map in `_config.yml`. An explicit `edit_url` always overrides `auto`.

```yaml
github:
  repository_url: https://github.com/OWNER/REPO
  source:
    branch: main
    path: /docs  # / for the repository root
  build_revision: 0123456789abcdef0123456789abcdef01234567  # full commit SHA for build_link
  latest_release:  # for banner: {release: latest}
    tag_name: v1.2.0
    html_url: https://github.com/OWNER/REPO/releases/tag/v1.2.0
```

To use `jekyll-seo-tag` instead, set `seo: false` and place its `seo` tag in `_includes/head-custom.html`. Use [`modootoday-stubs --last-modified`](#last-updated-from-git) to stamp `last_modified_at:` from git. The first breadcrumb displays home page `short_title:` when set, else `title`. For strict CSP, see [CSP](../recipes/csp.md).

### Snippet controls

Set per-page search snippet rules with front matter `robots:`. The theme merges it with `noindex: true` into one `<meta name="robots">` tag using only directives search engines document:

- Boolean flags: `noindex` (or `index: false`), `nofollow`, `noimageindex`, `notranslate`, `indexifembedded`, `none`, `all`, `nosnippet`, `noarchive`
- Limits and dates: `max_snippet` (`0` none, `-1` unlimited), `max_image_preview` (`none`, `standard`, `large`), `max_video_preview` (seconds, `-1` unlimited), `unavailable_after` (date)

Google's AI Overviews and AI Mode follow the same directives. `modootoday-check` flags undocumented keys such as `noai`.

```yaml
---
title: Release notes
robots: {max_snippet: 160, max_image_preview: large, unavailable_after: 2027-06-30}
---
```

Use `defaults:` to apply directives to a folder, or set `modootoday.robots.image_preview` site-wide. To exclude a single section from snippets, add `nosnippet: true` to its `sections:` entry, which emits `data-nosnippet`. Theme chrome outside the article body is already marked `data-nosnippet`.

### Summary and sources

Two front matter keys help answer engines and skimming readers:

- `summary:` prints a one-line answer under the header of supported layouts (`doc`, `detail`, `directory`, `reference`, `course`, `book`, `changelog`, `glossary`, `roadmap`, `feature`, `download`, `pricing`, `legal`, and `status`), also exposed as JSON-LD `abstract` and quoted at the top of Markdown twins.
- `sources:` prints a numbered Sources section at the end of the page (each item a `{title, url}` map or string), also exposed as JSON-LD `citation` and appended to Markdown twins. News articles keep printing `sources:` in their end notes.

Both values are escaped as plain text and avoid duplicate emission when already present in the body. `modootoday-check` warns if `summary:` exceeds 300 characters or if any `sources:` entry is invalid.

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

### robots.txt and AI crawlers

Add a `robots.txt` stub at the site root with `layout: robots` to generate the file from front matter. `ai:` selects a preset policy:

| `ai:` policy | Disallows |
| --- | --- |
| `allow-all` (default) | No AI crawler. |
| `block-training` | Training crawlers: `GPTBot`, `ClaudeBot`, `Google-Extended`, `Applebot-Extended`, `CCBot`, `meta-externalagent`, `Amazonbot`, `Bytespider`, `AI2Bot`, `Webzio-Extended`. |
| `block-all-ai` | Training crawlers plus AI search/user fetchers: `OAI-SearchBot`, `ChatGPT-User`, `Claude-SearchBot`, `Claude-User`, `PerplexityBot`, `Perplexity-User`, `meta-externalfetcher`, `Amzn-SearchBot`, `Amzn-User`. |

User-initiated fetchers may not honor `robots.txt` by operator policy; it expresses preference, not enforcement. None of these presets block Googlebot or Applebot. Use `disallow:` for private paths, `sitemaps:` for sitemap URLs (default `/sitemap.xml` with `jekyll-sitemap`, or `false`), and body text for extra lines.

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

**AI usage preferences:** `modootoday.robots` also accepts `bing_grounding` (`allow`, `disallow`, `disallowextended`) and `bing_training` (`disallow`). `layout: robots` emits `User-agent: __usage_ai-training` by default under `block-training` and `block-all-ai` (toggle with `usage_ai_training:`), optional IETF `content_usage:` (`train_ai`, `ai_use`, `search`), and `schemamap:` for NLWeb Schema Feeds.

Crawlers read `robots.txt` only at a host root (`https://example.com/robots.txt`). Project sites under `OWNER.github.io/REPO/` need a custom domain or a root-site `robots.txt` listing each project sitemap.

### IndexNow

[IndexNow](https://www.indexnow.org/documentation) notifies Bing, Yandex, Seznam, Naver, and other participating engines (not Google) when URLs change. Create an 8–128 character key (letters, digits, or `-`) and add an empty root stub named `<key>.txt` with `layout: indexnow`. The layout writes the key from its filename so they always match.

The key is public by design; it proves host control, and engines still crawl each submitted URL. `modootoday-check` validates the filename and warns about nested keys, duplicates, or project-site `baseurl` paths (which require `keyLocation`).

```yaml
---
layout: indexnow
---
```

GitHub Pages cannot send pings itself. With GitHub Actions, add a job after deploy to submit changed URLs from the push (including old URLs for renamed pages). It reads front matter `permalink:` or assumes pretty URLs; no secret is required.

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

A `200` or `202` response accepts the URLs. `403` means the key file was missing or mismatched; `422` means a URL is outside the host. On project sites under `baseurl`, add `"keyLocation"` with the key file's full URL.

### Last updated from git

`last_modified_at:` drives the "Last updated" label, post bylines, `article:modified_time`, JSON-LD `dateModified`, and sitemap `lastmod`. Because GitHub Pages does not run git, stamp dates in source with `modootoday-stubs`:

```sh
bundle exec modootoday-stubs . --last-modified --write
git commit -am "chore: stamp last_modified_at"
```

It records the author date of the latest commit that changed any other line of each tracked page, post, or output collection document. Pages with `last_modified_at: false` or `layout: redirect` are skipped. In CI, `--last-modified --check` requires full history (`fetch-depth: 0`) and fails on missing or stale timestamps.

## Languages

For step-by-step instructions, see [Translate your site](translate-site.md). This section is the full reference.

Put interface strings in `_data/i18n/<lang>.yml`; translated pages sit beside their source or in `<lang>/`:

```yaml
language: 한국어
site_title: 모두의오늘 테마   # header, <title>, og:site_name and JSON-LD name; falls back to site.title
callout: {note: 참고, tip: 팁, important: 중요, warning: 경고, caution: 주의}
tabs: {label: 설치 방법}
status: {available: 사용 가능, partial: 일부 구현, planned: 계획}
skip: 본문으로 건너뛰기
```

Built-in labels ship for 23 languages: en, zh-CN, zh-TW, ja, ko, tr, ru, vi, th, de, es, fr, uk, pl, pt-BR, ar, fa, id, it, el, ml, ur-Latn, and ro. Regional codes not shipped fall back to their base language (`pt` to pt-BR, `zh` to zh-CN); others default to English.

Labels resolve in order:

1. your `_data/i18n/<lang>.yml`, key by key
2. the theme's built-in catalog for that language
3. English

Use the `.yml` extension (`.yaml` is rejected). Copy and validate a catalog with:

```sh
modootoday-check . _site --i18n-init=ko   # optional: copy the theme's ko.yml to edit
modootoday-check . _site --i18n           # unknown keys and placeholder mismatches
```

- **Custom languages:** Add `_data/i18n/<code>.yml` with the English catalog keys and list the code in `languages`. RTL languages receive `dir="rtl"` automatically (`ur-Latn` remains LTR); override with `direction: rtl` or `ltr`.
- **File layout:** Keep translations beside the source (`guides/start.ko.md` with `lang: ko` and `permalink: /ko/guides/start/`) or under a folder (`ko/guides/start.md` with a `defaults` scope).
- **Language home pages:** Every listed language other than the site default needs a `/<lang>/` home page (`index.<lang>.md` or `<lang>/index.md`) so the language switcher always resolves.
- **Cross-path pairing:** Give translated pages with different paths the same `ref:` in front matter. In includes, `modootoday/link.html` resolves `ref=` in the current language (or default unless `exact=true`).
- **Completeness checks:** With `full_languages` set, `modootoday-check . _site --i18n-pages` warns about missing translations and stale `source_rev:` values (use `--strict` to fail CI). Posts, records, and file URLs such as `/404.html` are excluded.
- **Site-specific labels:** Set `tabs.label` in each language catalog to name tab lists for screen readers.
- **Custom includes:** Call `modootoday/t.html` with `key="nav.label"` to reuse the same lookup order.

## Component registry

An optional `_data/components.yml` lets the checker validate `sections:` parameters:

```yaml
features: {params: {cols: {allowed: [2, 3, 4], required: false}, badge: {allowed: [bottom], required: false}}}
tabs: {i18n: [tabs.label]}
cta: {}
```
