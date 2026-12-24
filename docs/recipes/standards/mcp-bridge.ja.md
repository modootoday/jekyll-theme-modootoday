---
lang: ja
permalink: /ja/recipes/standards/mcp-bridge/
source_rev: sha256:9fdaaf14c4f1
translation_of: true
nav_order: 30
title: Docs MCP ブリッジ
description: 静的 llms.txt と検索シャードを使い、ローカル stdio JSON-RPC やステートレス Cloudflare Worker からコーディングエージェントへ文書を配信します。
last_modified_at: 2026-12-24T08:51:46+00:00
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

## 2. ステートレス Cloudflare Worker `/mcp` ブリッジ

リモートエージェントには、公開済み GitHub Pages の静的ファイルを取得して `POST /mcp` に応答する薄い Worker を配置できます。

```js
export default {
  async fetch(request, env) {
    if (request.method !== "POST" || new URL(request.url).pathname !== "/mcp") {
      return new Response("Not Found", { status: 404 });
    }
    const { id, method, params } = await request.json();
    const base = env.DOCS_ORIGIN.replace(/\/$/, "");
    if (method === "initialize") {
      return Response.json({
        jsonrpc: "2.0", id,
        result: { protocolVersion: "2025-03-26", capabilities: { tools: {} }, serverInfo: { name: "docs-mcp", version: "1.0.0" } }
      });
    }
    if (method === "tools/list") {
      return Response.json({
        jsonrpc: "2.0", id,
        result: {
          tools: [
            { name: "search_docs", description: "Search docs shards", inputSchema: { type: "object", properties: { query: { type: "string" }, lang: { type: "string" } }, required: ["query"] } },
            { name: "get_page", description: "Fetch Markdown twin", inputSchema: { type: "object", properties: { path: { type: "string" } }, required: ["path"] } }
          ]
        }
      });
    }
    if (method === "tools/call" && params?.name === "search_docs") {
      const lang = /^[a-z]{2}(-[A-Z]{2})?$/.test(params.arguments?.lang || "") ? `${params.arguments.lang}/` : "";
      const shard = await (await fetch(`${base}/${lang}search.json`)).json();
      const q = String(params.arguments?.query || "").toLowerCase();
      const hits = shard.filter((e) => `${e.title} ${e.text || ""}`.toLowerCase().includes(q)).slice(0, 8);
      return Response.json({ jsonrpc: "2.0", id, result: { content: [{ type: "text", text: JSON.stringify(hits) }] } });
    }
    return Response.json({ jsonrpc: "2.0", id, error: { code: -32601, message: "Method not found" } }, { status: 400 });
  }
};
```

Markdown 版を取得する前に `params.arguments.path` が許可された相対パスか検証し、バイト上限とエッジキャッシュを適用してください。

## 3. 互換性

- クラシックな GitHub Pages（`remote_theme`）と Jekyll 4（`actions`）のどちらでもそのまま動作します。
- ドキュメントサイト自体は厳格な CSP と依存ゼロを保ちます。

詳細は [AI エージェント](../../guides/agents.ja.md)と [検索](../search.ja.md) を参照してください。
