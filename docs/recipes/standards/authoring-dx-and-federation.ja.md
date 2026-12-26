---
lang: ja
permalink: /ja/recipes/standards/authoring-dx-and-federation/
source_rev: sha256:a998be278c03
translation_of: true
nav_order: 100
title: スキーマ、開発オーバーレイ、フェデレーション
description: JSON Schema 2020-12 による設定検証、ループバック開発オーバーレイ、複数リポジトリーの文書統合、バージョン別スナップショット手順です。
last_modified_at: 2026-12-26T08:41:38+00:00
---
# スキーマ、開発オーバーレイ、フェデレーション

標準ライブラリ専用の 4 つのツールにより、本番ランタイムのコストゼロでエディター検証、ローカル診断、複数リポジトリーの文書統合、バージョン別スナップショットを行えます。

## 1. JSON Schema `2020-12` 契約

リポジトリーの規則から決定論的な JSON Schema `2020-12` 定義（`schemas/config.schema.json`、`schemas/frontmatter.schema.json`）を生成・検証します。

```sh
ruby script/schema/generate.rb --write
ruby script/schema/generate.rb --check
```

エディターや YAML 言語サーバーから参照すると、`modootoday-check` と並行して補完やインライン検証を利用できます。

## 2. ローカルのループバック検査オーバーレイ

任意の診断オーバーレイを有効にしてローカル開発サーバーを起動します。

```sh
ruby script/dev/serve.rb --overlay
```

`script/dev/overlay.rb` はループバック（`127.0.0.1`）専用で動作し、出力テキストをすべてエスケープし（`innerHTML` なし）、本番 `_site/` ビルドには一切注入しません。

## 3. 複数リポジトリーの統合とバージョンスナップショット

`modootoday-stubs` でローカルの文書チェックアウトを統合したり、バージョン別のスナップショットを固定したりできます。

```sh
modootoday-stubs . --federate
modootoday-stubs . --federate --check
modootoday-stubs . --snapshot-version 2.5
```

- **フェデレーション（`lib/modootoday/stubs/federation/runner.rb`）**: `_data/federation.yml` を読み込み、安全な相対パス・シンボリックリンク・トラバーサル検証を適用し、内部リンクを決定論的に書き換え、ローカルチェックアウトから `source_rev` マニフェストを管理します（ビルド時 SSRF ゼロ）。
- **バージョンスナップショット（`lib/modootoday/stubs/versions/snapshot.rb`）**: 現在の文書ツリーを設定済みのバージョンプレフィックスへコピーし、`version:`・`noindex` の front matter を更新し、シンボリックリンク・上書き保護を適用します。

詳細は [複数リポジトリーの文書](../media/multi-repo.ja.md)、[Sveltia CMS セットアップ](sveltia-cms.ja.md)、[CLI リファレンス](../../reference/cli.ja.md) を参照してください。
