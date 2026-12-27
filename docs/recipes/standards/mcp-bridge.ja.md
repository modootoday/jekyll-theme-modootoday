---
lang: ja
permalink: /ja/recipes/standards/mcp-bridge/
source_rev: sha256:16d75beb1eb8
translation_of: true
nav_order: 30
title: Docs MCP ブリッジ
description: 静的 llms.txt と検索シャードを使い、ローカル stdio JSON-RPC やステートレス Cloudflare Worker からコーディングエージェントへ文書を配信します。
last_modified_at: 2026-12-27T07:53:57+00:00
---
# Docs MCP ブリッジ

静的な GitHub Pages サイトには常駐サーバーがありませんが、コーディングエージェントは MCP（Model Context Protocol）エンドポイントを求めます。依存ゼロの stdio サーバーまたはステートレスなエッジブリッジから、ビルド済みの `llms.txt`、Markdown 版、Search v2 JSON シャードをそのまま再利用できます。

## 1. ローカル stdio サーバー

`_site` のビルド後に依存ゼロの Node サーバー（`script/mcp/docs-mcp.mjs`）を実行します。

```sh
node script/mcp/docs-mcp.mjs --site _site
```

`package.json` の追加依存なしで stdio JSON-RPC 2.0（`initialize`、`tools/list`、`tools/call`、`resources/list`、`resources/read`、`prompts/list`、`prompts/get`）と UTF-8 バイト境界の切り詰めを処理し、`--site` 外へのパスアクセスを拒否します。

- ツール: `search_docs`（`/search.json`・`/<lang>/search.json` のキーワード検索）、`list_pages`（言語・プレフィックス指定一覧）、`get_page`（Markdown 版・抜粋）、`get_outline`（見出し構成）、`search_by_tag`（タグ検索）、`get_api_endpoint`（API 参照取得）。
- リソースとプロンプト: 同一オリジン制限・バイト上限付きの読み取り専用 `resources/*`（`llms.txt`、`llms-full.txt`、Markdown 版）、MCP Skills（`script/mcp/lib/skills.mjs` が厳密なパス隔離・UTF-8 バイト上限で `.well-known/agent-skills/index.json` と任意の `SKILL.md` を読む `skills/list`・`skill://<name>`）、検証済み文字列引数を使う決定論的 `prompts/*` テンプレート。

## 2. デプロイ可能なエッジ `/mcp` ブリッジとアダプター

同梱の依存ゼロ Cloudflare Worker テンプレート `script/mcp/worker-mcp.mjs` と `script/mcp/wrangler.toml.example` をコピーしてデプロイできます（共通プロトコルヘルパーは `script/mcp/lib/`）。

```sh
cp script/mcp/worker-mcp.mjs worker-mcp.mjs
cp script/mcp/wrangler.toml.example wrangler.toml
# wrangler.toml に SITE_ORIGIN（および任意の ALLOWED_ORIGINS）を設定
npx wrangler deploy
```

同じ Streamable HTTP ハンドラーとリクエスト保護を再利用する薄いアダプターとして、Deno Deploy（`script/mcp/deno-mcp.mjs`）と Vercel Edge（`script/mcp/vercel-mcp.mjs`）も同梱しています。

共通エッジハンドラーが標準で提供する機能:

- **`POST /mcp` Streamable HTTP MCP（`2026-07-28`、`2025-03-26` フォールバック）**: `server/discover` 機能発見と `MCP-Protocol-Version` ヘッダーネゴシエーション（ステートレス要求は事前の `initialize` 不要）を備えたステートレスコアで、公開済みの `llms.txt`、Search v2 JSON シャード、Markdown 版、`.well-known/agent-skills/index.json` を使って JSON-RPC 2.0 `initialize`、`notifications/initialized`、`tools/list`、`tools/call`（`search_docs`、`list_pages`、`get_page`、`get_outline`、`search_by_tag`、`get_api_endpoint`）、`resources/list`、`resources/read`（`skill://<name>` を含む）、SEP-2640 `skills/list`・`skills/get`（`params: { name }`、`isValidSkillName` で検証）、`prompts/list`、`prompts/get` を処理します。
- **UTF-8 安全な切り詰め**: UTF-8 `TextDecoder` でデコードし、マルチバイトの日本語・韓国語・絵文字を分割せずに UTF-8 バイト境界（`<= MAX_PAGE_BYTES`）で切り詰めます。
- **リクエスト保護**: 許可 HTTP メソッド制限（`POST`/`OPTIONS` 以外は `405`）、`POST` に対する `ALLOWED_ORIGINS` 許可リスト（`403`、不許可オリジンを返さない）、`Content-Type: application/json`（`415`）、`16 KiB` 本文上限（`413`）、`..`・`%2e%2e`・`\`・`\0`・`//` を拒否する同一オリジンパス検証。
- **Markdown ネゴシエーション**: `/mcp` 以外の `GET`/`HEAD` リクエストが `Accept: text/markdown` を送ると、対応する `.md` 版を `Content-Type: text/markdown; charset=utf-8`、`Vary: Accept`、RFC 8288 `Link` ヘッダー（`rel="alternate"` と `/llms.txt` への `rel="describedby"`）付きで返します。
- **フェイルクローズ**: スタックトレースやオリジン内部情報を漏らさず、安全なエラーだけを返します。

## 3. 宣言型 WebMCP フォーム

`modootoday.webmcp: true` を設定すると、二重バインディング（`document.modelContext ?? navigator.modelContext` と任意の `waitForToolsUntil`、`search.js` 遅延 import ガード拡張）で `search_site` を登録し、ヘッダー検索（`search_site`）に加えて任意の宣言型 `toolname`・`tooldescription` 属性が出力されます。

- リストフィルター（`src/components/data/filter/template.html`）: `filter_items`。
- 購読フォーム（`src/components/showcase/subscribe/template.html`）: `subscribe_updates`。
- API プレイグラウンドフォーム: `api_request`。

`modootoday.webmcp` が未設定または `false` の場合、これらの属性は出力されません。

## 4. 互換性

- クラシックな GitHub Pages（`remote_theme`）と Jekyll 4（`actions`）のどちらでもそのまま動作します。
- ドキュメントサイト自体は厳格な CSP と依存ゼロを保ちます。

詳細は [AI エージェント](../../guides/agents.ja.md)と [検索](../search.ja.md) を参照してください。
