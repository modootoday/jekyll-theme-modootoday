---
id: plan:modootoday/20261226080000
title: v2.11.0 full gap remediation — native standalone CSS parity, 2026 standards, frontend/TT security, i18n, and CI/docs hardening
status: archived
created: 2026-12-26T08:00:00Z
updated: 2026-12-26T08:35:00Z
rel:
  governs: [crates, lib/jekyll_theme_modootoday, lib/modootoday, _layouts, _includes, _sass, assets, src/components, i18n, script, schemas, docs, .github/workflows]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/technical-standards, sot:modootoday/governance-and-conventions, sot:modootoday/md-components, adr:modootoday/20261226032501, adr:modootoday/20261226032502, adr:modootoday/20261226032503]
---

# v2.11.0 Full Gap Remediation Plan

Exhaustive non-breaking `2.x` minor milestone extending `v2.10.0` (`159390d1`). Derived from a 4-domain read-only audit totaling **182 findings** (Domain 1: 47, Domain 2: 72, Domain 3: 38, Domain 4: 25; ~168 unique items after cross-domain deduplication).

## Canonical ADRs

- `adr:modootoday/20261226080001` — Native standalone precompiled CSS bundle, render/audit/serve/watch parity, `ABI_VERSION = 1`, and Ruby build-cache hardening.
- `adr:modootoday/20261226080002` — Cloudflare `Content-Signal`, W3C TDMRep, SARIF 2.1.0, `search-vec.json` generator, official theme `SKILL.md`, SAM `0.2.0-draft` alignment, gemspec packaging, and CLI/script fixes.
- `adr:modootoday/20261226080003` — Frontend strict CSP/Trusted Types (`QA_TT=1`), `code-run`/`code-preview`/`hybrid` fixes, 9 missing feature CSS sheets, 30-locale i18n expansion, UX/a11y/RTL fixes, and Playwright feature audits.
- `adr:modootoday/20261226080004` — Docs translation parity (6 placeholders, 36 KO/JA pages, 20 home locales), `--doc-drift` fixes, published `docs/.well-known/agent-skills/`, CI hardening, spec sync, and post-release starter dogfooding wave.

## Hard Invariants

- Non-breaking `2.x` changes only; keep classic GitHub Pages (Track A) and Actions (Track B) compatibility intact.
- Keep `ABI_VERSION = 1` (all new Rust serde fields carry `#[serde(default)]`), `#![forbid(unsafe_code)]` outside `crates/jekyll-modootoday-ffi/src/abi.rs`, and zero new Cargo dependencies.
- Respect caps: code `<= 150L`, tests `<= 300L`, directories `<= 12` files (place new files in subdirectories for the 30 dirs already at `12/12`, including `crates/jekyll-modootoday-render/src/`), `README*.md <= 150L`, `AGENTS.md <= 4096 B`.
- Never alter `sot:modootoday/md-components` body syntax; never touch external Guides repositories.
- Zero internal paths, emails, tokens, emojis, or `accel` in public files, commits, PRs, or release notes.

## Work Packages & Domain Mapping

### WP0 — Spec-First Baseline
- Record this master plan and draft ADRs `20261226080001..20261226080004`.
- Synchronize `lib/modootoday/schema/standards.yml` (`+content-signal`, `+tdmrep`, `+sarif`), `.spec/sot/technical-standards.sot.md`, and `.spec/sot/docs-demo-to-starter-map.sot.md`.
- Verify `specfold check`, `specfold guard public-surface`, `test/project/spec_ids_test.rb`, and `rake starters:check`.

### Batch A — PR (`feat/v2-11-native-and-standards`)

#### Stream A1 (`@rust-io`, `adr:modootoday/20261226080001`) — Domain 1 #1–#23, #32–#47
- **Standalone CSS & HTML parity (D1 #1–#11, #13–#15, #23)**:
  - Create `crates/jekyll-modootoday-render/src/standalone/` (keeping `render/src/` at `12/12`).
  - `assets.rs`: skip `.scss` theme sources; add `css_dir` copying precompiled `.css` into `dest/assets/css/` with symlink/escape guards and stale cleanup note.
  - `theme_shell.rs` + `theme_chrome.rs`: emit `<script type="module">` for `theme-toggle.js`, `search-keys.js`, `code-copy.js`; emit `<search class="mt-search" data-index=... data-lang=...><form class="mt-search-form" action=...></form><ul id="mt-search-results" hidden></ul></search>`; add `.mt-main` on `<main>`; link `doc.css`/`search.css`/`doc-nav.css`/`inline.css`/`footer.css`/`table.css`; add `canonical`/`description`/`dir="rtl"`; drop hardcoded `data-theme="light"`; add `aria-pressed="false"`.
  - Emit standalone `search.html` & `404.html`; write `llms-full.txt` when `included_full == true`; emit `/<lang>/search.json` (root `/search.json` without duplicating default lang); fix `liquid_detect.rs` (front-matter component keys, `{% raw %}`, multi-backtick spans), `scan.rs` (`_drafts`, `vendor`, `.github`, `.bundle`), `frontmatter.rs` (`draft`, `published`, `noindex`, escapes, inline `#`), `worker.rs`/`cache.rs`/`digest.rs` (nav-digest invalidation, `cfg_ok` fields, error propagation, strip FM from `.md` twins, fix root `section=""`), `footnotes.rs` (drop `role="doc-endnote"`, `role="doc-noteref"` on `<a>`, backlink `aria-label`), `transform/src/` (`\r\n` alerts, badge tag validation, empty `kbd` segments).
- **Vector emission, CLI, `serve`, `watch` (D1 #12, #32–#38)**:
  - Add `crates/jekyll-modootoday-index/src/vectors.rs` (`emit_search_vectors`: deterministic Int8 quantized TF-IDF/hash-projection `{dim, vocab, docs}`) wired to `--emit-vectors`.
  - Add `--css-dir`, `--site-url`, `--no-twins`, `--no-diff-cache`; fix `args.rs` trailing value-less option (exit 2); atomic `cmd_precompute`; expand `http_util.rs` MIME types + SSE heartbeat/disconnect probe + built `404.html`; fix `watch.rs` (`--dest` inside `--source` skip + `theme_root/assets/` watch).
- **Ruby build engine, native manager, release bundling (D1 #40–#47)**:
  - `native_loader.rb`: Windows `jekyll_modootoday.dll` / `jekyll-modootoday.exe`, default `.jekyll-cache/jekyll-theme-modootoday/native/v<ver>/<target>/` lookup, reject embedded NUL in `ffi_call`, ancestor symlink check on external lib/bin, fallback reason telemetry.
  - `diff_cache.rb`, `markdown_bridge.rb`, `output_cache.rb`, `output_cache_key.rb`: isolate cache keys by `lang`, `print`, `zoom`, `layout`, `i18n` digest, and gem `VERSION`; stat-before-hash fast path; `JSON::ParserError` -> `nil`; exclude cross-page listing layouts; skip `<pre>` in alert fallback; clear `Thread.current[:mt_build_state]` in `ensure`.
  - `lib/modootoday/native/{manager,archive}.rb`: `--require-attest`, post-extract `manifest.json` verification, `doctor` ABI/exec/version checks, `JEKYLL_MODOOTODAY_CSS_DIR` in `cmd_path`.
  - `script/assets/css-bundle.rb` + `script/release/pack-native.rb --css-dir=` + `.github/workflows/release.yml` (compile default CSS bundle in `push` job -> artifact -> 4-target `native` job + `cargo test --workspace --offline` on all 4 targets, closing D4 #18).

#### Stream A2 (`@rust-audit`, `adr:modootoday/20261226080001`) — Domain 1 #24–#31
- `crates/jekyll-modootoday-audit/src/` (keep files `<= 150L`, add `src/extra.rs` and `src/sarif.rs`):
  - Remove blind `/assets/` whitelist in `links.rs:138`; support `#top` exemption, UTF-8 percent decoding, cross-page `/other/#id`, `<img src>`/`<script src>`, skip `<script>`/`<style>`/`<!-- -->` in `extract_ids`.
  - Upgrade `jsonld.rs` (case/quote-tolerant script match, `@context` schema.org check, `@graph` `@id` uniqueness, absolute URL check).
  - Add built-CSS checks (`var(--mt-*)`, `@use`/`@forward`, `@supports selector()`), basic a11y checks (`img[alt]`, duplicate `id`, double `<h1>`, deprecated `role="doc-endnote"`), `--llms-budget[=TOKENS]`, `--freshness[=DAYS]`, and `--report=sarif` (SARIF 2.1.0).

#### Stream A3 (`@platform-author`, `adr:modootoday/20261226080002`) — Domain 2 #1–#72
- **Standards & well-known layouts (D2 #1–#21, #54–#66)**:
  - `robots.html` + `robots/{policies,robots_meta}.rb`: Cloudflare `content_signal` (`ai_train`, `search`, `ai_input`), CRLF strip & control-char rejection on `disallow:`, `http://` alignment, expanded AI crawler list.
  - W3C TDMRep: `_layouts/tdmrep.html`, `lib/modootoday/check/layouts/well_known/tdmrep.rb`, `ALLOWED_WK` (`tdmrep.json`, `rsl.xml`), `WK_LAYOUTS`.
  - Fixes: `rsl.html` string `payment:` + `rsl.rb` `//` URL bypass & `.well-known` glob; SAM `0.2.0-draft` emitter/CLI alignment (`spec_version`, `aipref`, `c2pa`, `"skill-md"`, `V02::Discovery.build_skills_index`, skill SHA-256 verify); `json-feed.html` `noindex`/`mt_ver_older` filter + `application/feed+json` discovery + `json_feed.rb` required fields; `indieweb.html` `@` fix + `h_card`/`rel="me"` wiring; `api-catalog.html` `service-meta` + `.linkset`; `agent-card.html`/`mcp-card.html` validation polish; `security_txt.rb` `permalink` check + `<30d` warning; `schema_feeds.rb` `safe_site_file`; exclude machine layouts in `sitemap.html`/`schema-feed.html`.
- **`modootoday-check` & schemas (D2 #22–#32, #67–#68)**:
  - Add `--report=sarif` (`lib/modootoday/check/report/sarif.rb`, SARIF 2.1.0) + `--output=PATH`; sync `Check::CLI::OPTIONS` (`--llms-budget`, `--code-lint`, `--doc-drift`, `--report=sarif`); reject unknown `--flags` (exit 2); allow source-only flags without `SITE`; fix `summary.rb` (`schema.faq: true`, custom `marketplace.base`, `code_lint`/`freshness` metrics).
  - Fix `code_lint.rb` (Jekyll `--- ... ---` front matter + `YAML.safe_load_stream`, `jsonl`/`ndjson`, `xml`/`svg`, `ruby`/`rb`, EOF unclosed fence warning, `nolint`/`no-lint`/`skip`, skip `generated/`, store `checked` count).
  - Fix `doc_drift.rb` (`~~~` fences, `schemas`/`exe`/`i18n`/`_sass` prefixes, auto-load CLI `OPTIONS` when no manifest exists, `#L12` suffixes; split helper if >150L) and `freshness.rb` (`_layouts` + `safe_repo_path`).
  - Upgrade `script/schema/generate.rb` + regenerate `schemas/{config,frontmatter}.schema.json` (recursive `_layouts/**/*.html` incl. `pages/offline`, expanded front-matter keys, typed config schemas replacing empty `{}`).
- **`modootoday-stubs`, gemspec & scripts (D2 #33–#53, #69–#72)**:
  - Add `--search-vectors` (`lib/modootoday/stubs/search/vectors.rb`, deterministic Int8 TF-IDF/hash-projection matching `hybrid.js`) and `--agent-skill` (`lib/modootoday/stubs/skills/theme_skill.rb`, official `jekyll-theme-modootoday` `SKILL.md` + `index.json`).
  - Update `jekyll-theme-modootoday.gemspec` runtime regex to bundle `src/components/` & `schemas/` so `--eject` works from installed gem.
  - Fix `versions/snapshot.rb:64` UTF-8 char-slice bug (`text[m.end(0)..]`), custom version dir recursion; `i18n/lag.rb` `--check` exit non-zero; `federation/runner.rb` fence-aware link rewriter; `cms/sveltia.rb` symlink check + SRI + fields; `openapi/parser.rb` & `specs/{graphql,asyncapi}.rb` symlink/collision guards; `academic/bibtex.rb` extra entry types + `src` containment.
  - Fix `script/mcp/lib/{skills,tools,http}.mjs` (`https://` skill URLs, `.zip` handling, `/<lang>/search.json` + `/search-<lang>.json` fallback, `prefersMarkdown`, `Vary: Accept`, `Content-Signal`).
  - Fix `script/edge/{markdown-negotiate,worker-markdown,deno-markdown,vercel-markdown}.mjs` (merge `Vary: Accept` on HTML fallback, `Content-Signal`, `x-markdown-tokens` on `HEAD`, `Link` sanitize, `md.q > html.q`, reject HTML 404 fallback).
  - Decouple `script/pdf/{build-pdf,outline}.mjs` from `test/system/*` into `script/pdf/lib/` + pass-3 convergence retry.
  - Fix `script/media/{images,og-cards}.mjs` (symlink containment, CJK wrap, subtitle wrap, optional PNG rasterize).

### Batch B — PR (`feat/v2-11-frontend-qa-docs-ci`)

#### Stream B1 (`@core-author`, `adr:modootoday/20261226080003`) — Domain 3 #1–#38
- P1 fixes: `_layouts/doc.html:39` (`mt_search_index`), `trusted-types.mjs:6` (`modootoday-mermaid modootoday-code-run modootoday-preview`), `code-preview.js` inner CSP `<meta>` + error surfacing, `code-run.js` 2-`<script>` syntax-error & async/console/timeout/truncation/RTL fixes (`components-build`), `hybrid.js` + `loader.js` + `search.js` + `search/record.html` (Int8/TypedArray/`{scale,data}`, `?v=` query stripping, `/<lang>/search.json` -> `/<lang>/search-vec.json`, BM25F cache, `useFuzzy`, opt-in vec fetch, CJK bigrams, opt-in rich index fields, same-origin check).
- 9 missing feature CSS sheets (minimal, strict-CSP, light/dark/RTL, registered in `registry.html` & gated in `sheets.html`) + JS cap headroom bumps (`>= 90%` rows) + regenerate ESM/CSS manifests.
- P2 UX/a11y/RTL/Liquid fixes: `palette.js`, `link-preview.js`, `backlinks-graph.js`, `chart-interactive.js`, `slides.js` + `slides.html`, `feedback.js` + `feedback.html`, `session-auth.js` + `playground.js` + `graphql-try.js` + `openapi-try.js` + `json-tree.js`, `ask.js` + `search-chunks.html`, `default.html:61`, `graphql-try.html`, `backlinks.html`, `sheets.html`, `offline.js`, `modootoday-mermaid.js`.
- 30-locale `i18n/*.yml` expansion (`code_run`, `code_preview`, `backlinks`, `slides`, `ask`, `api`, `chart_interactive`, `palette`, `json_tree`) + `ruby script/i18n-build`.
- JS unit tests (incl. `math`/`mermaid`) and Playwright feature audits (`test/system/audit/features/`) under `QA_TT=1`.

#### Stream B2 (`@docs-author-2`, `adr:modootoday/20261226080004`) — Domain 4 #1–#25
- Fix 6 placeholder `source_rev: sha256:000000000000`, refresh 36 KO/JA pages and 20 stale `docs/home/index.*.md` pages, fix 4 `--doc-drift` broken paths across EN/KO/JA, add `docs/_data/doc_drift.yml`, remove stale `docs/_config.yml:7-8` comment, add `guides/tools/` to `CSP_PAGES` in `test/system/audit/config.mjs`.
- Publish official `docs/.well-known/agent-skills/index.json` + `docs/.well-known/agent-skills/jekyll-theme-modootoday/SKILL.md` (`include: [.well-known]` in `docs/_config.yml`).
- Update EN/KO/JA `configuration`, `upgrade` (`2.10 -> 2.11`), `agents`, `api`, `cli`, `recipes/search`, `recipes/standards/{print-academic-and-scale,edge-headers}`, and `roadmap.md`.
- CI hardening: enable `QA_TT: "1"` in `docs-audit`, add `--code-lint --doc-drift --llms-budget --freshness` in `docs-build`, add `LH_BIN` to `lighthouse.yml` starter matrix, add `timeout-minutes` across workflows.
- Close out specs: promote ADRs `20261226080001..20261226080004` -> `active`, archive this plan.

### Phase 3 — Release `v2.11.0`, 14-Starter Sync & Dogfooding Wave
- Release PR (`chore/release-2.11.0`), 3 manual checks (`ci`, `lighthouse`, `visual` vs `v2.10.0`), tag `v2.11.0`, approve `rubygems`, verify RubyGems `2.11.0` + 11/11 GitHub Release assets (with precompiled CSS inside native bundles).
- Sync 14/14 starters to `@v2.11.0` via `theme-update.yml`.
- Open CI-verified dogfooding PRs: `docs-starter` (`search.hybrid`, `search-vec.json`, `code_run`, `doc_reading_time`, `security.txt`, `tdmrep.json`, `content_signal`), `oss-starter` (`search.hybrid`, `search-vec.json`, `security.txt`), `blog-starter` (`doc_reading_time`, `content_signal`), `print-starter` (`print.pdf: true`).
- Final `starter-gitlinks.yml`, `rake starters:render starters:check` (`no drift`), live HTTP `200` verification across all 15 sites + new endpoints, and `PROGRESS.md` record.
