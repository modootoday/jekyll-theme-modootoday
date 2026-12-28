---
id: adr:modootoday/20261228194503
title: Opt-in syntax-preserving code block annotations via trailing comment markers
status: active
created: 2026-12-28T19:45:00Z
updated: 2026-12-28T19:50:00Z
rel:
  governs: [_includes/modootoday/markdown, src/components/content/code, _sass/modootoday/components/content, lib/modootoday/check/config, crates/jekyll-modootoday-transform]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/md-components, adr:modootoday/20261216141824]
---

# Decision

Add opt-in `modootoday.code_annotations: true` (default `false`) to render syntax-preserving diff, highlight, and focus line styling from standard trailing code comments without modifying `md-components v1` fence grammar or requiring client-side JavaScript.

## Supported Markers

Inside trailing comments (`//`, `#`, `--`, `/* ... */`, `<!-- ... -->`) in `<pre class="highlight"><code>...</code></pre>` blocks:
- `[!code ++]` -> `<span class="mt-cl mt-cl-add">...</span>` (green diff addition band)
- `[!code --]` -> `<span class="mt-cl mt-cl-del">...</span>` (red diff deletion band)
- `[!code highlight]` -> `<span class="mt-cl mt-cl-hl">...</span>` (accent highlight band)
- `[!code focus]` -> `<span class="mt-cl mt-cl-focus">...</span>` and adds `mt-code-focus` on `<pre>` to dim non-focused lines

## Parity & Safety

- Disabled by default: zero output change and zero runtime JS when `modootoday.code_annotations` is unset or `false`.
- Pure Liquid linear line pass (`_includes/modootoday/markdown/code/annotations.html`) wired into `code.html`.
- Rust parity in `crates/jekyll-modootoday-transform/src/code_annotations.rs` gated by `#[serde(default)] pub code_annotations: bool` in `TransformRequest` (`ABI_VERSION = 1`, `#![forbid(unsafe_code)]`). Track A (Liquid) and Track B (`TransformBridge`) apply `code_annotations: true`; standalone `jekyll-modootoday build` keeps it disabled in v2.15.0.
- Light, dark, and `forced-colors: active` safe styling in `src/components/content/code/style.scss`, projected with `components-build --write` and verified against `code.css` gzip cap.

## Consequences

- Closes the primary authoring DX gap vs Expressive Code (Starlight), Mintlify, and Fumadocs while preserving plain GitHub Markdown rendering, strict CSP, and zero-JS output.
