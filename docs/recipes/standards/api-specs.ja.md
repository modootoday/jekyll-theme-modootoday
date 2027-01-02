---
lang: ja
permalink: /ja/recipes/standards/api-specs/
source_rev: sha256:71adca82e106
translation_of: true
nav_order: 70
title: マルチプロトコル API 仕様
description: 標準ライブラリ Ruby のみで OpenAPI 3.1 の Webhook とスキーマ、GraphQL SDL、AsyncAPI から静的参照ページを生成する手順です。
last_modified_at: 2026-12-24T13:59:07+00:00
---
# マルチプロトコル API 仕様

`modootoday-stubs` は OpenAPI 3.1、GraphQL SDL、AsyncAPI の定義を、Track A（クラシックな GitHub Pages）と Track B（GitHub Pages Actions）のどちらでもプラグインなしで使える決定論的な `md-components v1` Markdown ページへ変換します。

## 1. OpenAPI 3.1/3.2 の拡張

OpenAPI 生成（`modootoday-stubs . --openapi=SPEC`）は次に対応します。

- **ローカル `$ref` 展開**: 循環検出と深さ・ノード数上限のもとで `#/components/...` ポインターを展開します（外部 HTTP やファイルの `$ref` は取得しません）。
- **Webhook**: OpenAPI 3.2 `QUERY` を含む `webhooks:` 操作、パラメーター表、ペイロードスキーマツリー、明示または生成サンプルペイロード、ストリーミング `itemSchema` を出力します。Webhook 専用仕様では空の `## Endpoints` 表を省略します。
- **レスポンス例**: `example` / `examples` を JSON コードブロックとして出力します。
- **SDK スニペットと `openapi_try`**: `--samples` は URL・クエリ・ヘッダー・認証プレースホルダー、Python リテラル（`True`/`False`/`None`）、Ruby `QUERY` 用 `Net::HTTPGenericRequest`、実例ボディを生成します。`--try-it` は秘密情報なしの認証定義、`summary`、安全なヘッダー引数を追加し、編集可能な送信ボディ、応答コピー、cURL マスクを提供します。

## 2. OpenAPI 破壊的変更の差分比較

2 つの OpenAPI 3.x/3.2 仕様を CI で決定論的に比較できます。

```sh
modootoday-stubs . --openapi-diff=v1.yml:v2.yml
modootoday-stubs . --openapi-diff=v1.yml:v2.yml --json --check
modootoday-stubs . --openapi-diff=v1.yml:v2.yml --out=api-diff --write
```

リクエストは反変、レスポンス（および Webhook ペイロード）は共変ルールで比較し、削除されたエンドポイント、必須引数追加、型・format・enum・nullable の非互換変更、新たに必須となった認証を検出します。`--check` は破壊的変更やファイル差分がある場合に `1` で終了します。

## 3. GraphQL SDL と AsyncAPI

まずプレビューで確認し、書き込みや CI での差分チェックを行います。

```sh
modootoday-stubs . --spec=graphql:schema.graphql --out=docs/api/graphql
modootoday-stubs . --spec=graphql:schema.graphql --out=docs/api/graphql --write
modootoday-stubs . --spec=asyncapi:asyncapi.yaml --out=docs/api/events --write
modootoday-stubs . --spec=asyncapi:asyncapi.yaml --out=docs/api/events --check
```

| 仕様種別 | 入力形式 | 出力内容 |
| --- | --- | --- |
| `graphql` | `.graphql` / `.gql` SDL | `index.md`、`operations.md`、`types.md`（既定 `graphql-reference`） |
| `asyncapi` | AsyncAPI 2.x/3.x JSON または YAML | `index.md`、`channels.md`（既定 `asyncapi-reference`） |

どちらのジェネレーターも標準ライブラリ Ruby（`JSON.parse`、`YAML.safe_load_file`、線形走査）のみを使い、不正な仕様種別や安全でない `--out` パス（`\0`、`\`、先頭 `/`、`..`）を拒否し、生 HTML なしの `layout: doc` front matter を出力します。

詳細は [Docs MCP ブリッジ](mcp-bridge.ja.md)と [CLI リファレンス](../../reference/cli.ja.md) を参照してください。
