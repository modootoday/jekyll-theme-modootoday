---
nav_order: 20
title: Command line
description: Every option of modootoday-check, modootoday-stubs and modootoday-marketplace, and what each exit code means.
last_modified_at: 2026-12-30T11:14:54+00:00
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

## Native build engine and CLI

Build-engine flags, the stdlib `jekyll-modootoday-native` manager, and the optional native `jekyll-modootoday` CLI (see [Print, academic, and scale](../recipes/standards/print-academic-and-scale.md#4-dual-track-build-engine-and-native-workspace)):

- `modootoday-stubs SRC --precompute [--write | --check]`: deterministically writes `_data/build_index.json` (schema v1) for O(1) Liquid lookups on both Track A and Track B.
- `modootoday-stubs SRC --ide [--write | --check | --json | --quiet]`: non-destructively merges `yaml.schemas` mappings for `_config.yml` and Markdown front matter into `.vscode/settings.json`, resolving relative `./schemas/*` (or `../schemas/*` inside a repo parent with `.git`) with GitHub raw URL fallback and symlink safety ([Compression dictionaries and IDE schemas](../recipes/system/compression-dictionaries-and-ide.md)).
- `modootoday-stubs SRC --image-dims [--write | --check] [--json] [--quiet]`: scans local site images (`.png`, `.jpg`, `.jpeg`, `.gif`, `.webp`, `.avif`, `.svg`) via shared `Modootoday::ImageSize` (with AVIF `ispe` box parsing) and writes deterministic sorted `_data/image_dims.yml` for automatic `width`/`height`/`decoding="async"` injection in Liquid and `jekyll-modootoday-transform`.
- `modootoday-stubs SRC --shortlinks [--write | --check] [--json] [--quiet]`: scans published Markdown pages (skipping `published: false`, `sitemap: false`, `redirect`/`error`/`twin` layouts, and `.well-known`/`_site`/`vendor`/`node_modules`/`.git`), derives each ID from front matter `short_id:` (`/^[a-z0-9][a-z0-9-]{1,31}$/`) or the first 8 hex chars of `SHA256(canonical_url)`, fails on collisions (exit `2`) or symlinks (exit `3`), and writes static `s/<id>/index.html` redirect stubs plus `_data/shortlinks.yml` ([Shortlinks and maintenance workflow](../recipes/system/maintenance-workflow.md)).
- `modootoday-stubs SRC --openapi=SPEC` OpenAPI 3.2 support (**2.14**): supports the `QUERY` HTTP method, renders `itemSchema` blocks for streaming media types (`text/event-stream`, `application/x-ndjson`, `application/jsonl`, `application/json-seq`), and emits cycle-safe hierarchical `tags` breadcrumbs (`parent`, `kind`, `summary`) and a `## Tags` table when top-level `tags` are present (3.0/3.1 output stays unchanged otherwise).
- `modootoday-stubs SRC --search-vectors [--write | --check]`: deterministically generates an Int8-quantized `search-vec.json` (`{dim, vocab, docs}`) matching `chrome/search/hybrid.js`.
- `modootoday-stubs SRC --agent-skill [--write | --check]`: publishes the official `jekyll-theme-modootoday` classic-Pages-safe `SKILL.md.txt` stub (`layout: null`, verbatim raw Markdown at `/.well-known/agent-skills/jekyll-theme-modootoday/SKILL.md`) and `.well-known/agent-skills/index.json` with a matching `sha256:` digest.
- `modootoday-stubs SRC --eject=<ns>/<id>|list [--force] [--write | --check] [--json]`: copies projected `_includes/`, `_sass/`, and `assets/` files for a single component into `SRC` (never overwrites without `--force`, rejects traversal and symlinks).
- `modootoday-check SRC SITE --jobs=N`: runs checks in parallel using stdlib `Process.fork` + `IO.pipe` with HTML-file-chunk sharding (default `1`, automatic sequential fallback, deterministic output identical to `--jobs=1`).
- `modootoday-check SRC SITE --freshness[=DAYS]`: deterministic drift audit (default `180` days, zero network/LLM) flagging stale `last_modified_at` pages and broken backticked repo paths (`lib/`, `script/`, `_includes/`, `assets/`, `crates/`); warnings (errors under `--strict`), included in `--report=json|md`.
- `modootoday-check SRC SITE --llms-budget[=TOKENS]`: deterministic UTF-8 token estimator (`ceil(ascii/4.0 + non_ascii/1.5)`, default `100000`) over built `llms*.txt`; warns on overrun and adds `llms_budget` metrics to `--report=json|md`.
- `modootoday-check SRC SITE --code-lint`: validates fenced `json`, `yaml`, and `yml` code blocks in site Markdown via stdlib `JSON.parse`/`YAML.safe_load` (pruning `_site`, `vendor`, `node_modules`, `_includes`, `_layouts`, `_data`, and `.git`; skipping `invalid`/`example-error`, ellipsis/placeholders, and Liquid tags) and reports `file:line` warnings.
- `modootoday-check SRC SITE --doc-drift[=MANIFEST]`: compares documented `--flags` and backticked repo paths against an optional JSON/YAML manifest (`paths:`/`flags:`/`symbols:`, defaulting to `_data/doc_drift.{yml,yaml,json}` when present) with symlink-safe containment; adds a `doc_drift` block to `--report=json|md`.
- `modootoday-check SRC [SITE] --report=json|md|sarif [--output=PATH]`: emits deterministic JSON, Markdown, or SARIF 2.1.0 audit reports (source-only checks `--code-lint`, `--doc-drift`, and `--freshness` run without `SITE`).
- `modootoday-check SRC SITE --aaa [--report=json|md|sarif] [--output=PATH]`: evaluates the 6-pillar, 100-point AAA starter scorecard and Hard Gates (`csp: strict`, `schema.strict`, `/.well-known/security.txt`, `include: [.well-known]`, `robots.txt` + `Content-Signal`, `sitemap.xml`, `og_image` 1200x630, `404.html`, `llms.txt`/`llms-full.txt`, non-zero images, zero placeholder prose), returning score `0..100` and `PASS`/`FAIL`. Also runs a built-site `agent-skills` byte-digest rule verifying every `skill-md` entry in `.well-known/agent-skills/index.json` resolves to a non-HTML file matching its `sha256:` byte-for-byte.
- `jekyll-modootoday-native` (stdlib CLI shipped in the gem for installing and inspecting native bundles):

| Command | Does |
| --- | --- |
| `jekyll-modootoday-native install [--version=X.Y.Z] [--target=T] [--dest=DIR] [--no-attest]` | download, fail-closed `SHA256SUMS` + Sigstore verify, and safely extract into `.jekyll-cache/jekyll-theme-modootoday/native/vX.Y.Z/<target>/` |
| `jekyll-modootoday-native doctor [--src=DIR]` | print Ruby, YJIT, target, resolved lib/bin, FFI `ABI_VERSION`, and `modootoday.build` status |
| `jekyll-modootoday-native path [--version=X.Y.Z] [--dest=DIR]` | print resolved native library/binary paths |

- `modootoday-check` also runs `lib/modootoday/check/page/a11y/dup_attrs.rb` (stdlib-only HTML5 duplicate-attribute guard wired into `a11y/content.rb`), keeps robots meta checks under `lib/modootoday/check/page/robots/meta.rb`, and tracks `code_annotations`, `code_line_numbers`, and `doc_feedback` in `PillarUx::FEATURE_KEYS`.
- **Contributor gates (2.18)**: `bundle exec rake fix` runs all deterministic generators once (`components-build --write`, `schema/generate.rb --write`, `css-manifest.mjs --write`, `esm-manifest.mjs --write`, `i18n-build`, `readme-commands`, `docs-index`, `exe/modootoday-stubs docs --last-modified --write`, `exe/modootoday-stubs docs --source-revs --write`, `changelog`). `sh script/ci/fast-gate` runs all build-free checks without a full Jekyll site build (also mirrored in `script/hooks/pre-push`).

- `jekyll-modootoday` (optional native binary from the 4-target `jekyll-theme-modootoday-native` release archive):

| Command | Does |
| --- | --- |
| `jekyll-modootoday build [--flat-urls] [--shard-depth=0\|1\|2] [--no-search] [--no-twins] [--no-diff-cache] [--emit-vectors] [--css-dir=DIR] [--site-url=URL] [--baseurl=PREFIX] [--title=T] [--lang=L] [--preset=P] [--theme-shell] [--theme-root=DIR] [--emit-feeds\|--no-feeds]` | full native streaming site pipeline reading `_config.yml` defaults (`title`, `lang`, `baseurl`, `modootoday.preset`, `modootoday.code_annotations`, `modootoday.code_line_numbers`, `modootoday.subscribe.{action,method,field}`, `modootoday.tabs_sync`, `modootoday.webmcp`, `modootoday.doc_feedback`, `modootoday.page_actions.open_in`), precompiled `--css-dir` copy (`script/assets/css-bundle.rb`), incremental `theme_root/assets/` then `src_root/assets/` copy (site wins, skips symlinks/unchanged), `SafeRoot` dir cache + direct `write_all`, `rayon::join` chunks, diff cache with `global_digest` skip, 25-language Rouge syntax highlighting, complete standalone static `c:` parity (`standalone/sections/` incl. `install`, `subscribe`, `tabs`, `accordion`, `split`), optional flat-URL hex sharding, Search v2 `search*.json` + optional `--emit-vectors` Int8 shards, standalone `feed.xml`/`feed.json`/`robots.txt` (`--site-url` + `baseurl`, max 50 entries), opt-in strict-CSP `--theme-shell` (`render/src/theme/{mod,chrome,nav,actions,feedback}.rs`; sidebar, TOC, breadcrumb, prev/next, footer, preset CSS, dark-mode toggle, interactive module scripts, `webmcp`, `doc_feedback`, `open_in` parity), `fallback_paths` escape hatch, sharded `sitemapindex` (CLI HTTP/config modules under `cli/src/http/` and `cli/src/config_read/`) |
| `jekyll-modootoday serve --source=DIR --dest=DIR [--port=4000] [--interval-ms=500] [--flat-urls] [--shard-depth=N] [--baseurl=PREFIX] [--title=T] [--lang=L] [--preset=P] [--theme-shell] [--theme-root=DIR] [--emit-feeds\|--no-feeds] [--once]` | loopback-only (`127.0.0.1`) HTTP preview server with `_config.yml` defaults, traversal/symlink guards, strict CSP headers, `/__mt_reload` SSE, and injected `/__mt_reload.js` auto-reload on loopback HTML responses |
| `jekyll-modootoday watch --source=DIR --dest=DIR [--interval-ms=500] [--flat-urls] [--shard-depth=N] [--baseurl=PREFIX] [--title=T] [--lang=L] [--preset=P] [--theme-shell] [--theme-root=DIR] [--emit-feeds\|--no-feeds] [--once]` | zero-dependency polling watch loop reading `_config.yml` defaults and running incremental `build_site` on changes |
| `jekyll-modootoday batch` | convert a batch of Markdown files via `pulldown-cmark` + 25-language Rouge highlighter + Kramdown compatibility layer |
| `jekyll-modootoday precompute` | build `_data/build_index.json` schema v1 using a `u32`-interned graph and parallel `scan.rs` |
| `jekyll-modootoday transform` | transform rendered HTML alerts, badges, kbd, and figures via `jekyll-modootoday-transform` (matching `jekyll_modootoday_transform_html`) |
| `jekyll-modootoday audit [--baseurl=PREFIX] [--llms-budget[=TOKENS]] [--freshness[=DAYS]] [--report=json\|md\|sarif]` | streaming bounded-RSS parallel structural, link (optional `baseurl` prefix strip), JSON-LD, twin, `llms*.txt` budget, and freshness audit with optional SARIF 2.1.0 output |
| `jekyll-modootoday --version` | print the native CLI version |
| `jekyll-modootoday --abi-version` | print the C-ABI version (`1`) |
