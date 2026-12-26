---
lang: ja
permalink: /ja/recipes/media/indieweb-slides-and-charts/
source_rev: sha256:42467a8ae374
translation_of: true
nav_order: 40
title: IndieWeb・スライド・対話型チャート
description: 任意の Fediverse・Webmention タグ設定、layout slides による Markdown スライド作成、SVG チャートツールチップと 30 ロケールの手順です。
last_modified_at: 2026-12-26T08:41:38+00:00
---
# IndieWeb・スライド・対話型チャート

3 つの機能はいずれも既定でオフであり、実行時プラグイン・インラインスクリプト・外部 CDN 依存なしで厳格な CSP を守ります。

## 1. 任意の IndieWeb・Fediverse メタデータ

`_config.yml` に `modootoday.indieweb` を指定します。

```yaml
modootoday:
  indieweb:
    fediverse_creator: "@docs@example.org"
    webmention: "https://webmention.example.org/receive"
    h_card: true
```

- `modootoday-check` が `fediverse_creator`（`@user@host`）と HTTPS 専用の `webmention` URL を検証します（サーバーは同梱しません）。
- `_includes/modootoday/head/indieweb.html` は設定時のみ `<meta name="fediverse:creator">` と `<link rel="webmention">` を出力します。

## 2. Markdown スライド（`layout: slides`）

`layout: slides` と `---` 区切りでスライドを作成します。

- `assets/js/modootoday/doc/slides.js` がキーボード操作（`ArrowLeft`、`ArrowRight`、`Space`、`Home`、`End`、`Escape`）、`aria-live` の状態通知、`innerHTML` なしの厳格 CSP 対応を提供します。
- 印刷時は全スライドが配布資料として出力されます（`@media print`）。

## 3. 対話型チャートファサードと 30 テーマロケール

- **対話型チャート**: `assets/js/modootoday/data/chart-interactive.js` がクリック時に静的チャートデータへ純粋 SVG/DOM のツールチップと系列切り替えを追加します（CDN・`eval`・`innerHTML` なし）。
- **30 の組み込みテーマロケール**: `nl`、`sv`、`cs`、`hu`、`he`（RTL）、`bn`、`hi` を追加し、`ruby script/i18n-build --check` でキー・プレースホルダー完全一致を検証します。

詳細は [設定](../../guides/configuration.ja.md)、[グラフ](../charts.ja.md)、[サイトを翻訳する](../../guides/translate-site.ja.md) を参照してください。
