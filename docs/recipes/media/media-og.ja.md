---
lang: ja
permalink: /ja/recipes/media/media-og/
source_rev: sha256:53a8989ad3fd
translation_of: true
nav_order: 10
title: レスポンシブ画像と OG カード
description: Ruby 外の任意スクリプトで AVIF/WebP srcset バリアントと決定論的な 1200x630 OpenGraph カードをビルド時に生成するレシピです。
last_modified_at: 2026-12-23T22:32:43+00:00
---
# レスポンシブ画像と OG カード

テーマ gem はクラシックな GitHub Pages の可搬性と速度を保つため、ネイティブ画像ライブラリを含めません。ローカルや GitHub Actions で `script/media/` の任意スクリプトを実行し、レスポンシブ AVIF/WebP アセットと決定論的な `1200x630` OpenGraph プレビューカードを生成してください。

## 1. 前提条件

スクリプトは任意のエンコーダーが見つからない場合に導入ヒントを出して終了します。`Gemfile` や `package.json` には重いネイティブ依存関係を追加しません。

## 2. アセット生成

1. 元の画像ディレクトリに対して `node script/media/images.mjs` を実行し、リサイズした WebP（`sharp` または `cwebp`）と AVIF（`sharp`）バリアントを生成して `--check` で差分を確認します。
2. 依存ゼロの `node script/media/og-cards.mjs` を実行し、決定論的な `1200x630` XML エスケープ SVG の SNS プレビューカードを生成します（`--check`）。
3. 生成物をコミットするか、Actions で `_site` のビルド前に実行し、front matter の `image:` / `og_image:` に決定論的なパスを指定します。

## 3. 互換性

- 本文 Markdown 規則（`md-components v1`）は変えません。レイアウトシフト（CLS）防止のため、可能なら画像サイズを明示してください。
- クラシックな GitHub Pages（`remote_theme`）と Jekyll 4（`actions`）で同じように動作します。
- 厳格な CSP および外部 C2PA 署名（[C2PA コンテンツ資格情報](../standards/c2pa.ja.md)）と併用できます。

詳細は [設定](../../guides/configuration.ja.md)と [パフォーマンス](../../guides/performance.ja.md) を参照してください。
