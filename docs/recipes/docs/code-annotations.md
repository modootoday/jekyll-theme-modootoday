---
nav_order: 130
title: Code annotations
description: Highlight, focus, number lines, add frame titles, and mark words in code blocks with standard comments and zero JS.
last_modified_at: 2026-12-30T11:01:25+00:00
---
# Code annotations

`v2.15.0` adds opt-in, syntax-preserving line annotations for fenced code blocks without changing `md-components v1` fence grammar or shipping client-side JavaScript. `v2.16.0` expands this with zero-JS line numbers (`modootoday.code_line_numbers`), frame titles (`[!code title:...]`), word highlights (`[!code word:...]`), and standalone Rust support. `v2.17.0` adds zero-JS starting line numbers (`[!code start:N]`) and `c: tabs` compatibility with `[!code title:...]`. `v2.18.0` adds zero-JS collapsible blocks (`[!code collapse]`, `[!code collapse:<label>]`, `[!code collapse:end]`), clean diff/collapse copy (`extractCodeText`), and the shared golden corpus `test/fixtures/code-dx/cases.json`.

## 1. Enable the settings

Turn on `modootoday.code_annotations` and optionally `modootoday.code_line_numbers` in `_config.yml`:

```yaml
modootoday:
  code_annotations: true
  code_line_numbers: true
```

Both settings default to `false`. When unset or `false`, HTML output is unchanged and no annotation or line-numbering pass runs.

## 2. Supported markers

Place one of these markers inside a trailing comment (or a comment-only line for `title:` and `word:`) inside a fenced code block (`<pre class="highlight"><code>...</code></pre>`):

| Marker | Output / class | Effect |
|---|---|---|
| `[!code ++]` | `mt-cl mt-cl-add` | Diff addition highlight band with start accent border |
| `[!code --]` | `mt-cl mt-cl-del` | Diff deletion highlight band with start accent border |
| `[!code highlight]` | `mt-cl mt-cl-hl` | Primary accent highlight band |
| `[!code focus]` | `mt-cl mt-cl-focus` | Marks focused lines and adds `mt-code-focus` to `<pre>` to dim other lines |
| `[!code title:<label>]` | `<div class="mt-code-title">` | Adds an HTML-escaped frame header above `<pre>` from line 1 and removes the directive comment |
| `[!code start:<N>]` | `data-mt-ln="<number>"` | **2.17** Sets starting line number (`1..999999`, leading directive line, combinable with `title:`) rendered via CSS `attr(data-mt-ln)` with zero JS |
| `[!code collapse]` / `[!code collapse:<label>]` / `[!code collapse:end]` | `<details class="mt-code-collapse">` | **2.18** Wraps enclosed lines in a zero-JS collapsible block with HTML-escaped `<summary class="mt-code-collapse-btn">` (default `"Expand code"`), expanded in `@media print` |
| `[!code word:<term>]` | `<mark class="mt-cw">` | Highlights literal `<term>` matches inside text nodes only (never splits tags or HTML entities) |

Supported comment syntaxes (plain text or Rouge `<span class="c...">...</span>` tokens) are:

- `// [!code ...]`
- `# [!code ...]`
- `-- [!code ...]`
- `/* [!code ...] */`
- `<!-- [!code ...] -->`

Only the matched trailing comment marker is stripped from the rendered line; existing syntax highlighting spans on the line remain intact. Plain GitHub Markdown viewers still display valid comments without breaking code examples.

## 3. Example

```yaml
# [!code title:_config.yml]
# [!code word:code_line_numbers]
modootoday:
  code_theme: github # [!code --]
  code_annotations: true # [!code ++]
  code_line_numbers: true # [!code highlight]
```

With `[!code focus]`, non-focused lines dim to lower opacity until the reader hovers or focuses inside the code block (`:hover`, `:focus-within`). With `modootoday.code_line_numbers: true`, `<pre>` receives `mt-code-lines` and `.mt-cl::before` renders non-selectable CSS counter line numbers. **2.17** Adding `# [!code start:42]` (or `//`, `--`, `/* ... */`, `<!-- ... -->`) in the leading comment directive strips the directive line and emits `data-mt-ln` on each `.mt-cl` span, overriding the counter via `.mt-code-lines .mt-cl[data-mt-ln]::before { content: attr(data-mt-ln); }` with zero JavaScript. It works alongside `[!code title:...]` on lines 1–2, and `tabs.js` recognizes `.mt-code` wrappers and sibling `.mt-code-title` + `.highlighter-rouge|pre` pairs (wrapping them in `div.mt-code` using safe DOM APIs only, zero `innerHTML`, Trusted Types compliant) so titled code blocks work seamlessly inside `c: tabs`. Under `@media (forced-colors: active)`, highlight borders switch to `Highlight`, word marks use `Highlight`/`HighlightText`, line numbers remain legible, and dimmed lines stay at full opacity.

## 4. Liquid and Rust parity

- **Track A (pure Liquid)**: `_includes/modootoday/markdown/code.html` runs `code/dx_title.html`, `code/annotations.html`, `code/dx_word.html`, `code/lines.html`, and (**2.18**) `code/collapse.html` in linear order without JavaScript.
- **Track B (native transform)**: `TransformBridge` (`lib/jekyll_theme_modootoday/build/transform_bridge.rb`) forwards both `"code_annotations"` and `"code_line_numbers"` to `jekyll-modootoday-transform` (`code_annotations.rs`, `code_directive.rs`, `code_word.rs`, `code_collapse.rs`).
- **Clean diff/collapse copy (2.18)**: `extractCodeText(pre)` in `assets/js/modootoday/content/code-copy.js` (DOM-only, zero `innerHTML`, Trusted Types compliant) omits `.mt-cl-del` lines and `<summary class="mt-code-collapse-btn">` labels while preserving collapsed code lines and shell prompt stripping.
- **Shared parity corpus (2.18)**: `test/fixtures/code-dx/cases.json` (18 cases) is verified identically by both `test/check/v218/code_collapse_and_parity_test.rb` and `crates/jekyll-modootoday-transform/tests/code_parity_corpus_test.rs`.
- **Standalone Rust (`jekyll-modootoday build`)**: `BuildConfig` parses `modootoday.code_annotations` and `modootoday.code_line_numbers`, includes both flags in `global_digest`, and invalidates cached pages when toggled.
- **Styling**: `src/components/content/code/style.scss` (projected to `_sass/modootoday/components/content/_code.scss`) handles light, dark, and `forced-colors: active` modes with zero inline scripts or styles.

See also the [configuration guide](../../guides/configuration.md) and [Public API](../../reference/api.md).
