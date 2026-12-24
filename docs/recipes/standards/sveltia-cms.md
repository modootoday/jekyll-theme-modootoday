---
nav_order: 40
title: Sveltia CMS setup
description: Generate a deterministic Sveltia CMS static admin config and HTML entry page directly from Jekyll collections, languages, and front matter contracts.
last_modified_at: 2026-12-24T13:55:26+00:00
---
# Sveltia CMS setup

Generate a static browser-based editorial UI for non-technical contributors without adding a server or required Ruby plugins. `modootoday-stubs` reads `_config.yml` and writes a deterministic Sveltia CMS configuration under `admin/` (or a custom `--out=DIR`).

## 1. Generate the admin files

Preview first, then write or verify in CI:

```sh
modootoday-stubs . --cms=sveltia
modootoday-stubs . --cms=sveltia --write
modootoday-stubs . --cms=sveltia --check
```

Pass `--out=DIR` to place the generated `config.yml` and `index.html` in another safe relative directory (default: `admin`). Paths containing null bytes, backslashes, leading slashes, or `..` traversal segments are rejected.

## 2. What is generated

- `<out>/config.yml`: sorted deterministic YAML containing `backend` (`repo: OWNER/REPO` and `branch: main` placeholders when `site.github` metadata is absent), media folders, multilingual `i18n` config when `modootoday.languages` is set, and collection schemas matching `collections:` and `modootoday.records:` with `md-components v1`-safe field widgets.
- `<out>/index.html`: a minimal static entry page pointing at a version-pinned Sveltia CMS script. No secrets, OAuth client secrets, personal emails, or internal repository paths are emitted.

## 3. Local authoring backend and `serve.rb`

Edit content locally against your working tree before pushing to GitHub:

1. Open `/<out>/` in a browser supporting the File System Access API and select the repository root folder to edit collections directly on disk with Sveltia's local backend.
2. Run the stdlib-only local dev wrapper (`script/dev/serve.rb`) to preview changes with Jekyll 4 incremental rebuilds and optional manifest/stub checks (loopback `127.0.0.1` by default):

```sh
ruby script/dev/serve.rb --dry-run
ruby script/dev/serve.rb --check-only
ruby script/dev/serve.rb --watch-checks
```

3. Validate edits with `modootoday-check . _site` before committing.

## 4. Sitemap, SRI, and CSP notes

1. Exclude `<out>/` from `layout: sitemap` and `search.json` so editorial routes are not indexed.
2. Add Subresource Integrity (`integrity` + `crossorigin="anonymous"`) if your CDN mirror supplies a pinned hash for the CMS bundle.
3. Because third-party CMS scripts need broader `script-src` / `connect-src` rules than the theme's strict default, apply relaxed CSP headers only on the `/<out>/` route rather than site-wide.

See [CSP](../csp.md) and [CLI reference](../../reference/cli.md).
