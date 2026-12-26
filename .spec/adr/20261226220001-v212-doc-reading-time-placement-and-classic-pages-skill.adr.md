---
id: adr:modootoday/20261226220001
title: v2.12.0 fixes for doc_reading_time placement, classic-Pages-safe SKILL.md, and Track A PDF permissions
status: active
created: 2026-12-26T22:00:00Z
updated: 2026-12-26T22:00:00Z
rel:
  governs: [_layouts/doc.html, lib/modootoday/stubs/skills/theme_skill.rb, lib/modootoday/check, script/release-prep, script/starters/templates/pages-pdf.yml.erb, docs/.well-known/agent-skills]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261217053059, adr:modootoday/20261223000001, adr:modootoday/20261226080002]
---

# v2.12.0 fixes for doc_reading_time placement, classic-Pages-safe SKILL.md, and Track A PDF permissions

## Context

Three concrete defects remained tracked at the close of `v2.11.2` (`8cdbced9`):

1. `_layouts/doc.html:21-25` inserts `<p class="mt-doc-reading-time">` immediately after `</h1>` and **before** `_includes/modootoday/markdown/sections.html` runs. That steals the first `<p>` slot after `</h1>` (blocking `.mt-hero-lead` detection), turns plain titled heroes away from `.mt-hero-plain`, and pushes `.mt-summary` below reading time when `modootoday.doc_reading_time: true` is active.
2. `docs/.well-known/agent-skills/jekyll-theme-modootoday/SKILL.md` starts with YAML front matter (`---`). Classic GitHub Pages (`main /docs`) processes it as a Jekyll page with `layout: doc` and `permalink: pretty`, publishing HTML at `.../SKILL/` and returning HTTP `404` at `.../SKILL.md`, breaking the `index.json` SHA-256 contract. In addition, `SKILL.md` still carries `Version: 2.10.0` because `script/release-prep` does not refresh `--agent-skill`.
3. `script/starters/templates/pages-pdf.yml.erb` lacked an ownership guard for root-owned `_site/` produced by `actions/jekyll-build-pages@v1`. The fix landed on `main` after `v2.11.2` (PR #156), so `print-starter` cannot activate `print.pdf: true` until a new tag ships it.

## Decision

### 1. `_layouts/doc.html` reading-time sequencing

- Run `_includes/modootoday/markdown/sections.html` **before** inserting `<p class="mt-doc-reading-time" data-part="reading-time">...</p>`. That guarantees `sections.html` evaluates the real body for `.mt-hero-lead` and `.mt-hero-plain`.
- When `mt_mark_summary` (from `adr:modootoday/20261217053059`) is present in the rendered HTML, insert the reading-time paragraph immediately after that summary paragraph's closing `</p>` so Answer-First summary stays directly below `<h1>`.
- When `mt_mark_summary` is absent, insert the reading-time paragraph immediately after `</h1>` (inside `.mt-hero` or `.mt-prose`).
- Add `test/layouts/features/doc_reading_time_test.rb` covering all four page shapes (`plain`, `summary`, `hero+lead`, `hero+plain`) and assert `doc_reading_time: true` preserves `.mt-hero-lead`, `.mt-hero-plain`, and `<h1>` -> `.mt-summary` adjacency.

### 2. Classic-Pages-safe `SKILL.md` stub & `release-prep` sync

- Update `Modootoday::Stubs::Skills::ThemeSkill` (`lib/modootoday/stubs/skills/theme_skill.rb`) to emit a zero-plugin `.txt` Jekyll stub at `.well-known/agent-skills/jekyll-theme-modootoday/SKILL.md.txt` carrying:
  - `layout: null`
  - `permalink: /.well-known/agent-skills/jekyll-theme-modootoday/SKILL.md`
  - `sitemap: false`, `twin: false`, `search: false`
  - Body emitting exact raw Markdown bytes (including YAML front matter delimiters emitted via Liquid `{{ "---" }}`) so neither Jekyll nor Kramdown strips or rewrites the skill's front matter.
- Compute `index.json`'s `digest: "sha256:..."` over the exact rendered raw output bytes of `SKILL.md` (with trailing newline normalized identically across stub output and digest calculation).
- Extend `modootoday-check` to verify that when `.well-known/agent-skills/index.json` exists in `SITE`, each `skill-md` entry resolves to a real file (not `404` or HTML) whose SHA-256 matches `digest` byte-for-byte.
- Wire `script/release-prep` to run `modootoday-stubs docs --agent-skill --write` whenever `docs/.well-known/agent-skills/index.json` exists, eliminating version lag across releases.
- Remove the legacy Jekyll-processed `docs/.well-known/agent-skills/jekyll-theme-modootoday/SKILL.md` source file when regenerating `docs/` with the `.txt` stub.

### 3. Codify Track A PDF `_site` ownership guard

- Retain the `if [ ! -w _site ]; then sudo chown -R "$(id -u):$(id -g)" _site; fi` step inside `script/starters/templates/pages-pdf.yml.erb` for `remote?` builds and ship it in `v2.12.0` so `print-starter` can enable `print: {size: A4, pdf: true}` cleanly in Wave B2.

## Consequences

- Sites enabling `doc_reading_time: true` (including `docs-starter` and `blog-starter`) get accurate hero sizing, lead styling, and Answer-First summary ordering.
- `/.well-known/agent-skills/jekyll-theme-modootoday/SKILL.md` returns HTTP `200` raw Markdown with a matching SHA-256 on both classic GitHub Pages and Actions builds, staying version-locked on every release.
- `print-starter` unblocks Track A two-pass PDF publishing upon `v2.12.0` release.
