---
lang: ja
permalink: /ja/recipes/standards/api-specs/
source_rev: sha256:0167bb4fea24
translation_of: true
nav_order: 70
title: マルチプロトコル API 仕様
description: 標準ライブラリ Ruby のみで OpenAPI 3.1 の Webhook とスキーマ、GraphQL SDL、AsyncAPI から静的参照ページを生成する手順です。
last_modified_at: 2026-12-24T13:55:26+00:00
---
# マルチプロトコル API 仕様

`modootoday-stubs` は OpenAPI 3.1、GraphQL SDL、AsyncAPI の定義を、Track A（クラシックな GitHub Pages）と Track B（GitHub Pages Actions）のどちらでもプラグインなしで使える決定論的な `md-components v1` Markdown ページへ変換します。

## 1. OpenAPI 3.1 の拡張

OpenAPI 生成（`modootoday-stubs . --openapi=SPEC`）は次に対応します。

- **ローカル `$ref` 展開**: 循環検出と深さ・ノード数上限のもとで `#/components/...` ポインターを展開します（外部 HTTP やファイルの `$ref` は取得しません）。
- **Webhook**: `paths:` と並んで `webhooks:` の操作を出力します。
- **レスポンス例**: `example` / `examples` を JSON コードブロックとして出力します。

## 2. GraphQL SDL と AsyncAPI

まずプレビューで確認し、書き込みや CI での差分チェックを行います。

```sh
modootoday-stubs . --spec=graphql:schema.graphql --out=docs/api/graphql
modootoday-stubs . --spec=graphql:schema.graphql --out=docs/api/graphql --write
modootoday-stubs . --spec=asyncapi:asyncapi.yaml --out=docs/api/events --write
modootoday-stubs . --spec=asyncapi:asyncapi.yaml --out=docs/api/events --check
```

| 仕様種別 | 入力形式 | 出力内容 |
| --- | --- | --- |
| `graphql` | `.graphql` / `.gql` SDL | `Query`、`Mutation`、`Subscription`、object/input/enum/interface/union/scalar 型と説明 |
| `asyncapi` | AsyncAPI 2.x/3.x JSON または YAML | チャネル、オペレーション、メッセージペイロード、バインディング概要 |

どちらのジェネレーターも標準ライブラリ Ruby（`JSON.parse`、`YAML.safe_load_file`、線形走査）のみを使い、不正な仕様種別や安全でない `--out` パス（`\0`、`\`、先頭 `/`、`..`）を拒否し、生 HTML なしの `layout: doc` front matter を出力します。

詳細は [Docs MCP ブリッジ](mcp-bridge.ja.md)と [CLI リファレンス](../../reference/cli.ja.md) を参照してください。
