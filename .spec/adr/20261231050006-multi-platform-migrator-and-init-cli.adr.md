---
id: adr:modootoday/20261231050006
title: Multi-platform docs migrator (MkDocs Material, Just the Docs, Chirpy, Docusaurus) and init CLI
status: active
created: 2026-12-31T05:00:06Z
updated: 2026-12-31T13:15:00Z
rel:
  governs: [exe, lib/modootoday/stubs, jekyll-theme-modootoday.gemspec, script/readme-commands]
  depends_on: [adr:modootoday/20261219133600]
---

# Multi-platform docs migrator and interactive `init` CLI

## Context

Verified baseline (`main` `89cf6a33`, `v2.20.0`):
- **`lib/modootoday/stubs/` is already at `12/12` direct files** (`aliases.rb`, `cli.rb` `138L`, `git_paths.rb`, `last_modified.rb`, `page.rb`, `plan.rb`, `pwa.rb`, `records.rb`, `report.rb`, `source.rb`, `twins.rb`, `writer.rb`)! Any new migrator code **must** go into a subdirectory `lib/modootoday/stubs/migrate/`.
- `exe/` currently ships 4 executables listed in `jekyll-theme-modootoday.gemspec:30`: `modootoday-check`, `modootoday-stubs`, `modootoday-marketplace`, `jekyll-modootoday-native`.
- External ecosystem context (2026): Material for MkDocs is in maintenance mode with security support through **May 5, 2027** (successor Zensical reads `mkdocs.yml`, `pymdownx` `!!!`/`???`/`///` admonitions, and `=== "Tab"` tabs). Teams migrating to plain GFM (`md-components v1`) on GitHub Pages need deterministic, non-destructive converters and a single offline starter scaffolder.

## Proposed Decision (Draft — v2.21.0 WP6)

1. **Multi-platform migrator inside `lib/modootoday/stubs/migrate/` (`6/12` files, each `<= 150L`, Ruby stdlib only):**
   - `runner.rb`: CLI dispatch for `modootoday-stubs SRC --import=<kind>:<dir> [--out=DIR] [--write] [--json]`, symlink rejection, path-escape containment, non-destructive dry-run by default (never deletes source files; requires `--write`).
   - `mkdocs.rb`: parses `mkdocs.yml` (`site_name`, `nav:` tree, `docs_dir`), converts `!!!`/`???`/`///` admonitions -> GitHub Alerts (`> [!NOTE]`, `> [!TIP]`, `> [!WARNING]`, etc.) and `=== "Title"` tabs -> `c: tabs` headings; emits `nav_order` / `parent` / `_data/nav/main.yml`.
   - `jtd.rb`: converts Just the Docs `layout: default` -> `layout: doc`, `has_children`/`parent`/`nav_order`, and `include note.html` / `{: .note }` callouts -> GitHub Alerts.
   - `chirpy.rb`: maps Chirpy `_posts/` front matter (`categories`, `tags`, `pin`, `math`, `mermaid`) and `{: .prompt-tip|.prompt-warning|.prompt-danger|.prompt-info }` -> GitHub Alerts.
   - `docusaurus.rb`: maps `sidebar_position`/`slug`/`sidebar_label` and `:::note|tip|warning|danger|info` admonitions -> GitHub Alerts + `c: tabs` (`<Tabs>` flagged in unsupported report when nested).
   - `report.rb`: deterministic dry-run JSON/text report listing converted files, skipped files, and unsupported constructs with `file:line` references.
   - Wire `--import` flag into `lib/modootoday/stubs/cli.rb` (keeping `cli.rb <= 150L`, delegating option handling to `cli/args.rb` if needed).
2. **Offline starter scaffolder `exe/modootoday-init` + `lib/modootoday/init/` (`4/12` files, each `<= 150L`, zero runtime deps):**
   - Flags: `--starter=<name>` (all 14 starters from `script/starters/starters.yml` catalog), `--preset=<name>`, `--accent=#rrggbb`, `--lang=<code>`, `--track=github-pages|jekyll4`, `--out=<dir>`, `--list`, `--write`, `--json`.
   - Dry-run preview by default; refuses non-empty target without `--force`, rejects symlinks and path traversal.
   - Registers `"modootoday-init"` in `jekyll-theme-modootoday.gemspec` `executables`, updates `sot:modularity-and-extensibility`, `script/readme-commands`, and `docs/reference/cli.{md,ko.md,ja.md}` (and concise summary row in `README*.md <= 150L`).
3. **Tests:**
   - `test/stubs/migrate/mkdocs_test.rb`, `test/stubs/migrate/platforms_test.rb` (`<= 280L` each) covering fixtures for all 4 platforms, dry-run zero-write guarantee, symlink rejection, and unsupported-construct reporting.
   - `test/init/init_cli_test.rb` (`<= 250L`) covering `--list`, dry-run, `--write` scaffolding for both Tracks, invalid flag exit codes, and traversal rejection.

## Security & Governance Constraints

- Ruby stdlib only (`yaml`, `json`, `fileutils`, `pathname`), zero network calls, zero source-directory deletion.
- `lib/modootoday/stubs/` remains strictly at `12/12` direct files.
- `YAML.safe_load` only (`permitted_classes: [Date, Time]` when needed for front matter).
- `exe/modootoday-init` obeys `LayoutTest` (`<= 150L`), `README*.md <= 150L`, and `test/project/governance_test.rb`.

## Verification Plan

- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/stubs/migrate/mkdocs_test.rb`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/stubs/migrate/platforms_test.rb`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/init/init_cli_test.rb`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/project/layout_test.rb`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile sh script/ci/fast-gate`

## Status

Draft only. Ready for implementation in `v2.21.0` upon operator approval.
