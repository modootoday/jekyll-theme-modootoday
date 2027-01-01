---
lang: ja
permalink: /ja/guides/tools/section-builder/
translation_of: true
source_rev: sha256:aa87e92cbd9e
nav_order: 20
title: セクションビルダー
description: md-components v1 のランディング・文書・製品ページを組み立て、生 HTML や Liquid を含まない sections YAML と Markdown をコピーできます。
sections:
  - c: widget
    name: section_builder
    widget: section-builder
    props: {lang: ja}
  - how
last_modified_at: 2027-01-01T01:17:18+00:00
---
# セクションビルダー

厳格なコンテンツセキュリティポリシー下で、ブラウザーから `sections:` front matter と対応する `## Heading` Markdown ブロックを作成できます。インラインスタイル、ネットワーク通信、ローカルストレージを使わず DOM ノードのみで更新します。

## 対話型ビルダー

セクションビルダーを使うには JavaScript を有効にしてください。JavaScript がなくても、`hero`、`cards`、`features`、`split`、`steps`、`stats`、`faq`、`cta`、`pricing`、`timeline`、`tabs`、`callout` の 12 種類を `sections:` front matter で直接記述できます。

## 使い方

1. プリセット（`landing`、`docs`、`product`）を読み込むか、セクションを追加・複製・並べ替え・編集します。
2. 構成プレビューで見出し、スラッグ、項目の順序を確認します。
3. `sections:` YAML、ページ全体の Markdown（生 HTML・Liquid なし）、または検証済み `#hash` 共有リンク（最大 4096 文字）をコピーします。配色やトークンは[テーマカスタマイザー](theme-customizer.ja.md)で調整できます。
