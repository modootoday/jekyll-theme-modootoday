---
id: adr:modootoday/20270101010007
title: Hugo, Starlight, and Obsidian migrator adapters on shared Migrate::Walker
status: active
created: 2027-01-01T01:02:02Z
updated: 2027-01-01T01:02:02Z
rel:
  governs: [lib/modootoday/stubs/migrate/report.rb, lib/modootoday/stubs/migrate/docusaurus.rb, lib/modootoday/stubs/migrate/hugo.rb, lib/modootoday/stubs/migrate/starlight.rb, lib/modootoday/stubs/migrate/obsidian.rb, lib/modootoday/stubs/migrate/runner.rb]
  depends_on: [adr:modootoday/20261231050006, adr:modootoday/20270101010003]
---

# Hugo, Starlight, and Obsidian migrator adapters

## Context

Following WS3 (`adr:modootoday/20270101010003`), `lib/modootoday/stubs/migrate/` has `7/12` direct files anchored on the single symlink-safe `Migrate::Walker`, while `lib/modootoday/stubs/` remains full at `12/12`. `docusaurus.rb` (`64L`) currently contains `OPEN_RE` and the `:::` colon-admonition conversion loop locally. Adding Hugo, Astro Starlight, and Obsidian adapters expands migration coverage cleanly within `migrate/` (`7 -> 10/12`) without duplicating directory traversal or admonition parsing.

## Decision

1. **Extract shared `convert_colon_admonitions` helper:**
   - Move `OPEN_RE` and the `:::` admonition block converter out of `lib/modootoday/stubs/migrate/docusaurus.rb` into `lib/modootoday/stubs/migrate/report.rb` (or `walker.rb` if tighter; `report.rb` is `93L` so extracting keeps it `<= 150L`).
   - Reuse the single helper from both `docusaurus.rb` and `starlight.rb` — zero duplicated admonition loops.
2. **Add 3 new adapters on shared `Migrate::Walker` (`migrate/` `7 -> 10/12`, each `<= 150L`, Ruby stdlib only):**
   - `hugo.rb`: parses YAML (`---`) and minimal safe flat TOML (`+++` key/value scalars/arrays, zero `eval`/external gems) front matter; maps weight/title/date/slug/tags/categories; converts common Hugo shortcodes (`notice`/`note`/`tip`/`warning`) and flags unknown shortcodes as unsupported with `file:line`.
   - `starlight.rb`: handles `.md` and `.mdx` (outputting `.md`), maps `sidebar.order` -> `nav_order` and `description`/`title`, flags raw JSX imports/components via `Report.flag_raw_jsx`, and reuses `convert_colon_admonitions` for `:::note|tip|caution|danger` blocks.
   - `obsidian.rb`: skips `.obsidian/` configuration directories cleanly; converts Obsidian callouts (`> [!type] title`) to GitHub Alerts; converts `[[wikilinks|alias]]` and `![[embeds]]` **only outside fenced code blocks**; flags `dataview` and `.canvas`/canvas blocks in the unsupported report.
3. **Register adapters & tests:**
   - Register `"hugo"`, `"starlight"`, and `"obsidian"` in `Migrate::Runner::PLATFORMS` (keeping `runner.rb <= 150L`) and update `cli.rb` platform help if needed (re-running `script/readme-commands` only when `cli.rb` OPTIONS change).
   - Add `test/stubs/migrate/extra_platforms_test.rb` (`<= 300L`) covering Hugo (YAML + flat TOML `+++` + shortcodes), Starlight (`.mdx`, `sidebar.order`, colon admonitions, JSX flagging), Obsidian (callouts, wikilinks/embeds skipped inside code fences, `.obsidian/` skipped, `dataview`/`canvas` flagged), symlink/traversal rejection, `--check` drift exit `1`, and `--copy-assets` parity.

## Security & Governance Constraints

- Ruby stdlib only in `lib/modootoday/`; `YAML.safe_load(..., aliases: false)`; minimal flat TOML parser with zero code execution and strict line bounds.
- All file walking, symlink checks, `File.realpath` containment, traversal guards, and asset allowlists go strictly through `Migrate::Walker`.
- `lib/modootoday/stubs/` stays at `12/12`; `lib/modootoday/stubs/migrate/` moves from `7/12` to `10/12`; every code file `<= 150L`, test file `<= 300L`.

## Verification Plan

- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/stubs/migrate/extra_platforms_test.rb`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/stubs/migrate/mkdocs_test.rb`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/stubs/migrate/platforms_test.rb`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/checker/stdlib_requires_test.rb`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/project/layout_test.rb`

## Status

Draft. Pending Option B implementation and independent verification.
