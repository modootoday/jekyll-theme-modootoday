---
nav_order: 120
title: Shortlinks and maintenance workflow
description: Generate deterministic /s/<id>/ static redirect stubs with --shortlinks and schedule weekly drift checks for image dimensions, timestamps, and AAA quality.
last_modified_at: 2026-12-27T20:56:21+00:00
---
# Shortlinks and maintenance workflow

`v2.14.0` adds deterministic `/s/<id>/` static redirects for long-lived share URLs and an opt-in weekly GitHub Actions workflow template for catching static drift without runtime services.

## 1. Deterministic shortlinks (`--shortlinks`)

Run `modootoday-stubs` before Jekyll to generate static `layout: redirect` stubs under `s/<id>/index.html` (`sitemap: false`, `search: false`, `twin: false`) and the lookup table `_data/shortlinks.yml`:

```sh
modootoday-stubs . --shortlinks           # preview planned creates and updates
modootoday-stubs . --shortlinks --write   # write s/<id>/index.html and _data/shortlinks.yml
modootoday-stubs . --shortlinks --check   # CI: exit 1 when stubs or _data/shortlinks.yml drift
```

- Pass `--json` for machine-readable plans (`mode`, `kinds`, `changes`) or `--quiet` to print only drift during `--check` and errors.
- Each published Markdown page gets an ID from front matter `short_id:` (must match `/^[a-z0-9][a-z0-9-]{1,31}$/`) or the first 8 hex characters of `SHA256(canonical_url)`.
- Duplicate or colliding IDs exit `2` (`ConfigError`); symlinks exit `3` (`DataError`).
- Pages with `published: false`, `sitemap: false`, or `layout: redirect` / `error` / `twin` are skipped, as are `.well-known`, `_site`, `vendor`, `node_modules`, and `.git`.

When `_data/shortlinks.yml` contains an entry for `page.url` and the page-actions menu is active, `page-actions` renders a `"Copy short link"` button (`page_actions.copy_short`).

```yaml
---
title: Upgrade guide
short_id: upgrade
---
```

## 2. Weekly maintenance workflow

Copy `script/starters/templates/maintenance.yml.erb` to `.github/workflows/maintenance.yml` (rendered for Track A `remote_theme` or Track B gem builds) to run read-only scheduled checks every Monday plus manual `workflow_dispatch`:

1. `modootoday-stubs . --image-dims --check` — flags stale or missing `_data/image_dims.yml` entries.
2. `modootoday-stubs . --last-modified --source-revs --check` — flags stale `last_modified_at:` stamps or `_data/source_revs.yml` hashes (requires `fetch-depth: 0`).
3. `modootoday-check . _site --aaa` — checks the built site against the 6-pillar AAA starter scorecard.

On Track A (`remote_theme`), the template fetches and verifies the matching `modootoday-cli` release tarball with `SHA256SUMS` and `gh attestation verify` under `permissions: contents: read`. On Track B (Bundler gem), it runs `bundle exec jekyll build` and the same checks directly.

See also the [CLI reference](../../reference/cli.md) and [configuration guide](../../guides/configuration.md).
