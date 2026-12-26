---
id: adr:modootoday/20261226080002
title: Content-Signal, W3C TDMRep, SARIF 2.1.0, offline search-vec generator, official SKILL.md, SAM 0.2.0 alignment, and CLI fixes
status: active
created: 2026-12-26T08:00:00Z
updated: 2026-12-26T08:35:00Z
rel:
  governs: [_layouts, _includes/modootoday/meta, _includes/modootoday/head, lib/modootoday, script/edge, script/mcp, script/pdf, script/media, script/schema, schemas, jekyll-theme-modootoday.gemspec]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/technical-standards, adr:modootoday/20261226032502]
---

# Content-Signal, W3C TDMRep, SARIF 2.1.0, offline search-vec generator, official SKILL.md, SAM 0.2.0 alignment, and CLI fixes

## Context

The Domain 2 exhaustive audit (72 items) surfaced missing 2026 web standards (`Content-Signal`, W3C TDMRep, SARIF 2.1.0), two missing generators (`search-vec.json` for `search.hybrid` and an official theme `SKILL.md` package), and high-impact bugs across `robots.html`, `rsl.html`, SAM `0.2.0-draft`, `json-feed.html`, `indieweb.html`, `gemspec` (`--eject` broken in published gem), `snapshot.rb` (UTF-8 char-slice bug), `script/mcp`, `script/edge` (missing `Vary: Accept` on HTML fallback), and `script/pdf` (imports from `test/`).

## Decision

1. **2026 standards & well-known fixes**:
   - Add Cloudflare `content_signal: {ai_train, search, ai_input}` (`yes`/`no`) and CRLF stripping/rejection to `_layouts/robots.html` and `robots/{policies,robots_meta}.rb`; expand crawler list and align `http://` handling.
   - Add opt-in `_layouts/tdmrep.html` (`/.well-known/tdmrep.json`) + validator + `ALLOWED_WK`/`WK_LAYOUTS` entries (`tdmrep.json`, `rsl.xml`).
   - Fix `rsl.html` string `payment:` handling and `rsl.rb` `//` bypass; align `modootoday-marketplace` CLI/catalog/emitter with `spec_version: 0.2.0-draft`, `aipref`, `c2pa`, and `"skill-md"` via `V02::Discovery.build_skills_index` + digest verification.
   - Fix `json-feed.html` (`noindex`/`mt_ver_older` filter) + `application/feed+json` discovery; fix `indieweb.html` `@` handling + wire `h_card`/`rel="me"`; fix `api-catalog.html` `service-meta`/`.linkset`, `agent-card`/`mcp-card` checks, `security_txt.rb` `permalink` + `<30d` warning, `schema_feeds.rb` `safe_site_file`, and machine-layout exclusions in `sitemap.html`/`schema-feed.html`.
2. **`modootoday-check` & JSON Schemas**:
   - Add stdlib `--report=sarif` (SARIF 2.1.0) + `--output=PATH` (`lib/modootoday/check/report/sarif.rb`).
   - Sync `Check::CLI::OPTIONS` (`--llms-budget`, `--code-lint`, `--doc-drift`, `--report=sarif`), reject unknown `--flags` (exit 2), and allow source-only flags without `SITE`.
   - Fix `code_lint.rb` (Jekyll front-matter delimiters, `YAML.safe_load_stream`, `jsonl`/`xml`/`svg`/`ruby`, unclosed fences, `nolint`, `generated/` prune, `checked` count) and `doc_drift.rb` (`~~~` fences, extra prefixes, auto-loaded CLI `OPTIONS`, `#L12` suffixes) plus `freshness.rb` (`_layouts`, `safe_repo_path`).
   - Upgrade `script/schema/generate.rb` (recursive `_layouts/**/*.html` incl. `pages/offline`, expanded front-matter keys, typed config schemas) and regenerate `schemas/{config,frontmatter}.schema.json`.
3. **Generators, gemspec, and companion scripts**:
   - Add `modootoday-stubs --search-vectors` (deterministic Int8 TF-IDF/hash-projection `{dim, vocab, docs}` matching `hybrid.js`) and `--agent-skill` (official `jekyll-theme-modootoday` `SKILL.md` + `.well-known/agent-skills/index.json`).
   - Include `src/components/` and `schemas/` in `jekyll-theme-modootoday.gemspec` runtime files so `--eject` works from the installed gem.
   - Fix `snapshot.rb` UTF-8 char-slice (`text[m.end(0)..]`), `lag.rb --check` exit code, `federation/runner.rb` fence-aware links, `cms/sveltia.rb` symlink/SRI/fields, `openapi`/`specs` symlink/collision guards, `academic/bibtex.rb` types/containment.
   - Fix `script/mcp` (`https://` skill URLs, `.zip` handling, `/<lang>/search.json` + `/search-<lang>.json`, `prefersMarkdown`, `Vary: Accept`, `Content-Signal`), `script/edge` (`Vary: Accept` on HTML fallback, `Content-Signal`, `x-markdown-tokens` on `HEAD`, `md.q > html.q`, reject HTML 404), `script/pdf` (move shared helpers under `script/pdf/lib/` to decouple from `test/`, pass-3 retry), and `script/media` (symlink checks, CJK wrap, subtitle wrap, optional PNG rasterize).

## Consequences

Closes the gap between documented 2026 standards and actual checker/emitter/runtime behavior while making `search.hybrid`, `--eject`, `--report=sarif`, and official agent onboarding work cleanly out of the box.
