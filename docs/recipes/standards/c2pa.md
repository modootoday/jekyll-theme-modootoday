---
nav_order: 20
title: C2PA Content Credentials
description: External GitHub Actions guidance for signing and verifying C2PA Content Credentials manifests on static media without adding Ruby dependencies.
last_modified_at: 2026-12-23T22:27:27+00:00
---
# C2PA Content Credentials

`jekyll-theme-modootoday` keeps binary C2PA signing and cryptographic verification out of pure Liquid and Ruby stdlib builds so classic GitHub Pages sites stay zero-plugin and deterministic. Sign images or downloadable media outside the theme runtime in GitHub Actions, then commit or deploy the signed assets alongside your site.

## 1. Boundaries

- **In theme scope**: preserving static asset paths, serving committed media files unchanged, validating opt-in sidecar manifests (`modootoday.marketplace.c2pa: {verify, manifest_dir}` for `*.c2pa` / `*.c2pa.json`), and documenting provenance metadata cleanly in front matter or captions.
- **Out of theme scope**: embedding private keys in Jekyll builds, bundling native C2PA binaries in the gem, or mutating images inside Liquid.

## 2. External Actions signing step

Use a dedicated workflow job with your chosen C2PA CLI (for example `c2patool`) and secrets stored in GitHub Actions:

```yaml
- name: Sign release images with C2PA
  env:
    C2PA_CERT: ${{ secrets.C2PA_CERT_PEM }}
    C2PA_KEY: ${{ secrets.C2PA_PRIVATE_KEY }}
  run: |
    # Sign built copies inside _site/assets/images/ before deploy.
    # Never commit private keys or unsigned secrets into the repository.
    c2patool _site/assets/images/hero.jpg -m manifest.json -o _site/assets/images/hero.signed.jpg
    mv _site/assets/images/hero.signed.jpg _site/assets/images/hero.jpg
```

## 3. Verification and caching

1. Verify every signed asset with your CLI before publishing (`c2patool _site/assets/images/hero.jpg`).
2. Keep deterministic filenames or update `asset_version: build` so CDN caches never mix signed and unsigned bytes.
3. Combine with `modootoday.media` / responsive image generation before signing so every emitted AVIF/WebP variant carries a valid manifest.

See [Responsive images and OG cards](../media/media-og.md) and [Configuration](../../guides/configuration.md).
