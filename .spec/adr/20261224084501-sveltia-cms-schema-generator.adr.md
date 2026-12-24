---
id: adr:modootoday/20261224084501
title: Deterministic Sveltia CMS schema generator in modootoday-stubs
status: active
created: 2026-12-24T08:45:01Z
updated: 2026-12-24T08:45:01Z
rel:
  governs: [lib/modootoday/stubs, lib/modootoday/stubs/cli.rb, exe/modootoday-stubs]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/modularity-and-extensibility, sot:modootoday/md-components]
---

# Deterministic Sveltia CMS schema generator in modootoday-stubs

## Context

Non-technical editors maintaining static Jekyll sites often want a browser-based Git editorial UI without running a server or installing Ruby plugins. Sveltia CMS (a drop-in Decap/Netlify CMS compatible static admin app) reads a declarative `config.yml` and an `index.html` entry page under `admin/`. Writing that schema by hand drifts from the site's `_config.yml`, collections, languages, and `md-components v1` front matter fields.

`lib/modootoday/stubs/` is currently at the 12-file directory cap (`test/project/layout_test.rb`), so new generator modules belong in a subdirectory `lib/modootoday/stubs/cms/`.

## Decision

1. **CLI surface**: extend `modootoday-stubs` with `--cms=sveltia [--out=DIR]` (default `--out=admin`), supporting existing `--write` and `--check` (preview by default) modes. Reject any `--cms` value other than `sveltia` and validate `--out` against null bytes, backslashes, leading slashes, and `..` traversal segments (matching `lib/modootoday/stubs/openapi/render.rb`).
2. **Module layout (stdlib-only Ruby)**:
   - `lib/modootoday/stubs/cms/config.rb` (`<= 150` lines): reads `_config.yml` safely via `YAML.safe_load_file`, extracting `url`, `baseurl`, `collections` (with `output: true`), `modootoday.languages`, `modootoday.records`, and front matter contracts.
   - `lib/modootoday/stubs/cms/sveltia.rb` (`<= 150` lines): deterministically emits `<out>/config.yml` (sorted keys, collection definitions, media folder, i18n config when multilingual, and `md-components v1`-safe field widgets) and a minimal `<out>/index.html` stub referencing a version-pinned Sveltia CMS asset URL (documenting SRI and CSP requirements explicitly).
3. **Zero runtime plugin requirement**: generated files are plain static YAML and HTML compatible with both Track A (classic GitHub Pages) and Track B (GitHub Pages Actions). Existing `--twins`, `--aliases`, `--records`, and `--openapi` behaviors remain unchanged.
4. **Safety and hygiene**: never emit secrets, OAuth client secrets, personal emails, or internal repository paths; emit placeholder `repo: OWNER/REPO` and `branch: main` when `site.github` metadata is absent. Exclude `<out>/` from `layout: sitemap` guidance and document CSP exceptions when serving the admin route separately.

## Consequences

Editors gain a deterministic, drift-free Sveltia CMS admin configuration generated directly from the site's Jekyll contracts using zero runtime plugins or extra Ruby gems.
