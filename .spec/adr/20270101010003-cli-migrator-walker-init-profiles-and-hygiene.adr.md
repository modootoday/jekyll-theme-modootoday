---
id: adr:modootoday/20270101010003
title: Shared Migrate::Walker (--check, --copy-assets), Modootoday::Check-clean init profiles, CodeQL #50 fix, and starter version pin
status: active
created: 2027-01-01T01:00:03Z
updated: 2027-01-01T01:00:03Z
rel:
  governs: [lib/modootoday/stubs/migrate, lib/modootoday/stubs/cli.rb, lib/modootoday/stubs/cli/args.rb, lib/modootoday/init, lib/modootoday/figures.rb, script/starters/templates/doc-drift.yml.erb]
  depends_on: [adr:modootoday/20261231050004, adr:modootoday/20261231050006]
---

# Shared `Migrate::Walker`, `init` profiles, CodeQL `#50`, and workflow version pin

## Context

Verified baseline (`main` `44ccea14`, `v2.21.0`):
- `lib/modootoday/stubs/migrate/` (`6/12` direct files) duplicates `Dir.glob` traversal and symlink containment checks across all four platform adapters (`mkdocs.rb`, `jtd.rb`, `chirpy.rb`, `docusaurus.rb`). `lib/modootoday/stubs/` is already at **12/12** direct files and cannot grow.
- `modootoday-stubs --import` currently supports preview (exit `0`) and `--write`, but lacks a CI drift-check mode (`--check`, exit `1` on pending create/update) and safe opt-in static asset copying (`--copy-assets`).
- `lib/modootoday/init/templates.rb` (`126L`, `4/12` in `init/`) emits a minimal `_config.yml` + `index.md` skeleton rather than starter-family profiles verified clean by `Modootoday::Check`.
- `lib/modootoday/figures.rb:12` uses `.sub(/\n+\z/, '')`, triggering **CodeQL `#50`** (`rb/polynomial-redos`).
- `script/starters/templates/doc-drift.yml.erb:13` references `doc-drift-reusable.yml@main` instead of pinning to the release tag `@v<%= theme.version %>`.

## Decision

1. **Single shared `Migrate::Walker` (`lib/modootoday/stubs/migrate/walker.rb`, `<= 150L`, `7/12` in `migrate/`):**
   - Owns recursive Markdown walking, symlink rejection (`File.symlink?` + `File.realpath` root containment), adapter Markdown conversion callback, and opt-in binary asset copying.
   - Static asset policy (`--copy-assets`): allowlisted extensions only (`.png`, `.jpg`, `.jpeg`, `.webp`, `.avif`, `.svg`, `.gif`, `.pdf`), max file size `<= 10 MiB` (`10 * 1024 * 1024` bytes), symlink/`realpath` guard, and binary equality skip when destination matches source.
   - Refactor `mkdocs.rb`, `jtd.rb`, `chirpy.rb`, and `docusaurus.rb` (each `<= 150L`) to delegate directory traversal and symlink validation solely to `Walker` — removing all duplicated `Dir.glob` loops.
   - Keep `lib/modootoday/stubs/` strictly at **12/12** direct files.
2. **CLI flags `--check` and `--copy-assets`:**
   - Wire into `lib/modootoday/stubs/migrate/runner.rb`, `lib/modootoday/stubs/cli.rb`, and `lib/modootoday/stubs/cli/args.rb` (each `<= 150L`).
   - `--check`: writes zero files and exits `1` when any planned create/update drift exists (matching the `modootoday-stubs --check` contract), or `0` when clean.
   - `--write`: applies planned writes; default mode previews without writing (exit `0`).
   - Update `USAGE`/`OPTIONS` in `cli.rb`.
3. **Rich starter-family profiles (`lib/modootoday/init/profiles.rb`, `<= 150L`, `5/12` in `init/`):**
   - Emit starter-family `_data/nav/main.yml`, sample content page(s), `search.md`, and `404.md` using strict `md-components v1`, valid front matter, zero raw HTML, and zero broken internal links.
   - Wire into `lib/modootoday/init/templates.rb` (`<= 150L`).
   - Integration tests verify scaffolded `docs` and `blog` sites pass `Modootoday::Check` source checks cleanly.
4. **CodeQL `#50` fix (`lib/modootoday/figures.rb:12`, `<= 150L`):**
   - Replace `.sub(/\n+\z/, '')` with a linear trailing-newline strip (`s = body.gsub(/\r\n?/, "\n"); s.chop! while s.end_with?("\n"); s`).
   - Add regression test covering `Modootoday::Figures.digest` with long trailing newline runs and CRLF normalization.
5. **Starter workflow pin (`script/starters/templates/doc-drift.yml.erb:13`):**
   - Change `doc-drift-reusable.yml@main` to `doc-drift-reusable.yml@v<%= theme.version %>`.

## Security & Governance Constraints

- Ruby stdlib only in `lib/modootoday/` (verified by `stdlib_requires_test.rb`); `YAML.safe_load(..., aliases: false)` for YAML parsing.
- Zero destructive deletes in migrator; strict symlink and `File.realpath` root-containment checks on both source walk and asset copy.
- All code files `<= 150L`, tests `<= 300L`, zero host home paths in committed files.

## Verification Plan

- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/stubs/migrate/mkdocs_test.rb`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/stubs/migrate/platforms_test.rb`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/init/init_cli_test.rb`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/starters/workflow_test.rb`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/checker/stdlib_requires_test.rb`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/project/layout_test.rb`

## Status

Draft. Pending implementation on `v222/ruby` and independent verification.
