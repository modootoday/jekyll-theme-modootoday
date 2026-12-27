---
id: adr:modootoday/20261227073001
title: Build-time auto image dimensions (--image-dims) and css compact delivery mode
status: active
created: 2026-12-27T07:30:00Z
updated: 2026-12-27T07:50:00Z
rel:
  governs: [lib/modootoday/image_size.rb, lib/modootoday/check/aaa/image_size.rb, lib/modootoday/stubs/precompute/image_dims.rb, lib/modootoday/stubs/cli.rb, _includes/modootoday/markdown/figures/image-dims.html, _includes/modootoday/markdown/components.html, crates/jekyll-modootoday-transform, _includes/modootoday/assets/registry.html, _includes/modootoday/stylesheets.html, lib/modootoday/check/config/keys/serving/delivery.rb]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions, sot:modootoday/md-components]
---

# Build-time auto image dimensions (`--image-dims`) and `css: compact` delivery mode

## Context

1. Plain Markdown images (`![alt](path.png)`) emit `<img>` without HTML `width` or `height` attributes because raw HTML and kramdown IAL are avoided for portability. Browsers cannot reserve aspect ratio before decode, causing CLS on content pages.
2. `lib/modootoday/check/aaa/image_size.rb` already implements a stdlib-only dimension reader for PNG, GIF, WebP, JPEG, and SVG, but lacks AVIF (`ispe` box) parsing and lives under `Check::AAA`.
3. `print/paper.css` sits at `626 B` gzip against a `640 B` cap in `_includes/modootoday/assets/registry.html`, triggering a near-cap warning on every starter build.
4. Multi-section pages under the default `css: split` mode link 9–15 separate theme stylesheets, while `css: bundle` merges every theme sheet into one large core file. Sites need a middle ground that keeps core small while cutting stylesheet requests.

## Decision

### 1. Shared `Modootoday::ImageSize` (+AVIF)

- Extract the stdlib pixel-dimension reader into `lib/modootoday/image_size.rb` (`PNG`, `GIF`, `WebP`, `JPEG`, `SVG`, plus AVIF `ispe` box parsing; `<= 120L`).
- Keep `Modootoday::Check::AAA::ImageSize` delegating to `Modootoday::ImageSize` so callers stay compatible.

### 2. `modootoday-stubs SRC --image-dims`

- Add `lib/modootoday/stubs/precompute/image_dims.rb` (`<= 140L`) scanning local site images (`.png`, `.jpg`, `.jpeg`, `.gif`, `.webp`, `.avif`, `.svg`, skipping `_site`, `vendor`, `node_modules`, `.git`).
- Emit deterministic sorted YAML at `_data/image_dims.yml` mapping site-root paths to `{w: W, h: H}` (`"/assets/images/foo.png": {w: 1200, h: 630}`). Support `--write` and check-only drift exit codes.
- Wire `--image-dims` via `lib/modootoday/stubs/cli/args.rb` and minimal dispatch in `lib/modootoday/stubs/cli.rb` (staying `<= 150L`).

### 3. Liquid and Rust dimension injection

- Add `_includes/modootoday/markdown/figures/image-dims.html`: no-op unless `site.data.image_dims` is present. Splits on `<img `, skips tags that already declare `width=` or `height=`, strips `site.baseurl`, `?query`, and `#hash` from `src`, looks up `site.data.image_dims[key]`, and injects `width="W" height="H" decoding="async"`.
- Call `figures/image-dims.html` from `_includes/modootoday/markdown/components.html` before `figures.html`.
- Add `crates/jekyll-modootoday-transform/src/image_dims.rs` and optional `#[serde(default)]` fields `image_dims: BTreeMap<String, [u32; 2]>` and `baseurl: String` on `TransformRequest`, preserving `ABI_VERSION = 1` and existing JSON payloads.

### 4. `print/paper.css` cap and `css: compact` mode

- Raise `print-paper` cap in `_includes/modootoday/assets/registry.html` from `640` to `768`.
- Extend `modootoday.css` enum in `lib/modootoday/check/config/keys/serving/delivery.rb` to `split`, `bundle`, `compact`.
- Add `/assets/css/modootoday-components.scss` (bundles `component` sheets) and `/assets/css/modootoday-sections.scss` (bundles `section` sheets), register both in `_mta_fixed` with measured gzip caps, and update `_includes/modootoday/stylesheets.html` so `css: compact` links `modootoday.css`, `modootoday-components.css`, optional layout bundle, `kind="css"` context sheets needed by the page, and `modootoday-sections.css` only when the page uses section sheets. Default `split` and `bundle` output stay byte-identical.

## Consequences

- Sites running `modootoday-stubs SRC --image-dims --write` get zero-CLS `width`/`height`/`decoding="async"` on both Track A (Liquid) and Track B (Rust transform) without changing Markdown body syntax.
- `print/paper.css` near-cap warnings disappear.
- Opt-in `css: compact` cuts multi-section stylesheet links down to 3–5 requests without affecting existing shadowing contracts in `split` or `bundle` modes.
