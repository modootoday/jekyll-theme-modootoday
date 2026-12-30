---
nav_order: 15
title: Markdown rules
description: The md-components v1 rules every page body follows, so it renders the same on github.com, in the theme and in its Markdown twin.
last_modified_at: 2026-12-30T22:27:14+00:00
---
# Markdown rules

These are the rules of `md-components v1`, the Markdown standard that `modootoday-check` enforces. The text below is generated from [RULES.md](https://github.com/modootoday/jekyll-theme-modootoday/blob/main/RULES.md) in the repository, which is the one source. Liquid openers are printed with a space after the brace, because this page is itself built by Jekyll. For a short version, read [Write your first page](../guides/first-page.md).

<!-- spec:docs-index:begin -->
Goal: page bodies (`*.md`, and translations such as `*.ko.md` or `<lang>/*.md`) use only standard GitHub Flavored Markdown (plus GitHub's alert extension) that renders unchanged on github.com. Design comes from layouts, includes, CSS and optional JS.

Targets: the GitHub Pages build (`github-pages` gem 232, Jekyll 3.10, kramdown GFM, allowed plugins only, no build scripts), Jekyll 3.9+, and Jekyll 4.

Status: **final** (v1, approved 2026-10-30). `md-components v1` is the name of this Markdown rules standard; changes are listed in `CHANGELOG.md`.

## 0. Front matter
Every content page starts with front matter; an empty block (`---` then `---`) is enough. Reason: on GitHub Pages, `jekyll-optional-front-matter` renders a file without front matter and the raw file is also copied to `_site/<name>.md`. Checker error, except in the opt-in front-matter-less twin mode (`modootoday.twins: source`, §5a), which uses exactly that copy as the twin.

## 1. Core components

| Component | Markdown | Transformation | Fallback (no JS / GitHub viewer / twin) |
|---|---|---|---|
| Alerts (5) | top-level `> [!NOTE]` (TIP/IMPORTANT/WARNING/CAUTION; any case), body on following `>` lines (paragraph, blank `>`, list, code, or `###`). **GitHub extension outside GFM** | `components.html` converts kramdown `<p>[!TYPE]`, standalone `<p>[!TYPE]</p>`, and `[!TYPE]<br />` into `blockquote.mt-callout.mt-callout-<type>[role=note]` with localised title | quote / GitHub alert / source |
| Sections | `# Title`, lead paragraph, link-only paragraph (CTA), then `## Section`; front matter `sections:` | `doc` layout → `sections.html`: with `sections:` the lead becomes `section.mt-hero` and item *i* wraps the *i*-th **top-level** `##` in `section.mt-section`; without it, one `div.mt-prose` | plain document |
| Section decor | front matter `decor: <include>` on `hero:` or a section item | the include inside `div.mt-section-decor[aria-hidden=true]` at the end of the section, which gets `.mt-has-decor` | not shown |
| List styles (optional) | `modootoday.lists: {link_chips, titled_items}`; `hero: {checks: true}` | plain sections and pages: link-only list → `ul.mt-chips`, `- **Title**: text` → `strong.mt-item-title` + `span.mt-item-sep`; hero: `.mt-hero-checks`; first `p` after the `h1` → `p.mt-hero-lead` | plain lists |
| Split hero | front matter `hero: {c: split, visual: <name>, side: start\|end, ratio: "1:1"\|"5:7"}` | `section.mt-hero.mt-c-split` > `.mt-section-in` > `.mt-section-body` (h1, lead, checks, actions) + `.mt-section-visual`; split sheet | with `c: split`, a missing `visual:` (unless `script:` or `poster:` fills the column) and other side/ratio values are checker errors; another `c` (a site's own component name) renders the plain hero and is not checked |
| Script visual | `script: <name>` (`modootoday.scripts` entry) and `poster: <path>` or `{path, srcset, sizes, width, height}` on `hero:` or a section item | visual column gets `data-mt-script=<name>` and `img.mt-visual-poster` (hero `fetchpriority="high"`, sections `loading="lazy"`); `<head>` links `css`, `modulepreload`, and `<script type="module">` once per name; module sets `data-mt-ready` on `.mt-visual-stage` | poster only (no JS, reduced motion, or failed module); unregistered name, missing `width`/`height` or file, or use with `visual: code` are checker errors |
| Split code | `visual: code` on `c: split` or a split hero (optional `chrome: terminal`) | the first code block moves into `div.mt-section-visual.mt-split-code` (`.mt-split-terminal` + `div.mt-split-bar[aria-hidden]`); split sheet, plus the terminal sheet only with `chrome: terminal` | no fence in that item, or `chrome:` without split + `visual: code`, are checker errors |
| Scroll reveal | front matter `reveal: true` on `hero:` or a section item | `.mt-reveal` on the section; CSS-only fade-in on scroll inside `@supports (animation-timeline: view())` and `prefers-reduced-motion: no-preference` | shown as is |
| Full-width band | front matter `bleed: true` or `bleed: wide` on `hero:` or a section item | `.mt-bleed` (plus `.mt-bleed-wide`) on the section, no wrapper; the optional `bleed` sheet paints `--mt-bleed-bg` to the viewport edges, `wide` widens the content up to the container | other values are checker errors |
| Card badge at the bottom | `badge: bottom` on a `c: features` item | `.mt-badge-bottom` on the section; a `.mt-badge` that is a direct child of a card sits at its bottom edge | badge after the text |
| Section mapping | each `sections:` item is `name` or `{c: component, name: key, ...params}`. No implicit mapping. Count mismatch, setext `---`, nested/indented/comment `##` are checker errors | `data-section`=name, `data-c`=c, class `mt-c-<c>` | none |
| Card grid | under `##`, list items `- **Title** — text` or `- **Title**: text` (the separator after the title is not shown) | CSS only | list |
| CTA buttons | every link-only paragraph in `section.mt-hero` and in `c: cta` sections; the first link is primary. Separator text such as `·` between links is a text node, so the paragraph still counts as link-only | CSS `p:has(> a):not(:has(> :not(a)))` | links |
| Install tabs | in a `c: tabs` section, repeated `### name` + fenced code block (info string = one language word) | `data-tabs` + i18n `tabs.label`; `assets/js/modootoday/structure/tabs.js` builds WAI-ARIA tabs (arrows, Home, End) | all blocks in order |
| Diagrams (static) | ```` ```mermaid ```` fence + front matter `diagrams: [{name, alt, caption, width, height}]` | turns n-th fence into `figure.mt-figure.mt-figure-svg.mt-diagram` using `<modootoday.diagrams.dir><name>.svg` (and `.dark.svg`) + `details.mt-diagram-source` (`source: none` drops it); count, `alt`, and files checked | code / GitHub mermaid |
| Math (static) | ```` ```math ```` fence or `$$` block with `modootoday.math.mode: static` | replaces n-th block with `html` from `_data/math/<key>.yml` in `figure.mt-figure.mt-math > div.mt-figure-scroll` (MathML, no script); count/digests checked; inline `$…$` is an error | code / GitHub math |
| Diagrams & math (CDN) | ```` ```mermaid ```` / ```` ```math ````, `$$` block; inline `$…$` needs `modootoday.math.inline: true` (else warning) | off by default. `modootoday.mermaid` / `modootoday.math` load pinned SRI renderer + `assets/js/modootoday-{mermaid,math}.js` only where used (`mermaid: false`/`math: false` skips). Third-party assets require SRI `integrity` and `crossorigin="anonymous"` | code / GitHub mermaid, math |
| Tables | GFM tables | CSS horizontal scroll | table |
| Decoration | front matter or layout | read by layouts, never in bodies | none |

## 2. Optional components

| Component | Markdown | Transformation | Notes |
|---|---|---|---|
| Status badge | code span `` `status:available` `` / `partial` / `planned` (fixed set) | with badges on (default; `badges: false` per page or `modootoday.badges: false` site-wide): `span.mt-badge.mt-badge-<value>` = i18n `status.<value>`, with a status-coloured dot drawn by CSS (a border, so it survives forced colours) | unknown values and leftover `<code>status:` in the build are checker errors |
| Tag badge | `` `tag:beta` `` (one token `[A-Za-z0-9._-]+`) | `span.mt-badge.mt-badge-tag` | needs the `badge` component; bad values are checker errors. since is not part of 1.0 and is a checker error |
| Accordion | `c: accordion` section, each `###` is a question | JS turns `###` into `button[aria-expanded]` + panel; content stays visible without JS | — |
| Steps | `c: steps` section with an `ol` or `###` items | CSS counters | — |
| Figure | an image-only paragraph followed by an `*emphasis*`-only paragraph | `figure` + `figcaption`; `.svg` adds `figure.mt-figure-svg`, focusable `div.mt-figure-scroll[role=region]`, and `figure.css` (`#light` skips dark filter; `--mt-figure-min-width` enables scroll) | images without alt (`![](...)`) are checker errors |
| Breadcrumb / TOC / theme toggle | automatic (`breadcrumb: false`, `toc: false` per page; TOC shows with 2+ `##`/`###`; toggle only with `color_scheme: auto`) | `nav.mt-breadcrumb`, `nav.mt-toc`, header button (i18n `theme.toggle`, `breadcrumb.label`, `toc.label`) | — |
| Timeline | `c: timeline` section; each `###` is a date or milestone, content follows | CSS line and dots | — |
| Keyboard keys | `` `kbd:Ctrl+K` `` (keys joined by `+`, no spaces) | `kbd.mt-kbd > kbd` per key | bad values are checker errors |
| Search | add `search.json` with `layout: null` and `{ % include modootoday/search.json %}` | `search.mt-search` (`search.label`) + `chrome/search-keys.js` (lazy `search.js`); `search: false` opts out. `modootoday.search` sets `words` (300, `0` all), `collections`, `fields`, `exclude`, `match: terms`, `compact`, `results` (NFC) | rendered only when `/search.json` exists |
| Filter | `filter: true` or `{facet: <col>}` on a section or sectionless page (first list/table); `filter_text: true` on directory layouts | `data-mt-filter` (`data-facet`) + hidden `div.mt-filter` (`input`, `output[aria-live]`, i18n `filter.{label,count}`); `filter/filter.js` shows it, filters by typed words (NFC), and adds `button[aria-pressed]` per facet; optional `filter` sheet | invalid value, missing list/table, out-of-range `facet`, page `filter:` with `sections:`, or `filter:` on `c: split` are errors |
| Post layout | `layout: post` (`date`, optional `author`, `tags`) | `p.mt-post-meta` (date with i18n `post.date_format`, author, tag badges), then the doc pipeline | — |
| Code title | a line holding only `` `file:path` `` right before a fenced block | `div.mt-code` > `p.mt-code-title` + block | a lone `file:` line not followed by a fence is a checker error |
| Progress | `` `progress:60` `` (whole number 0–100) | `span.mt-progress` > `progress` + value text (i18n `progress.label`) | out of range is a checker error |
| Embed | a paragraph holding only `` `embed:https://… Title` `` | `div.mt-embed` > lazy `iframe[title]` (16:9 reserved) | non-https is a checker error |
| Loading / skeleton | `` `loading:spinner` ``, `` `loading:bar` ``, `` `skeleton:text` `` / `card` / `image` / `avatar` / `row` | `span.mt-spinner`, `span.mt-topbar`, `span.mt-skeleton` with `role=status`, `aria-busy` and i18n `loading.label`; optional `loading` sheet; reduced motion, forced colors and RTL | unknown variants are checker errors |
| File tree / Details / FAQ / Params | `c: filetree` (nested list), `c: details` and `c: faq` (`###` per item, param `exclusive`), `c: params` (table) | per-component markup in docs `api.md`; each has its own sheet | — |
| Link cards / Quote / Gallery / Pricing / Subscribe / Split | `c: linkcards`, `c: quote` (`— name`), `c: gallery`, `c: pricing` (`recommended`), `c: subscribe` (`modootoday.subscribe.action`), `c: split` (`visual:`, `side`, `ratio`) | per-component markup in docs `api.md`; each has its own sheet | gallery needs alt; `recommended` in range; subscribe must be https; split needs `visual:` |
| Install | a `c: install` section (text first) | `button.mt-install[hidden]` (`pwa.install`) and `p.mt-install-hint` (`pwa.install_hint`); with `modootoday.pwa.enabled: true`, `pwa/install.js` shows and prompts on click; hides when installed; optional `install` sheet | missing lead paragraph is an error; missing `pwa.enabled: true` is a warning |
| Chart | `` `chart:<type>` `` before a table (`bar`/`line`/`area`/`pie`/`doughnut`; `stacked`, `horizontal`) or `c: chart` section (`data: <name>`) | `figure.mt-chart[data-type][data-opts]` > `.mt-chart-canvas[hidden]` + `.mt-chart-data` (fallback table) + `figcaption`; optional `chart` sheet | bad type/option, missing table/data, or both table and `data:` are errors; non-numeric cells warn |
| Widget | `c: widget` section (`widget`, `props`) or `` `widget:<element>` `` (props from `widget_props.<element>`) | `<element class="mt-widget" data-props="{json}">` > `div.mt-widget-fallback` shown until `:defined`; loads module/sheet only where used; optional `widget` sheet | unregistered element, non-plain props, or missing lead are errors; inline unregistered stays code |
| Component registry | optional `_data/components.yml`: `name: {params: {key: {allowed: [...], required: bool}}, i18n: [keys...]}` | when present the checker validates `c`, params and i18n keys | — |

## 3. Localisation
- Chrome strings use `_data/i18n/<lang>.yml`: `callout.<type>`, `tabs.label`, `status.<value>`, `skip`. Missing keys fall back to English.
- The same rules apply to translated pages, whether they sit beside their source (`<name>.<lang>.md`) or under `<lang>/`.

## 3a. Writing direction
RTL languages (`ar fa he ur yi ps sd ug dv ckb`, by the first subtag of `lang`) get `<html dir="rtl">`; front matter `direction: rtl|ltr` or i18n `direction:` overrides. Theme CSS uses logical properties for inline-start/end; code blocks, inline code and `kbd` stay LTR/isolated. Write the Markdown in logical order; never use bidi control characters to fake layout.

## 4. Forbidden (outside code blocks and code spans)
The bans are about **portability**: the same source must look the same on github.com, in kramdown (which passes raw HTML through and adds its own extensions) and in the plain-text twin.

| Forbidden | Why | Check |
|---|---|---|
| raw HTML (`<div>`, `<details>`, `<kbd>` …) | not portable: GitHub renders some tags (`details`, `kbd`) and strips or escapes others (`script`, `iframe`), kramdown passes everything through; keeps twins readable | checker |
| HTML comments `<!-- -->` | hidden on GitHub but emitted by kramdown; a `##` inside one shifts section counts | checker |
| Comment exceptions | allowed: standalone `<!-- tool:name:begin -->` / `:end` (lowercase), or one-line `<!-- spec:name -->` / `<!-- /spec:name -->` (lowercase, digits, `.`, `_`, `-`, `:`, optional args without `>`, `--`, `##`) | checker |
| Liquid `{ % %}` `{ { }}` | breaks on GitHub and in twins | checker |
| kramdown IAL/ALD `{: .x}`, `{:toc}` | kramdown-only; for tables none is needed (a table that does not fit stacks by itself below 40rem), and the `mt-table--*` classes are hooks for a site's own HTML | checker |
| header ids `{#id}` | kramdown-only (literal text on GitHub) | checker |
| definition lists `: text` | kramdown-only | checker |
| abbreviations `*[HTML]: …` | kramdown-only (literal text on GitHub) | checker |
| bare URL / `www.` / e-mail autolinks | GFM autolink extension; kramdown leaves them as text. Use `<https://…>` or `[text](url)` | checker |
| alerts inside lists, tables or quotes | GitHub: "alerts cannot be nested"; not converted | checker (source + leftover `[!TYPE]` in the build, outside `<pre>`/`<code>`) |
| unregistered alert types `> [!FOO]` | plain quote everywhere | checker error |
| text after the marker `> [!NOTE] Title` | GitHub shows a plain quote (no custom titles) | checker error |
| empty alert (marker only) | GitHub shows a plain quote | checker error |
| formatted marker `> **[!NOTE]**`, tab after `>` | not an alert / kramdown code block | checker error |
| `##` that is not a top-level ATX heading (setext `---`, in quote/alert/list, indented 1–3 spaces, in a comment) | parsers disagree; sections would split inside other blocks | checker error |
| code fence info-string attributes (```` ```sh {title=x} ````, `~~~sh {.x}`, ```` ```sh title=x ````) | kramdown 2.4 turns the block into inline code | checker error: info string must be a single language word |

Allowed and portable: footnotes `[^1]` (markup differs slightly), task lists, strikethrough, GFM tables, `<url>` autolinks, hard breaks. Note: `> [! NOTE]` (space inside) is not an alert; the checker warns, `--strict` makes it an error.

## 5. Checker (`modootoday-check SRC SITE [options]`)
Every option is listed on the docs site's [Command line](cli.md) page. The checks:

1. front matter present
2. forbidden syntax, alert form, fence info strings
3. status vocabulary
4. `sections:` count = top-level `## ` count, nested/setext/indented `##`
5. `_data/components.yml` if present
6. no `[!TYPE]` (any case, outside `<pre>`/`<code>`) / `<code>status:` in built HTML
7. `--github-pages`: `Gemfile.lock` pins github-pages VER (default 232, or `$MODOOTODAY_GITHUB_PAGES`)
8. `--twins`: rules below
9. Sass sources (`_sass/`, `assets/**/*.scss`) and built CSS: no `@use`/`@forward`/`@supports selector()`, no `--x: $var` literals, every `var(--mt-*)` defined; the token hook `_sass/modootoday/_site.scss` holds only `$mt-overrides-base`, `$mt-overrides` and `$mt-overrides-dark` maps of theme token names
10. `_config.yml` `modootoday:`:
    - `twins` (`true`, `false`, `source`), known `color_scheme`/`components`, boolean `css_layers`/`badges`.
    - `tokens`/`tokens_dark` values are plain CSS (no `; { } < >`, valid hex); unknown token names warn.
    - `site_css` (`.css` paths), `preload` (`{href, as, type}`, `as` in `font`/`image`/`style`/`script`/`fetch`), and `scripts` (`{src, css, preload, element}`), each file present in the build.
11. `--gh` (optional, network + `gh` auth): render with `gh api markdown`.

## 5a. Markdown twins
This section is the contract; the [AI agents](../guides/agents.md) guide shows how to set each way up.

Three ways to publish a page's raw Markdown next to its HTML. Pick one per site (stubs may be mixed with the others for single pages).

| Mode | How | Twin URL | Use when | Limits |
|---|---|---|---|---|
| Stub (default) | `<name>.md.txt` with `layout: twin`, `twin_of`, `permalink` | `/<name>/index.md` | classic GitHub Pages, pages need front matter (`sections:`, `title`, `lang`) | one extra file per page |
| Generator | `plugins: [jekyll-theme-modootoday]` | `/<name>/index.md` | Jekyll 4 or a GitHub Actions build | not run by classic GitHub Pages |
| Source (front-matter-less) | `modootoday.twins: source`; pages have **no** front matter | the source path: `/<name>.md`, `/<dir>/index.md` | classic GitHub Pages without stubs; simple doc trees | see below |

Optional URL aliases, declared with `modootoday.aliases: {md: true, html: true}` (either may be left out). They exist for every page with a directory URL other than `/` (`README.md` excepted; a page with `twin: false` has no flat alias) and are stub files that `modootoday-stubs SRC --aliases --write` writes; the generator does not add them.

| Alias | Stub | URL | Content |
|---|---|---|---|
| Flat alias | `<name>.flat.md.txt`: `layout: twin`, `twin_of: <name>.md`, `permalink: /<name>.md` | `/<name>.md` (`/<dir>.md` for `<dir>/index.md`) | the twin, byte-identical |
| HTML alias | `<name>.html.md.txt`: `layout: redirect`, `redirect_to: /<name>/`, `permalink: /<name>.html`, `sitemap: false` | `/<name>.html` | a meta refresh redirect to the page, with the page as canonical and `noindex` |

- Two pages with the same alias, or an alias at the path of another source file, are errors (`modootoday-stubs` exits 3; `modootoday-check --aliases` reports it). The flat alias is not available with `twins: source`, where a page without front matter is already copied to `/<name>.md`.
- The HTML alias is a redirect, not a copy of the page, so search engines index one URL.

Source mode relies on `jekyll-optional-front-matter`, a GitHub Pages default plugin: a `.md` file without front matter is rendered to HTML **and** copied verbatim to its own path, so the twin is the whole source file (byte-identical, no front matter to strip). Limits:
- No per-page front matter: layout, `lang`, `permalink` and other settings come from path-based `defaults:` in `_config.yml`; the title comes from the first `# ` heading (`jekyll-titles-from-headings`). Per-page `sections:` is not available (use a `defaults:` scope for a single file if needed).
- Links to `other.md` in bodies are not rewritten to the HTML page in this mode; they reach the raw twin. Link to `other/` instead.
- Local and Actions builds must list `plugins: [jekyll-optional-front-matter, jekyll-titles-from-headings]` (Jekyll 4: add both gems); the classic GitHub Pages build enables them by default.
- `optional_front_matter.remove_originals: true` or `require_front_matter: true` disables the raw copy; the checker reports both.
- Pages that keep front matter in source mode still need a stub or the generator; a stub next to a front-matter-less page is redundant (checker error).
- The `default` layout and `llms.txt` link to the raw copy (`/<path>.md`) when it exists.
- Observed on classic GitHub Pages (legacy build, `remote_theme`; checked 2026-10-30 on one sample site):
  - Raw copies at `/<name>.md` and `/<dir>/index.md` were served as `text/markdown; charset=utf-8` (byte-identical); `llms.txt` as `text/plain; charset=utf-8`.
  - HTML pages carried `rel="alternate" type="text/markdown"` and `rel="describedby"`.
  - `remote_theme` of this public theme worked from a private repository (Pages sites built from private repos remain public unless access control is set). Cache/CDN, other extensions, and non-English pages were not verified.

Stub and generator details:
- Source `<name>.md`. The twin comes from either
  - the opt-in generator `plugins: [jekyll-theme-modootoday]` (Jekyll 4 or an Actions build; not run by the classic GitHub Pages build, which allows only whitelisted plugins), or
  - a stub `<name>.md.txt` next to it with only `layout: twin`, `twin_of`, `permalink` and no body (works everywhere).
    - `twin_of` is relative to the stub (e.g. `twin_of: install.md` in `guides/install.md.txt`); a site-root path fails with "Could not locate the included file".
    - Liquid cannot create output files, so classic GitHub Pages requires one stub per page.
    The stub may instead sit at the same relative path under `generated/` when it also sets `path:` to its place beside the page (`path: guides/install.md.txt` in `generated/guides/install.md.txt`); `twin_of` then resolves from that path. This theme's docs site keeps its stubs there, and `--twins` looks in both places.
  Both produce the same page; a stub wins over the generator. `twin: false` opts a page out, and error pages (`layout: error`) have none.
- Output: `index.md` → `/index.md`, others → `/<dir>/<name>/index.md`; other languages under `/<lang>/`. A translation beside its source sets that URL as its `permalink` (`permalink: /ko/guides/install/` in `guides/install.ko.md`), and its twin follows it (`/ko/guides/install/index.md`).
- Twin body is **byte-identical** to the source minus front matter (no added headers; put extra info in `llms.txt`), except:
  - Relative links naming a source file (`[Upgrade](upgrade.md#x)`, ref defs, images) point at the target's twin URL (or page/post/file URL when it has no twin); absolute with `url:`, else root-relative.
  - Links in code, URL links (`../upgrade/`), and non-source targets stay as written. Source-mode raw copies keep original links.
  - Front matter `summary:` and `sources:` add a quoted first line and closing `## Sources` list; `translation_of` adds a `> [!NOTE]` alert before the body (`--twins` rebuilds both).
- `llms.txt` and `llms-full.txt` exist at `/` and `/<lang>/` for each language with pages.
  - `llms.txt` follows llmstxt.org (`# Title`, `>` summary, `## Section` lists of `- [Name](url): note`).
  - `llms-full.txt` (common convention) contains every page body of that language with twin link targets, separated by blank lines. Both use layouts `llms` / `llms-full`.
- The `default` layout adds `<link rel="alternate" type="text/markdown" href=".../index.md">` when the twin exists and `<link rel="describedby" type="text/plain">` to the nearest `/<lang>/llms.txt` or `/llms.txt`.
- With `--twins` and `modootoday.twins: source`: a front-matter-less page needs a rendered page (`<name>.html` or `<name>/index.html`) and a byte-identical raw copy at its source path.
- With `--twins`: a missing or non-identical twin (link targets aside) is an error (`README.md`, `twin: false` and `layout: error` excepted), so is a rewritten link that reaches no file in the build, a stub must use `layout: twin` with an empty body, `llms.txt` must start with `# `, and `llms-full.txt` must contain every page body of its language.
- With `--aliases`: every declared alias exists, a flat alias is byte-identical to the twin, and an HTML alias's refresh target and canonical are the page URL.
- `modootoday-stubs SRC --twins --write` writes the missing stubs and deletes stubs whose page is gone; without `--write` it only lists them, and `--check` exits 1 when anything would change.
- Twins and the checker assume directory URLs (`permalink: pretty` or `/<name>/`); with `.html` permalinks the generator writes `/<name>.md` but the checker still expects `/<name>/index.md`.
- Twin bodies go through Liquid (`include_relative`); bodies must not contain Liquid (already forbidden in §4).

## 6. Known limitations
- `##` inside an alert, quote or list item stays a checker error rather than a supported form: GitHub would render an `h2` inside the box, but sections split only on column-0 `## `. Use `###` or bold text there. Alerts nested in lists, tables or quotes are errors because GitHub renders only top-level alerts.
- Alert conversion depends on kramdown's output string (`<blockquote>` followed by `  <p>[!TYPE]`) and section splitting on top-level `<h2` starting a line. Tested with kramdown 2.4 (github-pages 232) and Jekyll 4; leftovers are detected by the checker.
- kramdown differences that the checker does not flag: smart quotes and dashes (`"a" -- b` → “a” – b; GitHub leaves them), `#` headings indented one space are paragraphs, and `\|` inside a code span in a table cell keeps the backslash in kramdown (GitHub shows `|`). Avoid `|` in table code spans.
- Liquid inside code (`{ { }}`) is still processed by Jekyll before kramdown; such pages need `{ % raw %}` on the Jekyll side, which itself shows on GitHub.
- The stylesheet uses Sass `@import` so it compiles with both Ruby Sass (GitHub Pages) and Dart Sass (Jekyll 4); Dart Sass prints deprecation warnings unless the site sets `sass: {silence_deprecations: [import, global-builtin]}` (jekyll-sass-converter ≥ 3.1). Custom properties holding Sass values must interpolate (`--x: #{$v}`); Ruby Sass prints `$v` literally.
- Print extensions (opt-in via `modootoday.print: {size: A4|Letter, footer: "..."}`, page `print: workbook|paper`, section `print: false|only|{break: none, page: landscape}`):
  - On `workbook`/`paper` pages, `---` starts a new printed page while remaining a divider on GitHub/web. `print: only` sections stay in HTML and twins, so keep secrets out. Existing `modootoday.print: true` output is unchanged.
- Component classes are `mt-*`.
- Lists without a class get `margin-top: .3em` between items (`:where(:not([class])) > li + li`). A layout or include that turns an unclassed Markdown list into a grid or flex row (for example `.c-body > ul`) puts `mt-flat-list` on an ancestor to drop that gap; a list with any class of its own is already exempt.
- CTA buttons need `:has()`; without it they stay links.

## 7. Design tokens artifact
CI generates a DTCG `tokens.json` from the Sass token maps (`script/tokens-json`) and uploads it as a build artifact. It is read-only: edit the Sass maps, never the JSON. A test keeps it consistent with the built CSS.
<!-- spec:docs-index:end -->
