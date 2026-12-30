---
lang: ja
permalink: /ja/recipes/docs/code-annotations/
source_rev: sha256:da0c26c9afb7
translation_of: true
nav_order: 130
title: コード注釈
description: JavaScript なしで標準コメントを使い、コードブロックの行強調・フォーカス・行番号・フレームタイトル・単語強調を Rouge トークンごと保持して適用します。
last_modified_at: 2026-12-30T11:02:57+00:00
---
# コード注釈

`v2.15.0` では、`md-components v1` のフェンス文法を変えず、クライアント側 JavaScript なしで構文ハイライトを保持する任意の行注釈を追加します。`v2.16.0` では JS なしの行番号（`modootoday.code_line_numbers`）、フレームタイトル（`[!code title:...]`）、単語強調（`[!code word:...]`）、単独 Rust 対応を追加します。`v2.17.0` では JS なしの開始行番号（`[!code start:N]`）と `c: tabs` 内での `[!code title:...]` 互換性を追加します。`v2.18.0` では JS なしの折りたたみ（`[!code collapse]`、`[!code collapse:<label>]`、`[!code collapse:end]`）、削除行と要約文言を除いたコピー（`extractCodeText`）、共有ゴールデンコーパス `test/fixtures/code-dx/cases.json` を追加します。

## 1. 設定を有効にする

`_config.yml` で `modootoday.code_annotations` と必要に応じて `modootoday.code_line_numbers` を有効にします。

```yaml
modootoday:
  code_annotations: true
  code_line_numbers: true
```

既定値はどちらも `false` です。未設定または `false` の場合、HTML 出力は変わらず注釈・行番号処理は実行されません。

## 2. 対応するマーカー

フェンスコードブロック（`<pre class="highlight"><code>...</code></pre>`）の行末コメント（`title:` と `word:` はコメント専用行も可）内に、次のマーカーのいずれかを記述します。

| マーカー | 出力 / クラス | 効果 |
|---|---|---|
| `[!code ++]` | `mt-cl mt-cl-add` | 追加行のハイライト帯と先頭ボーダー |
| `[!code --]` | `mt-cl mt-cl-del` | 削除行のハイライト帯と先頭ボーダー |
| `[!code highlight]` | `mt-cl mt-cl-hl` | プライマリアクセントの強調帯 |
| `[!code focus]` | `mt-cl mt-cl-focus` | フォーカス行を示し、`<pre>` に `mt-code-focus` を付けて他の行を薄く表示 |
| `[!code title:<label>]` | `<div class="mt-code-title">` | 1 行目の指示コメントを取り除き、HTML エスケープしたフレームヘッダーを `<pre>` の上に表示 |
| `[!code start:<N>]` | `data-mt-ln="<number>"` | **2.17** 開始行番号（`1..999999`、先頭の指示行、`title:` と併用可）を設定し、JS なしの CSS `attr(data-mt-ln)` で描画 |
| `[!code collapse]` / `[!code collapse:<label>]` / `[!code collapse:end]` | `<details class="mt-code-collapse">` | **2.18** 囲んだ行を HTML エスケープ済み `<summary class="mt-code-collapse-btn">`（既定 `"Expand code"`）付きの JS なし折りたたみブロックで囲む（`@media print` では展開） |
| `[!code word:<term>]` | `<mark class="mt-cw">` | テキストノード内のみでリテラル `<term>` 一致を強調（タグや文字実体参照を分割しない） |

対応するコメント形式（平文または Rouge の `<span class="c...">...</span>` トークン）は次のとおりです。

- `// [!code ...]`
- `# [!code ...]`
- `-- [!code ...]`
- `/* [!code ...] */`
- `<!-- [!code ...] -->`

一致した末尾コメントマーカーのみが描画結果から取り除かれ、行内の構文ハイライトトークンはそのまま保持されます。通常の GitHub Markdown ビューアーでも妥当なコメントとしてそのまま表示されます。

## 3. 例

```yaml
# [!code title:_config.yml]
# [!code word:code_line_numbers]
modootoday:
  code_theme: github # [!code --]
  code_annotations: true # [!code ++]
  code_line_numbers: true # [!code highlight]
```

`[!code focus]` を使うと、コードブロックへのホバーまたはフォーカス（`:hover`、`:focus-within`）が行われるまで対象外の行が薄く表示されます。`modootoday.code_line_numbers: true` では `<pre>` に `mt-code-lines` が付与され、`.mt-cl::before` が選択不可の CSS カウンター行番号を描画します。**2.17** 先頭のコメント行に `# [!code start:42]`（または `//`、`--`、`/* ... */`、`<!-- ... -->`）を書くと指示行が取り除かれ、各 `.mt-cl` に `data-mt-ln` が付いて `.mt-code-lines .mt-cl[data-mt-ln]::before { content: attr(data-mt-ln); }` により JavaScript なしで開始番号が反映されます。1〜2 行目で `[!code title:...]` と併用でき、`tabs.js` は `.mt-code` ラッパーと隣接 `.mt-code-title` + `.highlighter-rouge|pre` ペアを安全な DOM API のみ（`innerHTML` 不使用、Trusted Types 準拠）で `div.mt-code` パネルに包むため、`c: tabs` 内でもタイトル付きコードブロックが正しく動作します。`@media (forced-colors: active)` では強調ボーダーが `Highlight`、単語強調が `Highlight`/`HighlightText` に切り替わり、薄い行も不透明度 `1` を保ちます。

## 4. Liquid と Rust のパリティ

- **Track A（純粋 Liquid）**: `_includes/modootoday/markdown/code.html` が `code/dx_title.html`、`code/annotations.html`、`code/dx_word.html`、`code/lines.html`、（**2.18**）`code/collapse.html` を JS なしで線形順に実行します。
- **Track B（ネイティブ変換）**: `TransformBridge`（`lib/jekyll_theme_modootoday/build/transform_bridge.rb`）が `"code_annotations"` と `"code_line_numbers"` の両方を `jekyll-modootoday-transform`（`code_annotations.rs`、`code_directive.rs`、`code_word.rs`、`code_collapse.rs`）へ転送します。
- **diff・折りたたみ表示を除いたコピー（2.18）**: `assets/js/modootoday/content/code-copy.js` の `extractCodeText(pre)`（DOM 専用、`innerHTML` 不使用、Trusted Types 準拠）が、折りたたまれたコード行とシェルプロンプト除去を保ちながら `.mt-cl-del` 行と `<summary class="mt-code-collapse-btn">` の文言を除きます。
- **共有パリティコーパス（2.18）**: `test/fixtures/code-dx/cases.json`（18 件）を `test/check/v218/code_collapse_and_parity_test.rb` と `crates/jekyll-modootoday-transform/tests/code_parity_corpus_test.rs` の両方が同一基準で検証します。
- **単独 Rust（`jekyll-modootoday build`）**: `BuildConfig` が `modootoday.code_annotations` と `modootoday.code_line_numbers` を読み込み、`global_digest` に含めて切り替え時にキャッシュを無効化します。
- **スタイル**: `src/components/content/code/style.scss`（`_sass/modootoday/components/content/_code.scss` に投影）がインラインスクリプト・スタイルなしでライト・ダーク・`forced-colors: active` モードに対応します。

関連ページ: [設定ガイド](../../guides/configuration.ja.md)、[公開 API](../../reference/api.ja.md)。
