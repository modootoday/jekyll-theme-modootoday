---
lang: ja
permalink: /ja/recipes/standards/mcp-bridge/
source_rev: sha256:313bb3e281cc
translation_of: true
nav_order: 30
title: Docs MCP ブリッジ
description: 静的 llms.txt と検索シャードを使い、ローカル stdio JSON-RPC やステートレス Cloudflare Worker からコーディングエージェントへ文書を配信します。
last_modified_at: 2026-12-24T13:59:07+00:00
---
# Docs MCP ブリッジ

静的な GitHub Pages サイトには常駐サーバーがありませんが、コーディングエージェントは MCP（Model Context Protocol）エンドポイントを求めます。依存ゼロの stdio サーバーまたはステートレスなエッジブリッジから、ビルド済みの `llms.txt`、Markdown 版、Search v2 JSON シャードをそのまま再利用できます。

## 1. ローカル stdio サーバー

`_site` のビルド後に依存ゼロの Node サーバー（`script/mcp/docs-mcp.mjs`）を実行します。

```sh
node script/mcp/docs-mcp.mjs --site _site
```

`package.json` の追加依存なしで stdio JSON-RPC 2.0（`initialize`、`tools/list`、`tools/call`）を処理し、`--site` 外へのパスアクセスを拒否します。

- `search_docs`: `/search.json` と `/<lang>/search.json` をキーワード検索し、URL・タイトル・スニペットを返します。
- `list_pages`: 言語または URL プレフィックスでインデックス済みページを一覧します。
- `get_page`: バイト上限内で該当の Markdown 版または抜粋を安全に読み込みます。

## 2. デプロイ可能な Cloudflare Worker `/mcp` ブリッジ

リモートエージェントには、同梱の依存ゼロ Worker テンプレート `script/mcp/worker-mcp.mjs` と `script/mcp/wrangler.toml.example` をコピーしてデプロイできます。

```sh
cp script/mcp/worker-mcp.mjs worker-mcp.mjs
cp script/mcp/wrangler.toml.example wrangler.toml
# wrangler.toml に SITE_ORIGIN（および任意の ALLOWED_ORIGINS）を設定
npx wrangler deploy
```

`worker-mcp.mjs` が標準で提供する機能:

- **`POST /mcp` Streamable HTTP MCP（`2025-03-26`）**: 公開済みの `llms.txt`、Search v2 JSON シャード、Markdown 版を使って JSON-RPC 2.0 `initialize`、`notifications/initialized`、`tools/list`、`tools/call`（`search_docs`、`list_pages`、`get_page`）を処理します。
- **リクエスト保護**: 許可 HTTP メソッド制限（`POST`/`OPTIONS` 以外は `405`）、`POST` に対する `ALLOWED_ORIGINS` 許可リスト（`403`）、`Content-Type: application/json`（`415`）、`16 KiB` 本文上限（`413`）、`..`・`%2e%2e`・`\`・`\0`・`//` を拒否する同一オリジンパス検証。
- **Markdown ネゴシエーション**: `/mcp` 以外の `GET`/`HEAD` リクエストが `Accept: text/markdown` を送ると、対応する `.md` 版を `Content-Type: text/markdown; charset=utf-8`、`Vary: Accept`、RFC 8288 `Link` ヘッダー（`rel="alternate"` と `/llms.txt` への `rel="describedby"`）付きで返します。
- **フェイルクローズ**: スタックトレースやオリジン内部情報を漏らさず、安全なエラーだけを返します。

## 3. 互換性

- クラシックな GitHub Pages（`remote_theme`）と Jekyll 4（`actions`）のどちらでもそのまま動作します。
- ドキュメントサイト自体は厳格な CSP と依存ゼロを保ちます。

詳細は [AI エージェント](../../guides/agents.ja.md)と [検索](../search.ja.md) を参照してください。
