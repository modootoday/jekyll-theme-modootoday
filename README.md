# jekyll-theme-modootoday

A Jekyll theme that keeps page bodies in plain GitHub Markdown and styles them with layouts, includes and CSS.

[![CI](https://github.com/modootoday/jekyll-theme-modootoday/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/modootoday/jekyll-theme-modootoday/actions/workflows/ci.yml)
[![Gem Version](https://img.shields.io/gem/v/jekyll-theme-modootoday)](https://rubygems.org/gems/jekyll-theme-modootoday)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

[Documentation](https://modootoday.github.io/jekyll-theme-modootoday/) · [한국어](README.ko.md) · [日本語](README.ja.md)

## Why

- **Only standard Markdown in your pages.** GFM plus GitHub alerts; the same file reads well on github.com. Works on GitHub Pages (Liquid-only `remote_theme`) and Jekyll 4 (plus optional `modootoday.build`, `jekyll-modootoday-native`, and the 8-crate `jekyll-modootoday` workspace).
- **Components without markup.** Alerts, status badges, card grids, tabs, buttons, accordion, steps, timeline and more come from plain Markdown patterns. `sections:` adds `c: split` (`visual:` include or code), `bleed:` bands, `reveal:` fade-ins, four-column cards, and split heroes.
- **Page families.** Layouts beyond docs ([the full list](https://modootoday.github.io/jekyll-theme-modootoday/reference/api/#layouts)): home, blog and news, directory (team, jobs, events, sponsors, portfolio), detail pages, marketing (pricing, feature, contact, links), documents (legal, resume) and docs extras (reference, changelog, roadmap, glossary, course, book). Five presets (studio, editorial, product, terminal, stage) restyle a site from one key ([Customize > Presets](https://modootoday.github.io/jekyll-theme-modootoday/guides/customize/#presets)), and fourteen starter sites are template repositories with live demos ([Install > Starter sites](https://modootoday.github.io/jekyll-theme-modootoday/guides/install/#starter-sites)).
- **23 languages, LTR and RTL.** Localized theme labels, language menu, `hreflang`, and RTL layouts. **Readable by agents:** Markdown twins, `llms.txt`, and `llms-full.txt`.
- **Accessible, checked, and extensible.** Keyboard shortcuts, visible focus, safe areas, 44 px touch targets, high contrast, reduced motion, and `modootoday-check`; optional search, theme toggle, Mermaid/KaTeX (page-scoped), static SVG/MathML, and schema.org JSON-LD.

## Install
Gem (`theme:` in `_config.yml`: `theme: jekyll-theme-modootoday`):

```ruby
# Gemfile
gem "jekyll-theme-modootoday", "~> 2.15"
```

Classic GitHub Pages without a Gemfile (`remote_theme:`, pinned to a tag or commit; see [Install guide](https://modootoday.github.io/jekyll-theme-modootoday/guides/install/)):

```yaml
# _config.yml
remote_theme: modootoday/jekyll-theme-modootoday@v2.15.0
plugins: [jekyll-remote-theme]
```

## Quick start

```sh
mkdir my-docs && cd my-docs
printf 'source "https://rubygems.org"\ngem "jekyll", "~> 4.4"\ngem "jekyll-theme-modootoday", "~> 2.15"\n' > Gemfile
printf 'theme: jekyll-theme-modootoday\nmarkdown: kramdown\nkramdown: {input: GFM}\nsass: {style: compressed, silence_deprecations: [import, global-builtin]}\n' > _config.yml
printf -- '---\nlayout: doc\ntitle: Home\n---\n# Hello\n\n> [!TIP]\n> Plain Markdown, styled.\n' > index.md
bundle install && bundle exec jekyll build
bundle exec modootoday-check . _site
```

Walkthrough: [Write your first page](https://modootoday.github.io/jekyll-theme-modootoday/guides/first-page/).

## Concepts

- **Plain body, rich layout.** The body is GFM; `sections:` front matter maps each `##` to a component. See [Components](https://modootoday.github.io/jekyll-theme-modootoday/components/) and the [kitchen sink](https://modootoday.github.io/jekyll-theme-modootoday/components/kitchen-sink/).
- **Rules.** What may appear in a body, and what each pattern becomes, is defined in [RULES.md](RULES.md) (`md-components v1`).
- **Plain Jekyll first.** A site `jekyll new` made builds once the theme line in `_config.yml` and the theme gem in the `Gemfile` (in place of `gem "minima"`) change: `layout: page`, the home post list, `header_pages` or titled pages in the header, and `author:` in every shape. See [Migrate and upgrade](https://modootoday.github.io/jekyll-theme-modootoday/guides/upgrade/).
- **Settings and tokens.** One `modootoday:` block in `_config.yml`, CSS custom properties `--mt-*` that a site sets from one Sass hook (`_sass/modootoday/_site.scss`, no inline style), one Sass partial per component. See [Configuration](https://modootoday.github.io/jekyll-theme-modootoday/guides/configuration/) and [Customize](https://modootoday.github.io/jekyll-theme-modootoday/guides/customize/).
- **Blog and news.** `blog`, `news`, `news-article`, `author` and `feed` layouts: paginated card lists (list, grid, magazine), bylines from `_data/authors.yml`, series, related posts, share, JSON-LD, per-language Atom feeds; Liquid only, styles and script in an optional bundle. See [Blog and news](https://modootoday.github.io/jekyll-theme-modootoday/layouts/blog-news/).
- **Pages from data.** `modootoday.records` gives every record of a `_data` file its own page on classic Pages: `modootoday-stubs --records` writes one front-matter-only page per record, a directory page with `records:` lists them, and `modootoday-check --byte-exact=api` proves a folder is published byte for byte. See [Generated pages](https://modootoday.github.io/jekyll-theme-modootoday/recipes/generated-pages/).
- **Twins.** Every page can have a Markdown twin for agents, published in one of three ways; see [AI agents](#ai-agents) below.

## Commands

Both commands are also listed on the [Command line](https://modootoday.github.io/jekyll-theme-modootoday/reference/cli/) page. `modootoday-check SRC SITE [options]` (run after `jekyll build`):
<!-- commands:begin (generated by script/readme-commands; do not edit) -->

| Option | Checks |
|---|---|
| `SRC SITE` | always: front matter, `md-components v1` syntax, alerts, badges, fences, and `sections:` counts; `_data/i18n`, `_data/components.yml`, and translated page parity; Sass/CSS portability, token hook, `site_css`/`scripts`/`preload`, figures (`diagrams:`, static math, `chart:`, `widget:`, `filter:`); `search.json`, `modootoday.color` contrast (beyond `color`, use axe/Lighthouse), `preset`, `showcase`; schema.org JSON-LD (v30 `Quantity`), `summary:`/`sources:`, `robots.txt`, `sitemap`, `schemamap`, `schema-feed`, IndexNow, Static Agent Marketplace `0.1.0-draft`, `records`, `pwa`, and `banner.release` (full list: `reference/cli/`) |
| `--aaa` | evaluate the 6-pillar 100-point AAA starter scorecard and Hard Gates (supports `--report=json\|md\|sarif` and `--output=PATH`) |
| `--twins` | every page has a Markdown twin of its source text (links aimed at the site), per-language `llms.txt` and `llms-full.txt` |
| `--links` | same-site links in the built HTML (`a`, `link`, `img`, `script`, `source srcset`) point at files that exist and `#` fragments match an `id` or `a[name]` on the target page; external URLs are not fetched unless `--external` is also passed. Warnings, failures with `--strict`; needs the nokogiri gem, and fails the run without it |
| `--external` | with `--links`, opt into SSRF-guarded outbound HTTP `HEAD` checks on external `http://`/`https://` URLs (off by default) |
| `--freshness[=DAYS]` | warn on stale `last_modified_at` (default `180` days) and broken backticked repo paths (`lib/`, `script/`, `_includes/`, `_layouts/`, `assets/`, `crates/`) |
| `--llms-budget[=TOKENS]` | check built `llms*.txt` UTF-8 token budget (default `100000`) and emit warnings on overrun |
| `--code-lint` | validate front matter and fenced `json`, `jsonl`/`ndjson`, `yaml`/`yml`, `xml`/`svg`, and `ruby`/`rb` code blocks |
| `--doc-drift[=MANIFEST]` | verify documented repo paths, `--flags`, and manifest symbols against disk with symlink-safe containment |
| `--jobs=N` | run independent rule groups across `N` worker processes (`1`..`8`, default `1`; deterministic output identical to `--jobs=1`) |
| `--report=json|md|sarif` | emit a deterministic AEO audit summary as JSON, Markdown, or SARIF 2.1.0 instead of default line text |
| `--output=PATH` | write `--report` output to PATH instead of stdout |
| `--aliases` | the URL aliases `modootoday.aliases` declares: `/<page>.md` byte-identical to the twin (`md`), `/<page>.html` redirecting to the page with the page URL as canonical (`html`); two pages with one alias, or an alias over another source file, fail |
| `--byte-exact=DIR,...` | files under these source folders (an API, downloads) are in the build with the same sha256; a folder under `_` or `.` or excluded, a file with front matter, or one Jekyll converts (Markdown, Sass) fails |
| `--config=FILE,...` | read the site settings from these files instead of `SRC/_config.yml`, merged in order with later keys winning, as `jekyll build --config` does; a missing file fails |
| `--github-pages[=VERSION]` | `Gemfile.lock` pins `github-pages` VERSION (default 232) |
| `--schema-recommended` | also warn about schema.org properties Google Search recommends (author, image, dates, ...) that a JSON-LD node lacks |
| `--rich-results` | also warn where a JSON-LD node misses what Google Search requires for its rich result (JobPosting with `jobLocation.address.addressCountry` or remote work, Event with a `PostalAddress` or `VirtualLocation`, every `BreadcrumbList` item with position, name and item, SoftwareApplication with `offers.price` and a rating or review, Product with a review, rating or offer, ProfilePage with a named `mainEntity`) and about markup for retired rich results (FAQ, HowTo, the sitelinks search box, and the June 2025 phase-outs: Course info, ClaimReview, estimated salary, learning video, special announcement, Book Actions) |
| `--strict-schema` | promote nested schema.org object problems to errors (default in `2.0.0`); same as `modootoday.schema.strict: true` |
| `--no-strict-schema` | demote nested schema.org object errors to warnings during transition; same as `modootoday.schema.strict: false` |
| `--strict` | warnings fail the run |
| `--i18n` | `_data/i18n/<lang>.yml` against the theme registry (`i18n/en.yml` in the gem): unknown keys, `%{name}` placeholder mismatches, and pages marked `translation: pending` |
| `--i18n-pages` | warn about default-language pages with no translation in a `modootoday.full_languages` language (the page with the same `ref:`, else `<name>.<lang>.md` beside it or the same path under `<lang>/`) and about translations without `source_rev` or whose source changed since it; with `--strict` they fail. A translation beside its source whose `permalink` is not the source's URL under `/<lang>` is an error |
| `--i18n-init=LANG,...` | copy the theme's catalogs (`i18n/<lang>.yml`, 23 languages) into `SRC/_data/i18n/` as a starting point for overrides (optional; the theme already uses them), and list keys an existing catalog lacks |
| `--diagrams` | instead of checking, print the static diagrams whose SVG is missing or stale as JSON (`page`, `name`, `line`, `fence`, `digest`, `files`, `reason`) and exit 1 when there is any; SITE may be omitted. A pre-commit hook or a render script reads it |
| `--math` | with `modootoday.math.mode: static`, instead of checking, print the `_data/math` files whose page has math blocks without an entry or with a stale one as JSON (`key`, `file`, `page`, `blocks` with `line`, `tex` and `digest`, `reason`) and exit 1 when there is any; SITE may be omitted. `script/figures/math.mjs` reads it |
| `--gh` | also render each page with `gh api markdown` (network, `gh` login) |
| `--help, -h` | print usage and options (`--help=markdown` prints the README table) |
| `--version` | print the gem version and the rules version, such as `modootoday-check 1.13.0 (rules md-components v1)` |

<!-- commands:end -->
`modootoday-stubs SRC [options]` (writes the stub pages for twins, URL aliases and record pages; run before `jekyll build`):
<!-- stubs:begin (generated by script/readme-commands; do not edit) -->

| Option | Does |
|---|---|
| `SRC` | the site source; without `--write` or `--check` nothing is written and the planned creates, updates and deletes are listed |
| `--twins` | a stub `<name>.md.txt` per page (`layout: twin`) for its twin at `/<name>/index.md` |
| `--aliases` | the aliases `modootoday.aliases` turns on: `md` a stub `<name>.flat.md.txt` (`layout: twin`) at `/<name>.md`, `html` a stub `<name>.html.md.txt` (`layout: redirect`) at `/<name>.html` |
| `--records[=SET,...]` | a page `<dir>/<key>.md` per record of each set in `modootoday.records` (or only the named sets): front matter only, with the title, description, permalink and `record:` the layout reads |
| `--pwa` | the files `modootoday.pwa` needs (with `enabled: true` or `kill`): `manifest.webmanifest`, the service worker `sw.js` and the offline pages `offline.md` and `offline.<lang>.md` for each `full_languages` entry; never pruned, and a site file already at one of those paths is never overwritten |
| `--last-modified` | set `last_modified_at:` in the front matter of every page, post and document of a collection with `output: true` to the author date of the newest commit that changed the file other than in that line (so committing the stamp does not move it); files git does not track, record pages, `layout: redirect` pages, PWA stubs and `last_modified_at: false` are left alone. Needs the full git history |
| `--source-revs` | write `_data/source_revs.yml` mapping each translated default-language page URL to its current `source_rev` hash for opt-in `modootoday.translation_lag: true` notices |
| `--translation-lag` | report missing translations, missing `source_rev`, and stale `source_rev` entries per configured language (pair with `--json`) |
| `--precompute` | write deterministic `_data/build_index.json` (schema v1) for O(1) Liquid lookups on Track A and Track B |
| `--ide` | non-destructively merge `yaml.schemas` mappings for `_config.yml` and front matter into `.vscode/settings.json` |
| `--federate` | sync local multi-repo docs listed in `_data/federation.yml` with link rewrites and `source_rev` manifest tracking |
| `--snapshot-version=VER` | snapshot current Markdown docs under a version prefix (`--noindex`, `--force`, `--out=DIR`) |
| `--eject=NS/ID|list` | copy projected `_includes/`, `_sass/`, and optional `assets/` files for a colocated component into `SRC` (or list all components) |
| `--openapi=SPEC` | generate deterministic `md-components v1` API reference pages from an OpenAPI 3.x JSON or YAML spec (default output: `SRC/api-reference`) |
| `--samples` | with `--openapi=SPEC`, emit multi-language `c: tabs` request samples (`cURL`, `JavaScript`, `Python`, `Go`, `Ruby`, `HTTPie`) |
| `--try-it` | with `--openapi=SPEC`, emit `openapi_try:` front matter payloads for the opt-in `openapi-try` click-to-run facade |
| `--spec=KIND:PATH` | generate deterministic `md-components v1` reference pages from `graphql:PATH` (SDL) or `asyncapi:PATH` (2.x/3.x JSON/YAML) |
| `--academic=KIND:PATH` | convert `bib:FILE` (BibTeX/CSL-JSON, optional `--csl=apa\|ieee\|chicago`), `ipynb:PATH` (nbformat v4, safe `text/markdown`, `text/latex`, and sanitized static `image/svg+xml` outputs), or `marimo:PATH` (`.py`) into static `md-components v1` files |
| `--csl=STYLE` | with `--academic=bib:FILE`, format citations using `apa` (APA 7th), `ieee`, or `chicago` (Chicago 17th author-date) preset |
| `--cms=sveltia` | generate deterministic Sveltia CMS `config.yml` and `index.html` from site contracts (default output: `SRC/admin`) |
| `--out=DIR` | output directory relative to `SRC` for `--openapi`, `--spec`, `--academic`, `--snapshot-version`, or `--cms` |
| `--write` | write the planned stubs; files whose content is already right are not touched |
| `--check` | write nothing; exit 1 when a stub is missing, out of date or orphaned |
| `--no-prune` | keep orphan stubs (by default a twin stub whose page is gone, an alias stub no page wants, or a record page whose record is gone, is deleted) |
| `--json` | print the plan as JSON (`mode`, `kinds`, `changes` with `path`, `action`, `reason`) |
| `--quiet` | print only drift found by `--check` and errors |
| `--help, -h` | print usage and options (`--help=markdown` prints the README table) |
| `--version` | print the gem version and the rules version, such as `modootoday-stubs 1.13.0 (rules md-components v1)` |

<!-- stubs:end -->
## AI agents
Every page `guide.md` has a twin at `/guide/index.md` (`rel="alternate" type="text/markdown"`) with `llms.txt` / `llms-full.txt` at `/` and `/<lang>/`, generated by Jekyll 4 (`plugins: [jekyll-theme-modootoday]`) or `modootoday-stubs SRC --twins --write` (`--aliases`, `--agent-skill` `SKILL.md.txt` byte-verified by `modootoday-check`) on GitHub Pages. See [AI agents](https://modootoday.github.io/jekyll-theme-modootoday/guides/agents/), [RULES.md §5a](RULES.md#5a-markdown-twins), `modootoday-marketplace` (`0.1.0-draft`), and [llms.txt](https://modootoday.github.io/jekyll-theme-modootoday/llms.txt).
## Guides
- **Start:** [Docs site](https://modootoday.github.io/jekyll-theme-modootoday/) ([`docs/`](docs/)) · [Install](https://modootoday.github.io/jekyll-theme-modootoday/guides/install/) · [First page](https://modootoday.github.io/jekyll-theme-modootoday/guides/first-page/) · [Configuration](https://modootoday.github.io/jekyll-theme-modootoday/guides/configuration/) · [Customize](https://modootoday.github.io/jekyll-theme-modootoday/guides/customize/) · [Migrate and upgrade](https://modootoday.github.io/jekyll-theme-modootoday/guides/upgrade/)
- **Components & Layouts:** [Components](https://modootoday.github.io/jekyll-theme-modootoday/components/) · [Layouts](https://modootoday.github.io/jekyll-theme-modootoday/layouts/) · [Blog and news](https://modootoday.github.io/jekyll-theme-modootoday/layouts/blog-news/) · [Recipes](https://modootoday.github.io/jekyll-theme-modootoday/recipes/) · [Math and diagrams](https://modootoday.github.io/jekyll-theme-modootoday/recipes/figures/math-diagrams/) · [Charts](https://modootoday.github.io/jekyll-theme-modootoday/recipes/figures/charts/) · [Widgets](https://modootoday.github.io/jekyll-theme-modootoday/recipes/figures/widgets/)
- **Topics & Reference:** [Generated pages](https://modootoday.github.io/jekyll-theme-modootoday/recipes/generated-pages/) · [Search](https://modootoday.github.io/jekyll-theme-modootoday/recipes/search/) · [Brand tokens](https://modootoday.github.io/jekyll-theme-modootoday/recipes/brand-tokens/) · [CSP](https://modootoday.github.io/jekyll-theme-modootoday/recipes/csp/) · [AI agents](https://modootoday.github.io/jekyll-theme-modootoday/guides/agents/) · [Translation](https://modootoday.github.io/jekyll-theme-modootoday/guides/translation/) · [Structured data](https://modootoday.github.io/jekyll-theme-modootoday/guides/structured-data/) · [Accessibility](https://modootoday.github.io/jekyll-theme-modootoday/guides/accessibility/) · [Performance](https://modootoday.github.io/jekyll-theme-modootoday/guides/performance/) · [API](https://modootoday.github.io/jekyll-theme-modootoday/reference/api/) · [CLI](https://modootoday.github.io/jekyll-theme-modootoday/reference/cli/) · [Roadmap](https://modootoday.github.io/jekyll-theme-modootoday/reference/roadmap/) · [Changelog](https://modootoday.github.io/jekyll-theme-modootoday/reference/changelog/) ([file](CHANGELOG.md)) · [Security](SECURITY.md) · [CoC](CODE_OF_CONDUCT.md) · [Requirements](https://modootoday.github.io/jekyll-theme-modootoday/guides/install/#requirements)

## Exit codes

| Code | Meaning |
|---|---|
| 0 | no problems (`modootoday-stubs`: nothing to do, previewed or written) |
| 1 | problems found (listed on stderr) or bad usage (`modootoday-stubs`: `--check` found drift) |
| 2 | `modootoday-stubs`: bad usage or a `_config.yml` error |
| 3 | `modootoday-stubs`: a data error (front matter, unsafe permalink, alias conflict, a record without a key or with a duplicate key) |

## Contributing
Issues and PRs are welcome. English is the canonical language; translations follow it. ([CONTRIBUTING.md](CONTRIBUTING.md)). The 14 starters (`docs`, `blog`, `landing`, `saas`, `help-center`, `portfolio`, `company`, `oss`, `course`, `newsroom`, `conference`, `podcast`, `marketplace`, `print`) live in [`example/`](example/) as submodules (`example/starters.yml`); `bundle exec rake starters:render` builds both GitHub Pages (`remote_theme`) and Jekyll 4 trees, scored by `modootoday-check --aaa` (`rake starters:aaa`).
## License
[MIT](LICENSE) © modootoday (모두의오늘)
