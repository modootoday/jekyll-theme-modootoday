---
nav_order: 10
title: Responsive images and OG cards
description: Build-time recipe for AVIF and WebP srcset variants and deterministic 1200x630 OpenGraph cards using optional dev scripts outside Ruby.
last_modified_at: 2026-12-23T22:32:43+00:00
---
# Responsive images and OG cards

The theme gem avoids native image libraries so classic GitHub Pages stays fast and portable. Use the optional scripts under `script/media/` in local development or GitHub Actions to produce responsive AVIF/WebP assets and deterministic `1200x630` OpenGraph preview cards.

## 1. Prerequisites

The scripts check for optional encoders and print an install hint if unavailable. No heavy native dependencies are added to `Gemfile` or `package.json`.

## 2. Generate assets

1. Run `node script/media/images.mjs` against your source images directory to emit resized WebP (`sharp` or `cwebp`) and AVIF (`sharp`) variants and check drift with `--check`.
2. Run `node script/media/og-cards.mjs` (zero-dependency) to generate deterministic `1200x630` XML-escaped SVG social preview cards (`--check`).
3. Commit generated outputs or run both steps in Actions before building `_site`, then point front matter `image:` / `og_image:` at the deterministic output paths.

## 3. Compatibility

- Keep plain Markdown body rules (`md-components v1`) unchanged; commit explicit image dimensions when possible to prevent layout shift (CLS).
- Works identically on classic GitHub Pages (`remote_theme`) and Jekyll 4 (`actions`).
- Compatible with strict CSP and external C2PA signing ([C2PA Content Credentials](../standards/c2pa.md)).

See [Configuration](../../guides/configuration.md) and [Performance](../../guides/performance.md).
