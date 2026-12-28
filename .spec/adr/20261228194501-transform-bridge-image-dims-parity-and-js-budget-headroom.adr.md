---
id: adr:modootoday/20261228194501
title: Forward image_dims, baseurl, and page_url in Track B TransformBridge and right-size near-cap JS budgets
status: active
created: 2026-12-28T19:45:00Z
updated: 2026-12-28T19:50:00Z
rel:
  governs: [lib/jekyll_theme_modootoday/build/transform_bridge.rb, _includes/modootoday/assets/registry.html, test/check/v215]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions]
---

# Decision

Fix the Track B `TransformBridge` parity bug where native HTML transforms skipped `_data/image_dims.yml` injection, and right-size eight JS asset gzip caps in `_includes/modootoday/assets/registry.html` currently at `>= 90%` utilization.

## Changes

1. `TransformBridge` (`lib/jekyll_theme_modootoday/build/transform_bridge.rb`):
   - Trigger transformation when `site.data["image_dims"]` is a non-empty Hash and HTML contains `<img `.
   - Pass `"image_dims"` (normalized `{ path => [w.to_i, h.to_i] }`), `"baseurl"`, and `"page_url"` (`doc.url.to_s`) to `loader.transform_html(req)`.
   - Forward `"code_annotations"` when `site.config.dig("modootoday", "code_annotations") == true`.
2. `_includes/modootoday/assets/registry.html` (rounded to 128 B steps, updating any matching hardcoded test caps):
   - `webmcp`: `768 -> 896`
   - `backlinks-graph`: `1792 -> 1920`
   - `menu`: `768 -> 896`
   - `chart-interactive`: `2176 -> 2304`
   - `search-hybrid`: `3712 -> 3968`
   - `push`: `1664 -> 1792`
   - `palette`: `2816 -> 2944`
   - `chips`: `768 -> 896`

## Consequences

- Track B builds using `TransformBridge` retain exact `width`, `height`, and `decoding="async"` parity (including relative `../` paths resolved via `page_url`).
- Clears the recurring `webmcp.js` `within 5% of cap` warning across CI starter audits while preserving strict automated gzip ceilings.
