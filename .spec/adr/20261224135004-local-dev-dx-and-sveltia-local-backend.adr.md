---
id: adr:modootoday/20261224135004
title: Local authoring DX server wrapper and Sveltia CMS local backend guide
status: active
created: 2026-12-24T13:50:04Z
updated: 2026-12-24T13:50:04Z
rel:
  governs: [script, docs/recipes/standards]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261224084501, sot:modootoday/governance-and-conventions]
---

# Local authoring DX server wrapper and Sveltia CMS local backend guide

## Context

Authors editing content locally coordinate several separate commands: `jekyll serve`, `esm-manifest.mjs`, `css-manifest.mjs`, `components-build`, and `modootoday-stubs`. Likewise, Sveltia CMS users generated via `modootoday-stubs --cms=sveltia` (`adr:modootoday/20261224084501`) benefit from a clear guide for local Git-backed editing before pushing to GitHub.

`script/` is at 12/12 files, so the new DX wrapper belongs in `script/dev/serve.rb`.

## Decision

1. **Local dev DX wrapper (`script/dev/serve.rb`, `<= 150` lines, stdlib-only Ruby)**:
   - Wraps `bundle exec jekyll serve --incremental --livereload` (defaulting to Jekyll 4 when available, supporting `--port`, `--host` defaulting to loopback `127.0.0.1`, `--source`, and `--config`).
   - Runs fast preflight checks before launching (and exposes `--check-only` to run checks and exit, plus `--dry-run` to print the exact command plan without spawning a server or mutating files).
   - Optionally runs a lightweight mtime-polling watcher (stdlib-only, zero `listen` gem additions) for manifest/stub checks (`esm-manifest`, `css-manifest`, `components-build --check`) when `--watch-checks` is passed, surfacing drift warnings cleanly without overwriting files unasked.
   - Never binds `0.0.0.0` by default and requires zero new runtime plugins or `Gemfile` dependencies.
2. **Sveltia CMS local backend guide**:
   - Extend `docs/recipes/standards/sveltia-cms.{md,ko.md,ja.md}` with a local authoring workflow covering Sveltia's browser-local File System Access backend, matching generated `admin/config.yml`, CSP/SRI boundaries, and verifying edits with `script/dev/serve.rb --check-only` and `modootoday-check`.
3. **Verification**:
   - Unit tests covering `--dry-run` plan output, `--check-only` exit status, invalid flag rejection, and loopback default binding.

## Consequences

Streamlines local authoring into one predictable stdlib command and closes the loop between Sveltia CMS local editing and Theme checks without adding runtime dependencies.
