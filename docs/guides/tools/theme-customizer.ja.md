---
lang: ja
permalink: /ja/guides/tools/theme-customizer/
translation_of: true
source_rev: sha256:f747622182f0
nav_order: 10
title: テーマカスタマイザー
description: CSSOM でプリセット、アクセント色、ニュートラル、コントラスト、角丸、フォントを確認し、検証済みの _config.yml と Sass スニペットをコピーできます。
sections:
  - c: widget
    name: customizer
    widget: theme-customizer
    props: {lang: ja}
  - how
last_modified_at: 2026-12-31T14:33:49+00:00
---
# テーマカスタマイザー

厳格なコンテンツセキュリティポリシー下で、ブラウザーからプリセットとブランドトークンを調整できます。プレビューの更新はすべて CSSOM のカスタムプロパティで行われ、インラインスタイル属性、ネットワーク通信、ローカルストレージは使いません。

## 対話型カスタマイザー

ライブプレビューの操作ツールを使うには JavaScript を有効にしてください。JavaScript がなくても、[ブランドトークン](../../recipes/brand-tokens.md)のレシピに沿って `_config.yml` の `preset`、`color`、`tokens` や `_sass/modootoday/_site.scss` の `$mt-overrides` を直接設定できます。

## スニペットの適用方法

1. ヘッダー・検索プレビューと WCAG 2.2 コントラストバッジを確認し、`#hash` 共有リンク（許可キーのみ、通信なし）をコピーします。
2. `_config.yml` スニペット、`_sass/modootoday/_site.scss` 上書きマップ、または DTCG `2025.10` トークン JSON をコピーします。
3. デプロイ前に `modootoday-check` で色のコントラストとトークン値を検証します。
