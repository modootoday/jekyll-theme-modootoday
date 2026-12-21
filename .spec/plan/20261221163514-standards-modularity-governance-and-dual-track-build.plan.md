---
id: plan:modootoday/20261221163514
title: Standards, modularity, governance, and dual-track build performance plan
status: archived
created: 2026-12-21T16:35:14Z
updated: 2026-12-21T17:27:26Z
rel:
  governs: [.spec, lib/modootoday, _layouts, _includes/modootoday, assets]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions, sot:modootoday/modularity-and-extensibility, sot:modootoday/technical-standards, research:modootoday/20261221163513]
---

# Standards, modularity, governance, and dual-track build performance plan

## Tracks

1. **Spec-First canonicalization**: publish 3 new SOTs, 1 dual-track build-perf research record, refresh `md-components` and `documentation-site-map`, promote 5 shipped Oct-2026 `draft` ADRs, fix `adr:modootoday/20261219133600` counts, and land ADRs `20261221163513`–`20261221163516`.
2. **Track 1 (`adr:modootoday/20261221163513`)**: `lib/modootoday/schema/standards.yml`, `spec_ids_test.rb` parity check, `script/schema-vocab` header, `script/release/commit_check.rb`, `Jekyll 3.9+` wording alignment, `cli.rb` typo.
3. **Track 2 (`adr:modootoday/20261221163514`)**: SRI, HTML5 custom elements, PWA route unification + `search.<lang>.json` + `mt:warm` guard + `skipWaiting()`, manifest MIME + `fullscreen`, DTCG `--format=2025.10` + typing, WCAG `0.04045`, hardened CSP audit header.
4. **Track 3 (`adr:modootoday/20261221163515`)**: Atom RFC 4287 / Podcast RSS 2.0, Schema.org v30 `Quantity` + `Date.iso8601` + `.jsonl` vocab, `robots.html` `schemamap`, WebMCP same-origin `toolautosubmit` + `WeakSet`/`AbortController`, `llms.txt` `<link>` dedupe, RFC 8615 `.well-known/` allowlist, Dart-only Sass module call guard, SC 4.1.1 comment.
5. **Track 4 (`adr:modootoday/20261221163516`)**: byte-identical pure-Liquid & Sass-Liquid optimizations, `Context` single-pass cache, `RUBY_YJIT_ENABLE=1` in CI and Track B `pages.yml.erb`.
6. **Follow-on ADRs (post-1.17)**: `adr:modootoday/20261221165343` (Phase 2 attested `modootoday-cli` release tarball + Track B `.jekyll-cache`) and `adr:modootoday/20261221165344` (next-major colocated component projection + content-hashed ESM).
7. **Closeout & verification**: Stage 3 + hardening closeout docs (`upgrade`, `roadmap`, `api`), promote `adr:modootoday/20261220181503`, archive both plans, run independent `router-verifier`, and pause for operator approval before `v1.17.0` release.

## Verification

- `specfold check` (0/0) and `specfold guard public-surface` (0/0)
- `script/hooks/pre-push` (20/20)
- `npm test`, `bundle exec rake test` across `github-pages`, `jekyll4`, and `jekyll39`
- Byte-exact HTML/CSS diff on Track 4 (`docs` build before vs after)
- `modootoday-check docs <site> --twins --rich-results --strict-schema`
