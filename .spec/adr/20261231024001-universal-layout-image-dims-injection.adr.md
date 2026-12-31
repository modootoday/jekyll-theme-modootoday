---
id: adr:modootoday/20261231024001
title: Universal layout image_dims injection via links/content.html
status: active
created: 2026-12-31T02:40:01Z
updated: 2026-12-31T02:46:00Z
rel:
  governs: [_includes/modootoday/links/content.html, _includes/modootoday/markdown/figures/image-dims.html, test/stubs/precompute/image_dims_test.rb]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261225014501, adr:modootoday/20261230222004]
---

# Universal layout `image_dims` injection via `links/content.html`

## Context

In `v2.19.0`, visual-polish hero banners (`assets/images/hero.svg#light`) added to non-`home` starters exposed an asymmetry: `_includes/modootoday/markdown/figures/image-dims.html` ran only inside `_includes/modootoday/markdown/components.html`, which only `_layouts/doc.html` and `_layouts/reference.html` invoke. Layouts that render `{{ content }}` directly under `_layouts/default.html`—such as `blog`, `hub`, `news`, `post`, `home`, `course`, `book`, and `project`—emitted `<img>` tags without `width`, `height`, or `decoding="async"`, causing measurable CLS (`0.024–0.093`) in starter demo audits even when `_data/image_dims.yml` existed.

## Decision

Wire `_includes/modootoday/markdown/figures/image-dims.html` directly into `_includes/modootoday/links/content.html` right after `figures.html`, guarded by `{%- if site.data.image_dims.size > 0 and _h contains "<img " -%}`.

1. **Universal parity**: Every layout extending `_layouts/default.html` automatically receives build-time `width`, `height`, and `decoding="async"` from `_data/image_dims.yml`, matching `doc`/`reference` and Rust `TransformBridge` / standalone renderer behavior.
2. **Zero-cost when unused**: Sites without `_data/image_dims.yml` or pages without `<img ` perform no extra include work.
3. **Strict-mode safe & idempotent**: Uses standard Liquid 4.x syntax (`error_mode: :strict`). Images that already declare `width=` or `height=` (including `doc`/`reference` pages already processed by `components.html` or Rust `TransformBridge`) are skipped unchanged, preventing duplicate attributes.
4. **SemVer PATCH**: Additive bug fix with zero new config keys, CLI flags, or breaking changes (`v2.19.1` per `adr:modootoday/20261225014501`).

## Consequences

- `blog`, `hub`, `news`, and all other `_layouts/default.html` layouts achieve deterministic zero CLS for Markdown body images once `_data/image_dims.yml` is generated via `modootoday-stubs . --image-dims --write`.
- Restores hero banners safely on `blog` and `help-center` starters with explicit `width="820" height="300" decoding="async"`.
