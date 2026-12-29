---
id: adr:modootoday/20261229011502
title: Opt-in zero-JS Expressive Code DX with line numbers, file titles, and word highlights
status: active
created: 2026-12-29T01:15:00Z
updated: 2026-12-29T01:25:00Z
rel:
  governs: [lib/modootoday/check/config/keys/pages/content.rb, schemas/config.schema.json, _includes/modootoday/markdown/code.html, _includes/modootoday/markdown/code, src/components/content/code, lib/jekyll_theme_modootoday/build/transform_bridge.rb, lib/jekyll_theme_modootoday/build/markdown_bridge.rb, crates/jekyll-modootoday-transform, test/check/v216]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261228194503, sot:modootoday/md-components]
---

# Decision

Narrow the code-block DX gap with Starlight Expressive Code while keeping `md-components v1` fences, zero client-side JS, strict CSP, and Track A/B/Rust parity intact.

## Changes

1. **Opt-in line numbers (`modootoday.code_line_numbers: true`, default `false`):**
   - Registered as boolean key in `lib/modootoday/check/config/keys/pages/content.rb` and `schemas/config.schema.json`.
   - When `true`, adds `mt-code-lines` to `<pre class="highlight ...">` and renders non-selectable CSS counter line numbers on `.mt-cl::before` (zero JS, `forced-colors` safe).
   - Included in `DiffCache` `cfg_parts` and forwarded through `TransformBridge`.
2. **Code frame title (`[!code title:<label>]`):**
   - Active when `modootoday.code_annotations: true`. Recognized on the first line's trailing comment (plain or Rouge `<span class="c...">`).
   - Emits an HTML-escaped `<div class="mt-code-title">` frame header above `<pre>` and removes the directive comment cleanly.
3. **Literal word highlight (`[!code word:<term>]`):**
   - Active when `modootoday.code_annotations: true`. Recognized on trailing comments or standalone comment-only lines.
   - Wraps literal matches of `<term>` in `<mark class="mt-cw">...</mark>` **inside text nodes only** (skipping HTML tags and never splitting entities/tags; linear, zero ReDoS).

## Consequences

- Zero output change when both `code_annotations` and `code_line_numbers` remain `false`.
- Valid standard comments in GitHub Markdown previews; full syntax highlighting preserved on both Liquid and Rust transform paths.
