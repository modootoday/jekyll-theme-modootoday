---
nav_order: 20
title: Command line
description: Every option of modootoday-check, modootoday-stubs and modootoday-marketplace, and what each exit code means.
last_modified_at: 2026-12-21T09:15:45+00:00
---
# Command line

The theme gem ships three commands. `modootoday-check` reads your sources and the built site and reports anything that would not render the same on github.com or break a rule; run it after `jekyll build`. It reads the pages Jekyll reads: not the SITE folder, and not folders whose name starts with `_` (such as another build in `_site_ko`) other than `_posts`, `_drafts`, collections and folders that `include:` lists. `modootoday-stubs` writes the stub pages that classic GitHub Pages needs for twins, URL aliases and record pages; run it before the build. `modootoday-marketplace` generates Static Agent Marketplace `0.1.0-draft` catalogs, archives, and discovery documents before Jekyll runs. [Install > Verify the build](../guides/install.md#verify-the-build) shows how to run them with and without the gem.

## Options

The tables come from each command's `--help=markdown`.

<!-- spec:docs-index:begin -->
### modootoday-check

`modootoday-check SRC SITE [options]`

| Option | Checks |
|---|---|
| `SRC SITE` | always: front matter, forbidden syntax, alerts, fence info strings, status/tag/kbd values (since is rejected), `sections:` count, `feed:` (false, or a site path to an Atom feed page in the build), `_data/i18n/<lang>.yml` keys against the default language and translated pages against default-language pages, `_data/components.yml` (keys, slot contract counts per section, `parts` against `api.md` and the built HTML), Sass/CSS rules, the token hook `_sass/modootoday/_site.scss` (only the three override maps, known token names), `site_css`, `preload` and `scripts` files present in the build, `script:` and `poster:` on hero and section items (a registered script, a sized poster that exists), `filter:` on section items and pages (a list or table to filter, a `facet` column the table has), `chart:` lines and `c: chart` sections (a type and options, a table or a `_data/charts` file, number cells), `widget:` lines, `widget_props` and `c: widget` sections (an element a `modootoday.scripts` entry defines, plain prop values, a lead paragraph), `diagrams:` (an entry per Mermaid fence, `alt`, the SVG files, an SVG drawn from another fence), static math (an entry per math block in `_data/math`, entries rendered from other TeX, no inline math), `modootoday.search` keys and collections, `modootoday.webmcp`, `modootoday.translation_lag`, `modootoday.color` (hex values; text on the primary color below 4.5:1 in light or dark mode fails; with `accent_foreground`, chart series 1 below 3:1 on the page is a warning), `modootoday.preset` (editorial, product, stage, studio or terminal), `modootoday.showcase` (also in `_config.demo.yml`) and, while it is enabled, the robots `noindex` on every built page (warning), `search.json` over 1.5 MB (warning), unconverted markers in the build (alerts, status badges, a table left as a paragraph of pipes because no blank line came before it), schema.org JSON-LD in the build (valid JSON, vocabulary, required properties per type, absolute URLs, ISO 8601 dates, one graph per page, agreement with Open Graph, a `DefinedTerm` page's `term_set` glossary, Schema.org v30 `Quantity` subclasses), `modootoday.schema.faq`, front matter `summary:` (text; a warning past 300 characters) and `sources:` (strings or `{title, url}` maps with an http(s) URL or a site path), a `robots.txt` stub with `layout: robots` (its `ai:` preset, `usage_ai_training:`, `content_usage:`, `disallow:`, `sitemaps:` and `schemamap:`, and a warning under a `baseurl`, where crawlers never read it), `layout: sitemap`, `layout: schemamap` and `layout: schema-feed` (`.jsonl`), `modootoday.marketplace` and Static Agent Marketplace `0.1.0-draft` outputs (`SHA256SUMS`, canonical JSON/ZIP, disallowed `.well-known/` entries, site-root containment), a site with `url:` and no sitemap (warning), a page with a robots `noindex` that the built `sitemap.xml` lists (warning), a body that opens with the `# ` title a layout already prints as the h1 (warning), an IndexNow key file (`layout: indexnow`: its file name, the key, is 8 to 128 letters, digits or `-`; a warning in a folder, under a `baseurl` or for a second file), `modootoday.robots` and front matter `robots:` (only `noindex`, `index`, `nofollow`, `noimageindex`, `notranslate`, `indexifembedded`, `none`, `all`, `nosnippet`, `max_snippet`, `max_image_preview`, `max_video_preview`, `noarchive`, `unavailable_after`, `bing_grounding`, `bing_training`, with valid values), `modootoday.records` (a page per record and a record per page, as `modootoday-stubs --records --check` judges), `modootoday.pwa` (its keys and icons, the stub `modootoday-stubs --pwa` writes, the built manifest's fields, icon files and their PNG sizes, the manifest link on every page), `modootoday.banner.release: latest` with no release banner on the built home page (warning). Color contrast is not checked beyond `modootoday.color`: token overrides, site CSS, images and text over pictures need a browser audit (axe, Lighthouse) |
| `--twins` | every page has a Markdown twin of its source text (links aimed at the site), per-language `llms.txt` and `llms-full.txt` |
| `--links` | same-site links in the built HTML (`a`, `link`, `img`, `script`, `source srcset`) point at files that exist and `#` fragments match an `id` or `a[name]` on the target page; external URLs are not fetched; a relative link to a `.md` file that is not in the build names the jekyll-relative-links plugin. Warnings, failures with `--strict`; needs the nokogiri gem, and fails the run without it |
| `--aliases` | the URL aliases `modootoday.aliases` declares: `/<page>.md` byte-identical to the twin (`md`), `/<page>.html` redirecting to the page with the page URL as canonical (`html`); two pages with one alias, or an alias over another source file, fail |
| `--byte-exact=DIR,...` | files under these source folders (an API, downloads) are in the build with the same sha256; a folder under `_` or `.` or excluded, a file with front matter, or one Jekyll converts (Markdown, Sass) fails |
| `--config=FILE,...` | read the site settings from these files instead of `SRC/_config.yml`, merged in order with later keys winning, as `jekyll build --config` does; a missing file fails |
| `--github-pages[=VERSION]` | `Gemfile.lock` pins `github-pages` VERSION (default 232) |
| `--schema-recommended` | also warn about schema.org properties Google Search recommends (author, image, dates, ...) that a JSON-LD node lacks |
| `--rich-results` | also warn where a JSON-LD node misses what Google Search requires for its rich result (JobPosting with `jobLocation.address.addressCountry` or remote work, Event with a `PostalAddress` or `VirtualLocation`, every `BreadcrumbList` item with position, name and item, SoftwareApplication with `offers.price` and a rating or review, Product with a review, rating or offer, ProfilePage with a named `mainEntity`) and about markup for retired rich results (FAQ, HowTo, the sitelinks search box, and the June 2025 phase-outs: Course info, ClaimReview, estimated salary, learning video, special announcement, Book Actions) |
| `--strict-schema` | promote nested schema.org object warnings (such as `Offer` lacking `price` or `priceCurrency`) to errors; same as `modootoday.schema.strict: true` |
| `--strict` | warnings fail the run |
| `--i18n` | `_data/i18n/<lang>.yml` against the theme registry (`i18n/en.yml` in the gem): unknown keys, `%{name}` placeholder mismatches, and pages marked `translation: pending` |
| `--i18n-pages` | warn about default-language pages with no translation in a `modootoday.full_languages` language (the page with the same `ref:`, else `<name>.<lang>.md` beside it or the same path under `<lang>/`) and about translations without `source_rev` or whose source changed since it; with `--strict` they fail. A translation beside its source whose `permalink` is not the source's URL under `/<lang>` is an error |
| `--i18n-init=LANG,...` | copy the theme's catalogs (`i18n/<lang>.yml`, 23 languages) into `SRC/_data/i18n/` as a starting point for overrides (optional; the theme already uses them), and list keys an existing catalog lacks |
| `--diagrams` | instead of checking, print the static diagrams whose SVG is missing or stale as JSON (`page`, `name`, `line`, `fence`, `digest`, `files`, `reason`) and exit 1 when there is any; SITE may be omitted. A pre-commit hook or a render script reads it |
| `--math` | with `modootoday.math.mode: static`, instead of checking, print the `_data/math` files whose page has math blocks without an entry or with a stale one as JSON (`key`, `file`, `page`, `blocks` with `line`, `tex` and `digest`, `reason`) and exit 1 when there is any; SITE may be omitted. `script/figures/math.mjs` reads it |
| `--gh` | also render each page with `gh api markdown` (network, `gh` login) |
| `--help, -h` | print usage and options (`--help=markdown` prints the README table) |
| `--version` | print the gem version and the rules version, such as `modootoday-check 1.13.0 (rules md-components v1)` |

### modootoday-stubs

`modootoday-stubs SRC [options]`

| Option | Does |
|---|---|
| `SRC` | the site source; without `--write` or `--check` nothing is written and the planned creates, updates and deletes are listed |
| `--twins` | a stub `<name>.md.txt` per page (`layout: twin`) for its twin at `/<name>/index.md` |
| `--aliases` | the aliases `modootoday.aliases` turns on: `md` a stub `<name>.flat.md.txt` (`layout: twin`) at `/<name>.md`, `html` a stub `<name>.html.md.txt` (`layout: redirect`) at `/<name>.html` |
| `--records[=SET,...]` | a page `<dir>/<key>.md` per record of each set in `modootoday.records` (or only the named sets): front matter only, with the title, description, permalink and `record:` the layout reads |
| `--pwa` | the files `modootoday.pwa` needs (with `enabled: true` or `kill`): `manifest.webmanifest`, the service worker `sw.js` and the offline pages `offline.md` and `offline.<lang>.md` for each `full_languages` entry; never pruned, and a site file already at one of those paths is never overwritten |
| `--last-modified` | set `last_modified_at:` in the front matter of every page, post and document of a collection with `output: true` to the author date of the newest commit that changed the file other than in that line (so committing the stamp does not move it); files git does not track, record pages, `layout: redirect` pages, PWA stubs and `last_modified_at: false` are left alone. Needs the full git history |
| `--source-revs` | write `_data/source_revs.yml` mapping each translated default-language page URL to its current `source_rev` hash for opt-in `modootoday.translation_lag: true` notices |
| `--write` | write the planned stubs; files whose content is already right are not touched |
| `--check` | write nothing; exit 1 when a stub is missing, out of date or orphaned |
| `--no-prune` | keep orphan stubs (by default a twin stub whose page is gone, an alias stub no page wants, or a record page whose record is gone, is deleted) |
| `--json` | print the plan as JSON (`mode`, `kinds`, `changes` with `path`, `action`, `reason`) |
| `--quiet` | print only drift found by `--check` and errors |
| `--help, -h` | print usage and options (`--help=markdown` prints the README table) |
| `--version` | print the gem version and the rules version, such as `modootoday-stubs 1.13.0 (rules md-components v1)` |

### modootoday-marketplace

`modootoday-marketplace SRC [options]`

| Option | Does |
|---|---|
| `SRC` | site source directory containing `_config.yml` with `modootoday.marketplace` |
| `--input=DIR` | input directory holding `skills/` or `.claude-plugin/marketplace.json` (default: `modootoday.marketplace.input` or `SRC`) |
| `--out=DIR` | output directory for generated SAM artifacts (default: `SRC`) |
| `--lock=PATH` | path to `agent-marketplace.lock.json` (must stay outside `base`, `.well-known`, and `.claude-plugin`) |
| `--write` | write generated files, `_data/agent_marketplace.json`, and updated lock file |
| `--check` | write nothing; exit 1 if generated files drift |
| `--json` | print machine-readable result JSON |
| `--case=DIR` | run a single conformance fixture directory (requires `--out=DIR`) |
| `--fragments` | with `--case=DIR`, also emit `_fragments/` discovery snippets |
| `--help, -h` | print usage and options (`--help=markdown` prints the README table) |
| `--version` | print the gem version and the rules version |

<!-- spec:docs-index:end -->

## Exit codes

| Code | `modootoday-check` | `modootoday-stubs` | `modootoday-marketplace` |
|---|---|---|---|
| 0 | no problems | nothing to do, previewed or written | ok |
| 1 | problems found (listed on stderr) or bad usage | `--check` found drift | validation error or `--check` found drift |
| 2 | — | bad usage or a `_config.yml` error | bad usage or a `_config.yml` error |
| 3 | — | a data error: front matter, an unsafe permalink, an alias conflict, a record without a key or with a duplicate key | — |
