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
last_modified_at: 2026-12-24T08:56:40+00:00
---
# テーマカスタマイザー

厳格なコンテンツセキュリティポリシー下で、ブラウザーからプリセットとブランドトークンを調整できます。プレビューの更新はすべて CSSOM のカスタムプロパティで行われ、インラインスタイル属性、ネットワーク通信、ローカルストレージは使いません。

## 対話型カスタマイザー

ライブプレビューの操作ツールを使うには JavaScript を有効にしてください。JavaScript がなくても、[ブランドトークン](../../recipes/brand-tokens.md)のレシピに沿って `_config.yml` の `preset`、`color`、`tokens` や `_sass/modootoday/_site.scss` の `$mt-overrides` を直接設定できます。

## スニペットの適用方法

1. `_config.yml` のスニペットをサイト設定ファイルに貼り付けます。
2. 必要に応じて `_sass/modootoday/_site.scss` のスニペットをコピーし、ビルド時にライト・ダーク両方のトークンマップを上書きします。
3. デプロイ前に `modootoday-check` で色のコントラストとトークン値を検証します。
