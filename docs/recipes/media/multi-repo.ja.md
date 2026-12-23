---
lang: ja
permalink: /ja/recipes/media/multi-repo/
source_rev: sha256:df0dae332734
translation_of: true
nav_order: 20
title: 複数リポジトリの静的文書公開
description: OpenAPI リファレンス、変更履歴 Atom フィード、ビルド時バックリンクを 1つの静的 GitHub Pages ビルドにまとめる手順です。
last_modified_at: 2026-12-23T22:27:27+00:00
---
# 複数リポジトリの静的文書公開

Jekyll ビルド前にコミット済みの仕様ファイルから静的 `md-components v1` ページを生成することで、プラグインなしのドキュメントサイトを維持できます。

## 1. OpenAPI リファレンスページの生成

コミット済みの OpenAPI 3.1 JSON または YAML 仕様に対し、標準ライブラリ専用の `modootoday-stubs` OpenAPI ジェネレーターを実行します。

```sh
modootoday-stubs . --openapi=openapi.yaml --out=docs/api --write
modootoday-stubs . --openapi=openapi.yaml --out=docs/api --check
```

生成した `.md` ファイルをコミット（または Actions で再生成）し、`modootoday-check SRC _site --twins` で検証します。

## 2. 変更履歴 Atom フィードの公開

`layout: changelog-feed`（`feed_source: data` を既定とする `layout: feed` の薄いラッパー）を使うスタブページを追加します。

```yaml
---
layout: changelog-feed
permalink: /changelog.xml
---
```

外部プラグインなしで RFC 4287 Atom XML を出力し、`layout: sitemap` から自動で除外されます。

## 3. ビルド時バックリンクの有効化

`_config.yml` で `modootoday.backlinks: true` を有効にすると、JavaScript なし・厳格な CSP 準拠で `site.pages` と `site.posts` 内の内部リンク元一覧を出力します。既定では無効のため、不要なサイトのビルド時間は増えません。

詳細は [設定](../../guides/configuration.ja.md)と [CLI リファレンス](../../reference/cli.ja.md) を参照してください。
