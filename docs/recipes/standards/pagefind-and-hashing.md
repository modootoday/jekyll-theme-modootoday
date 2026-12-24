---
nav_order: 50
title: Pagefind and asset hashing
description: Enable opt-in Track B Pagefind search for large sites, expand colocated content components, and hash shipped CSS stylesheets alongside ES modules.
last_modified_at: 2026-12-24T09:42:18+00:00
---
# Pagefind and asset hashing

Built-in Search v2 works on both classic GitHub Pages (Track A) and GitHub Pages Actions (Track B) with zero plugins. For very large sites built on Track B Actions, you can opt into Pagefind indexing while keeping Search v2 as the default everywhere else.

## 1. Opt into Track B Pagefind

Set `engine: pagefind` under `modootoday.search` in `_config.yml`:

```yaml
modootoday:
  search:
    engine: pagefind   # default: builtin
```

- **Track B (`actions`, theme `>= 2.2.0`)**: starter workflows automatically add the Pagefind indexing step after building `_site`.
- **Track A (`remote_theme`)**: `modootoday-check` warns when `engine: pagefind` is set without an Actions build step; keep `engine: builtin` (default) on classic GitHub Pages.
- The lazy client adapter (`assets/js/modootoday/chrome/search/pagefind.js`, activated by `data-engine="pagefind"` with optional `data-pagefind-path`) loads zero bytes and makes zero requests when `engine` is `builtin`, stays strict CSP and Trusted Types clean (`textContent` only), and reuses the existing header search box.

## 2. Hash CSS stylesheets alongside ES modules

Enable per-file SHA-256 12-hex content hashes for both ES modules and shipped CSS stylesheets:

```yaml
modootoday:
  asset_version: hash
```

Run or verify both manifests:

```sh
node script/assets/esm-manifest.mjs --write
node script/assets/esm-manifest.mjs --check
node script/assets/css-manifest.mjs --write
node script/assets/css-manifest.mjs --check
```

`css-manifest.mjs` writes `_data/css_manifest.json` and the gem-shipped pure-Liquid lookup include `_includes/modootoday/assets/css-hashes.html`, consumed automatically by `url.html` on both Track A and Track B.

## 3. Wave 2 colocated components

Additional pure-content components live under `src/components/content/` and project deterministically into runtime `_sass/modootoday/components/content/` and `_includes/modootoday/components/content/` paths:

```sh
ruby script/components/components-build --write
ruby script/components/components-build --check
```

See [Search](../search.md) and [Performance](../../guides/performance.md).
