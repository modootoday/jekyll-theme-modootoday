---
lang: ja
permalink: /ja/recipes/docs/code-annotations/
source_rev: sha256:c15c36560cd0
translation_of: true
nav_order: 130
title: コード注釈
description: JavaScript なしで標準の末尾コメントだけを使い、構文ハイライトされたコードブロックの追加・削除・強調・フォーカス行を Rouge トークンごと保持して表示します。
last_modified_at: 2026-12-28T19:51:55+00:00
---
# コード注釈

`v2.15.0` では、`md-components v1` のフェンス文法を変えず、クライアント側 JavaScript なしで構文ハイライトを保持する任意の行注釈を追加します。

## 1. 設定を有効にする

`_config.yml` で `modootoday.code_annotations` を有効にします。

```yaml
modootoday:
  code_annotations: true
```

既定値は `false` です。未設定または `false` の場合、HTML 出力は変わらず注釈処理は実行されません。

## 2. 対応する末尾マーカー

フェンスコードブロック（`<pre class="highlight"><code>...</code></pre>`）の行末コメント内に、次の 4 種類のマーカーのいずれかを記述します。

| マーカー | 行クラス | 効果 |
|---|---|---|
| `[!code ++]` | `mt-cl mt-cl-add` | 追加行のハイライト帯と先頭ボーダー |
| `[!code --]` | `mt-cl mt-cl-del` | 削除行のハイライト帯と先頭ボーダー |
| `[!code highlight]` | `mt-cl mt-cl-hl` | プライマリアクセントの強調帯 |
| `[!code focus]` | `mt-cl mt-cl-focus` | フォーカス行を示し、`<pre>` に `mt-code-focus` を付けて他の行を薄く表示 |

対応するコメント形式（平文または Rouge の `<span class="c...">...</span>` トークン）は次のとおりです。

- `// [!code ...]`
- `# [!code ...]`
- `-- [!code ...]`
- `/* [!code ...] */`
- `<!-- [!code ...] -->`

一致した末尾コメントマーカーのみが描画結果から取り除かれ、行内の構文ハイライトトークンはそのまま保持されます。通常の GitHub Markdown ビューアーでも妥当なコメントとしてそのまま表示されます。

## 3. 例

```yaml
modootoday:
  code_theme: github # [!code --]
  code_annotations: true # [!code ++]
  search:
    palette: true # [!code highlight]
```

`[!code focus]` を使うと、コードブロックへのホバーまたはフォーカス（`:hover`、`:focus-within`）が行われるまで対象外の行が薄く表示されます。`@media (forced-colors: active)` では強調ボーダーが `Highlight` に切り替わり、薄い行も不透明度 `1` を保ちます。

## 4. Liquid と Rust のパリティ

- **Track A（純粋 Liquid）**: `_includes/modootoday/markdown/code/annotations.html` が `_includes/modootoday/markdown/code.html` に接続され、単一の線形走査を行います。
- **Track B（ネイティブ変換）**: `TransformBridge`（`lib/jekyll_theme_modootoday/build/transform_bridge.rb`）が `"code_annotations": true` を `jekyll-modootoday-transform`（`crates/jekyll-modootoday-transform/src/code_annotations.rs`）へ転送します。単独の `jekyll-modootoday build` は v2.15.0 では `code_annotations` を無効のまま維持します。
- **スタイル**: `src/components/content/code/style.scss`（`_sass/modootoday/components/content/_code.scss` に投影）がインラインスクリプト・スタイルなしでライト・ダーク・`forced-colors: active` モードに対応します。

関連ページ: [設定ガイド](../../guides/configuration.ja.md)、[公開 API](../../reference/api.ja.md)。
