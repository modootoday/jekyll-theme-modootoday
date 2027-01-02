---
nav_order: 20
title: Command line
description: Every option of modootoday-check, modootoday-stubs and modootoday-marketplace, and what each exit code means.
last_modified_at: 2027-01-01T01:17:18+00:00
---
# Command line

The theme gem ships three commands:

- `modootoday-check` reads your sources and built site and flags anything that diverges from github.com or breaks a rule. Run it after `jekyll build`. It scans the same pages Jekyll reads, skipping `SITE` and `_`-prefixed folders (such as `_site_ko`) other than `_posts`, `_drafts`, collections, and `include:` folders.
- `modootoday-stubs` writes stub pages that classic GitHub Pages needs for twins, URL aliases, and record pages. Run it before the build.
- `modootoday-marketplace` generates Static Agent Marketplace `0.1.0-draft` catalogs, archives, and discovery documents before Jekyll runs.

See [Install > Verify the build](../guides/install.md#verify-the-build) for running them with and without the gem.

## Options

The tables come from each command's `--help=markdown`.

<!-- spec:docs-index:begin -->
### modootoday-check

`modootoday-check SRC SITE [options]`

| Option | Checks |
|---|---|
| `SRC SITE` | always: front matter, `md-components v1`, `sections:`, i18n, CSS/figures, `search.json`, `modootoday.color` contrast (beyond `color`, use axe/Lighthouse), JSON-LD, feeds, `robots.txt`, `sitemap`, marketplace, `records`, `pwa`, `banner.release` |
| `--aaa` | evaluate the 6-pillar 100-point AAA starter scorecard and Hard Gates (supports `--report=json\|md\|sarif` and `--output=PATH`) |
| `--twins` | every page has a Markdown twin of its source text (links aimed at the site), per-language `llms.txt` and `llms-full.txt` |
| `--links` | check same-site links and `#` fragments in built HTML (requires nokogiri). Warnings, or errors with `--strict`; external URLs are only fetched with `--external` |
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
| `--rich-results` | warn on missing Google rich-result fields (JobPosting, Event, BreadcrumbList, SoftwareApplication, Product, ProfilePage) and retired markup (FAQ, HowTo, sitelinks search box, June 2025 phase-outs) |
| `--strict-schema` | promote nested schema.org object problems to errors (default in `2.0.0`); same as `modootoday.schema.strict: true` |
| `--no-strict-schema` | demote nested schema.org object errors to warnings during transition; same as `modootoday.schema.strict: false` |
| `--strict` | warnings fail the run |
| `--i18n` | `_data/i18n/<lang>.yml` against the theme registry (`i18n/en.yml` in the gem): unknown keys, `%{name}` placeholder mismatches, and pages marked `translation: pending` |
| `--i18n-pages` | warn on missing translations for `modootoday.full_languages` and missing or stale `source_rev` hashes (`--strict` promotes to errors; wrong sibling `permalink` is an error) |
| `--i18n-init=LANG,...` | copy the theme's catalogs (`i18n/<lang>.yml`, 23 languages) into `SRC/_data/i18n/` as a starting point for overrides (optional; the theme already uses them), and list keys an existing catalog lacks |
| `--diagrams` | print missing or stale static diagram SVGs as JSON and exit 1 when any exist (SITE optional) |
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
| `--last-modified` | set `last_modified_at:` from each tracked file's newest content commit date (skips record, redirect, PWA stub, untracked, and `false` pages; needs full git history) |
| `--source-revs` | write `_data/source_revs.yml` mapping each translated default-language page URL to its current `source_rev` hash for opt-in `modootoday.translation_lag: true` notices |
| `--translation-lag` | report missing translations, missing `source_rev`, and stale `source_rev` entries per configured language (pair with `--json`) |
| `--precompute` | write deterministic `_data/build_index.json` (schema v1) for O(1) Liquid lookups on Track A and Track B |
| `--ide` | non-destructively merge `yaml.schemas` mappings for `_config.yml` and front matter into `.vscode/settings.json` |
| `--federate` | sync local multi-repo docs listed in `_data/federation.yml` with link rewrites and `source_rev` manifest tracking |
| `--snapshot-version=VER` | snapshot current Markdown docs under a version prefix (`--noindex`, `--force`, `--out=DIR`) |
| `--eject=NS/ID|list` | copy projected `_includes/`, `_sass/`, and optional `assets/` files for a colocated component into `SRC` (or list all components) |
| `--openapi=SPEC` | generate deterministic `md-components v1` API reference pages from an OpenAPI 3.x/3.2 JSON or YAML spec (default output: `SRC/api-reference`) |
| `--samples` | with `--openapi=SPEC`, emit multi-language `c: tabs` request samples (`cURL`, `JavaScript`, `Python`, `Go`, `Ruby`, `HTTPie`) with auth/header placeholders |
| `--try-it` | with `--openapi=SPEC`, emit `openapi_try:` front matter payloads (params, servers, summary, auth descriptor) for the opt-in `openapi-try` click-to-run facade |
| `--openapi-diff=OLD:NEW` | compare two OpenAPI 3.x/3.2 specs for breaking and non-breaking changes (deterministic Markdown or `--json`; `--check` exits 1 on breaking changes or drift) |
| `--spec=KIND:PATH` | generate deterministic `md-components v1` reference pages from `graphql:PATH` (SDL) or `asyncapi:PATH` (2.x/3.x JSON/YAML) |
| `--academic=KIND:PATH` | convert `bib:FILE` (BibTeX/CSL-JSON, optional `--csl=apa\|ieee\|chicago`), `ipynb:PATH` (nbformat v4), `marimo:PATH` (`.py`), or `resume:FILE` (JSONResume) into static `md-components v1` files |
| `--resume=FILE` | convert a JSONResume v1.0.0 JSON file into a sanitized `layout: resume` Markdown page (default output: `SRC/resume/index.md`) |
| `--csl=STYLE` | with `--academic=bib:FILE`, format citations using `apa` (APA 7th), `ieee`, or `chicago` (Chicago 17th author-date) preset |
| `--cms=sveltia` | generate deterministic Sveltia CMS `config.yml` and `index.html` from site contracts (default output: `SRC/admin`) |
| `--import=KIND:DIR` | migrate `mkdocs:DIR`, `jtd:DIR`, `chirpy:DIR`, `docusaurus:DIR`, `hugo:DIR`, `starlight:DIR`, or `obsidian:DIR` docs into `md-components v1` (preview by default; `--check` exits 1 on drift; `--write` writes) |
| `--copy-assets` | with `--import=KIND:PATH`, safely copy allowlisted static assets (`.png`, `.jpg`, `.jpeg`, `.webp`, `.avif`, `.svg`, `.gif`, `.pdf`, max 10 MiB, no symlinks) |
| `--out=DIR` | output directory relative to `SRC` for `--openapi`, `--openapi-diff`, `--spec`, `--academic`, `--resume`, `--snapshot-version`, `--cms`, or `--import` |
| `--write` | write the planned stubs; files whose content is already right are not touched |
| `--check` | write nothing; exit 1 when a stub is missing, out of date, orphaned, or `--openapi-diff` finds breaking changes |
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

### modootoday-init

`modootoday-init [options]`

| Option | Does |
|---|---|
| `--starter=NAME` | starter template name from the 14-starter catalog (see `--list`) |
| `--out=DIR` | target directory to scaffold (dry-run by default; refuses non-empty dirs without `--force`) |
| `--preset=NAME` | design preset (`studio`, `editorial`, `product`, `terminal`, `stage`) |
| `--accent=#RRGGBB` | hex brand accent color written to `modootoday.color.accent` |
| `--lang=CODE` | default site language code (default: starter's first language or `en`) |
| `--track=STACK` | build track: `github-pages` (default, Track A) or `jekyll4` (Track B with Actions workflow) |
| `--list` | list all 14 starters and exit 0 |
| `--write` | write planned files (without `--write`, previews only) |
| `--force` | allow writing into a non-empty target directory |
| `--json` | emit structured JSON output |
| `--help, -h` | print usage and options (`--help=markdown` prints a Markdown table) |
| `--version` | print the gem version and rules version |

<!-- spec:docs-index:end -->

## Exit codes

| Code | `modootoday-check` | `modootoday-stubs` | `modootoday-marketplace` |
|---|---|---|---|
| 0 | no problems | nothing to do, previewed or written | ok |
| 1 | problems found (listed on stderr) or bad usage | `--check` found drift | validation error or `--check` found drift |
| 2 | — | bad usage or a `_config.yml` error | bad usage or a `_config.yml` error |
| 3 | — | a data error: front matter, an unsafe permalink, an alias conflict, a record without a key or with a duplicate key | — |

## Native build engine and CLI

Build-engine flags, the stdlib `jekyll-modootoday-native` manager, and the optional native `jekyll-modootoday` CLI (see [Print, academic, and scale](../recipes/standards/print-academic-and-scale.md#4-dual-track-build-engine-and-native-workspace)):

- `modootoday-stubs SRC --precompute [--write | --check]`: deterministically writes `_data/build_index.json` (schema v1) for O(1) Liquid lookups on both Track A and Track B.
- `modootoday-stubs SRC --ide [--write | --check | --json | --quiet]`: merges `yaml.schemas` mappings for `_config.yml` and front matter into `.vscode/settings.json` with local `./schemas/*` (or `../schemas/*`) priority and GitHub raw fallback ([Compression dictionaries and IDE schemas](../recipes/system/compression-dictionaries-and-ide.md)).
- `modootoday-stubs SRC --image-dims [--write | --check] [--json] [--quiet]`: scans local images (`.png`, `.jpg`, `.jpeg`, `.gif`, `.webp`, `.avif`, `.svg`) and writes sorted `_data/image_dims.yml` for automatic `width`/`height`/`decoding="async"` injection.
- `modootoday-stubs SRC --shortlinks [--write | --check] [--json] [--quiet]`: scans published Markdown pages, derives each ID from `short_id:` or the first 8 hex chars of `SHA256(canonical_url)`, and writes `s/<id>/index.html` redirects plus `_data/shortlinks.yml`.
  - Skips `published: false`, `sitemap: false`, `redirect`/`error`/`twin` layouts, and `.well-known`/`_site`/`vendor`/`node_modules`/`.git`; fails on collisions (exit `2`) or symlinks (exit `3`). See [Maintenance workflow](../recipes/system/maintenance-workflow.md).
- `modootoday-stubs SRC --openapi=SPEC` OpenAPI 3.2 (**2.14**): supports `QUERY`, streaming `itemSchema` blocks (`text/event-stream`, `application/x-ndjson`, `application/jsonl`, `application/json-seq`), and cycle-safe `tags` breadcrumbs plus `## Tags` tables.
- `modootoday-stubs SRC --search-vectors [--write | --check]`: deterministically generates an Int8-quantized `search-vec.json` (`{dim, vocab, docs}`) matching `chrome/search/hybrid.js`.
- `modootoday-stubs SRC --agent-skill [--write | --check]`: publishes the official `jekyll-theme-modootoday` classic-Pages-safe `SKILL.md.txt` stub (`layout: null`, verbatim raw Markdown at `/.well-known/agent-skills/jekyll-theme-modootoday/SKILL.md`) and `.well-known/agent-skills/index.json` with a matching `sha256:` digest.
- `modootoday-stubs SRC --eject=<ns>/<id>|list [--force] [--write | --check] [--json]`: copies projected `_includes/`, `_sass/`, and `assets/` files for a single component into `SRC` (never overwrites without `--force`, rejects traversal and symlinks).
- `modootoday-check SRC SITE --jobs=N`: runs checks in parallel using stdlib `Process.fork` + `IO.pipe` with HTML-file-chunk sharding (default `1`, automatic sequential fallback, deterministic output identical to `--jobs=1`).
- `modootoday-check SRC SITE --freshness[=DAYS]`: deterministic drift audit (default `180` days, zero network/LLM) flagging stale `last_modified_at` pages and broken backticked repo paths (`lib/`, `script/`, `_includes/`, `assets/`, `crates/`); warnings (errors under `--strict`), included in `--report=json|md`.
- `modootoday-check SRC SITE --llms-budget[=TOKENS]`: deterministic UTF-8 token estimator (`ceil(ascii/4.0 + non_ascii/1.5)`, default `100000`) over built `llms*.txt`; warns on overrun and adds `llms_budget` metrics to `--report=json|md`.
- `modootoday-check SRC SITE --code-lint`: validates fenced `json`, `yaml`, and `yml` code blocks in site Markdown via stdlib `JSON.parse`/`YAML.safe_load` (pruning `_site`, `vendor`, `node_modules`, `_includes`, `_layouts`, `_data`, and `.git`; skipping `invalid`/`example-error`, ellipsis/placeholders, and Liquid tags) and reports `file:line` warnings.
- `modootoday-check SRC SITE --doc-drift[=MANIFEST]`: compares documented `--flags` and backticked repo paths against an optional JSON/YAML manifest (`paths:`/`flags:`/`symbols:`, defaulting to `_data/doc_drift.{yml,yaml,json}` when present) with symlink-safe containment; adds a `doc_drift` block to `--report=json|md`.
- `modootoday-check SRC [SITE] --report=json|md|sarif [--output=PATH]`: emits deterministic JSON, Markdown, or SARIF 2.1.0 audit reports (source-only checks `--code-lint`, `--doc-drift`, and `--freshness` run without `SITE`).
- `modootoday-check SRC SITE --aaa [--report=json|md|sarif] [--output=PATH]`: scores the 6-pillar, 100-point AAA starter scorecard (`0..100`, `PASS`/`FAIL`).
  - Hard Gates check `csp: strict`, `schema.strict`, `/.well-known/security.txt`, `include: [.well-known]`, `robots.txt` + `Content-Signal`, `sitemap.xml`, `og_image` 1200x630, `404.html`, `llms*.txt`, non-zero images, and zero placeholder prose.
  - Built-site `agent-skills` verifies each `skill-md` entry in `.well-known/agent-skills/index.json` resolves to a non-HTML file matching its `sha256:` digest.
- `jekyll-modootoday-native` (stdlib CLI shipped in the gem for installing and inspecting native bundles):

| Command | Does |
| --- | --- |
| `jekyll-modootoday-native install [--version=X.Y.Z] [--target=T] [--dest=DIR] [--no-attest]` | download, fail-closed `SHA256SUMS` + Sigstore verify, and safely extract into `.jekyll-cache/jekyll-theme-modootoday/native/vX.Y.Z/<target>/` |
| `jekyll-modootoday-native doctor [--src=DIR]` | print Ruby, YJIT, target, resolved lib/bin, FFI `ABI_VERSION`, and `modootoday.build` status |
| `jekyll-modootoday-native path [--version=X.Y.Z] [--dest=DIR]` | print resolved native library/binary paths |

- `modootoday-check` also runs an HTML5 duplicate-attribute guard on rendered pages and tracks `code_annotations`, `code_line_numbers`, and `doc_feedback` in the AAA UX scorecard.
- **Contributor gates (2.18)**:
  - `bundle exec rake fix` runs all deterministic generators once (`components-build`, `schema`, `css-manifest`, `esm-manifest`, `i18n-build`, `readme-commands`, `docs-index`, `--last-modified`, `--source-revs`, `changelog`).
  - `sh script/ci/fast-gate` runs all build-free checks without a full Jekyll site build (mirrored in `script/hooks/pre-push`).

- `jekyll-modootoday` (optional native binary from the 4-target `jekyll-theme-modootoday-native` release archive):

| Command | Does |
| --- | --- |
| `jekyll-modootoday build` | full streaming site build reading `_config.yml` defaults (`title`, `lang`, `baseurl`, `preset`, `code_annotations`, `code_line_numbers`, `subscribe`, `tabs_sync`, `webmcp`, `doc_feedback`, `open_in`) |
| `build` assets & cache | `--css-dir=DIR` precompiled CSS copy, `--minify-html` verbatim-safe HTML compaction, incremental `theme_root/assets/` then `src_root/assets/` copy (site wins), parallel chunks, diff cache with `global_digest` skip, `--no-diff-cache` |
| `build` search & output | `--flat-urls`, `--shard-depth=0\|1\|2`, `--no-search`, `--no-twins`, `--emit-vectors`, `--site-url=URL`, `--baseurl=PREFIX`, `--emit-feeds\|--no-feeds` (`feed.xml`, `feed.json`, `robots.txt`), sharded `sitemapindex` |
| `build --theme-shell` | opt-in strict-CSP shell (`--theme-root=DIR`, `--title=T`, `--lang=L`, `--preset=P`) with sidebar, TOC, breadcrumb, prev/next, footer, dark toggle, interactive scripts, `webmcp`, `doc_feedback`, and `open_in` parity |
| `jekyll-modootoday serve` | loopback-only (`127.0.0.1`) HTTP preview (`--source=DIR`, `--dest=DIR`, `--port=4000`, `--interval-ms=500`, build flags, `--once`) with strict CSP, `.br`/`.gz` negotiation (`Vary: Accept-Encoding`), traversal/symlink guards, and `/__mt_reload` SSE live reload |
| `jekyll-modootoday watch` | zero-dependency polling watch loop (`--source=DIR`, `--dest=DIR`, `--interval-ms=500`, build flags, `--once`) running incremental builds on change |
| `jekyll-modootoday batch` | convert a batch of Markdown files via `pulldown-cmark` + 25-language Rouge highlighter + Kramdown compatibility layer |
| `jekyll-modootoday precompute` | build `_data/build_index.json` schema v1 using a `u32`-interned graph and parallel `scan.rs` |
| `jekyll-modootoday transform` | transform rendered HTML alerts, badges, kbd, and figures via `jekyll-modootoday-transform` (matching `jekyll_modootoday_transform_html`) |
| `jekyll-modootoday audit [--baseurl=PREFIX] [--llms-budget[=TOKENS]] [--freshness[=DAYS]] [--report=json\|md\|sarif]` | streaming bounded-RSS parallel structural, link (optional `baseurl` prefix strip), JSON-LD, twin, `llms*.txt` budget, and freshness audit with optional SARIF 2.1.0 output |
| `jekyll-modootoday --version` | print the native CLI version |
| `jekyll-modootoday --abi-version` | print the C-ABI version (`1`) |
