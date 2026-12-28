---
nav_order: 130
title: Code annotations
description: Highlight, focus, and mark added or removed lines in syntax-highlighted code blocks using standard trailing comments with zero JavaScript.
last_modified_at: 2026-12-28T20:22:48+00:00
---
# Code annotations

`v2.15.0` adds opt-in, syntax-preserving line annotations for fenced code blocks without changing `md-components v1` fence grammar or shipping client-side JavaScript.

## 1. Enable the setting

Turn on `modootoday.code_annotations` in `_config.yml`:

```yaml
modootoday:
  code_annotations: true
```

The setting defaults to `false`. When unset or `false`, HTML output is unchanged and no annotation pass runs.

## 2. Supported trailing markers

Place one of four markers inside a trailing comment at the end of a line inside a fenced code block (`<pre class="highlight"><code>...</code></pre>`):

| Marker | Line class | Effect |
|---|---|---|
| `[!code ++]` | `mt-cl mt-cl-add` | Diff addition highlight band with start accent border |
| `[!code --]` | `mt-cl mt-cl-del` | Diff deletion highlight band with start accent border |
| `[!code highlight]` | `mt-cl mt-cl-hl` | Primary accent highlight band |
| `[!code focus]` | `mt-cl mt-cl-focus` | Marks focused lines and adds `mt-code-focus` to `<pre>` to dim other lines |

Supported comment syntaxes (plain text or Rouge `<span class="c...">...</span>` tokens) are:

- `// [!code ...]`
- `# [!code ...]`
- `-- [!code ...]`
- `/* [!code ...] */`
- `<!-- [!code ...] -->`

Only the matched trailing comment marker is stripped from the rendered line; existing syntax highlighting spans on the line remain intact. Plain GitHub Markdown viewers still display valid comments without breaking code examples.

## 3. Example

```yaml
modootoday:
  code_theme: github # [!code --]
  code_annotations: true # [!code ++]
  search:
    palette: true # [!code highlight]
```

With `[!code focus]`, non-focused lines dim to lower opacity until the reader hovers or focuses inside the code block (`:hover`, `:focus-within`). Under `@media (forced-colors: active)`, highlight borders switch to `Highlight` and dimmed lines stay at full opacity.

## 4. Liquid and Rust parity

- **Track A (pure Liquid)**: `_includes/modootoday/markdown/code/annotations.html` performs a single linear scan wired into `_includes/modootoday/markdown/code.html`.
- **Track B (native transform)**: `TransformBridge` (`lib/jekyll_theme_modootoday/build/transform_bridge.rb`) forwards `"code_annotations": true` to `jekyll-modootoday-transform` (`crates/jekyll-modootoday-transform/src/code_annotations.rs`). Standalone `jekyll-modootoday build` keeps `code_annotations` disabled in v2.15.0.
- **Styling**: `src/components/content/code/style.scss` (projected to `_sass/modootoday/components/content/_code.scss`) handles light, dark, and `forced-colors: active` modes with zero inline scripts or styles.

See also the [configuration guide](../../guides/configuration.md) and [Public API](../../reference/api.md).
