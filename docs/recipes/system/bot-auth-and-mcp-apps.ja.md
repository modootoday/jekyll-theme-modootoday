---
lang: ja
permalink: /ja/recipes/system/bot-auth-and-mcp-apps/
source_rev: sha256:5f8688a509f7
translation_of: true
nav_order: 130
title: Web Bot Auth、エッジヘッダー、MCP Apps
description: RFC 9421 の公開鍵専用 JWKS ディレクトリーを公開し、宣言型エッジ応答ヘッダーと任意の MCP Apps ui:// リソースを提供します。
last_modified_at: 2026-12-28T19:51:55+00:00
---
# Web Bot Auth、エッジヘッダー、MCP Apps

`v2.15.0` では、既定のビルド出力やクラシック GitHub Pages 互換性を壊さずに、2026 年の Web・エージェント標準向け拡張 3 種をオプトインで追加します。

## 1. Web Bot Auth 鍵ディレクトリー（`layout: bot-auth`）

`_config.yml` の `include:` に `.well-known` を追加し、`.well-known/http-message-signatures-directory` スタブを作成します。

```yaml
# _config.yml
include: [.well-known]
```

```yaml
# .well-known/http-message-signatures-directory
---
layout: bot-auth
keys:
  - kty: OKP
    crv: Ed25519
    x: "11qYAYKxCrfVS_7TyWQHOg7hcvPapiMlrwIaaPcHURo"
    kid: "bot-2026-01"
---
```

レイアウトは `jsonify` でエスケープした `{"keys": [...]}` を出力します。秘密鍵は絶対にコミットしないでください。`modootoday-check`（`WellKnown::BotAuth`）はスタブとビルド結果の双方を検証し、次の場合に即座にエラーで失敗します。

- `keys:` が存在しないか空である場合
- `kty` が `OKP`・`EC`・`RSA` 以外、または必須の公開フィールド（`n`/`e` または `crv`/`x`）が欠けている場合
- 秘密鍵メンバー（`d`、`p`、`q`、`dp`、`dq`、`qi`、`oth`）が 1 つでも含まれている場合
- `_config.yml` の `include:` に `.well-known` が含まれていない場合

## 2. 宣言型エッジ応答ヘッダー（`script/edge/headers.mjs`）

クラシック GitHub Pages はカスタム HTTP 応答ヘッダーを配信できません。`script/edge/worker-markdown.mjs`（`env.EDGE_HEADERS`）、`script/edge/deno-markdown.mjs`（`options.headers`）、`script/edge/vercel-markdown.mjs`（`options.headers`）にオプションを渡すか、`buildEdgeHeaders` / `applyEdgeHeaders` を直接呼び出します。

```js
import { applyEdgeHeaders } from "./script/edge/headers.mjs";

const edgeHeaders = {
  contentUsage: "train-ai=n, search=y",
  contentSignal: "ai-train=no, search=yes, ai-input=yes",
  speculationRules: '"/speculation-rules.json"',
  describedby: "/llms.txt",
  apiCatalog: "/.well-known/api-catalog",
  markdownAlt: "/guides/install/index.md",
};

const response = applyEdgeHeaders(upstreamResponse, edgeHeaders);
```

すべてのヘッダー名・値は CRLF と制御文字の検証（`assertSafeHeader`）を受け、`Link` の対象は同一オリジンの相対パス（`//` を除く）またはユーザー情報を含まない `http:`/`https:` URL である必要があります。

## 3. MCP Apps `ui://` メタデータ（`script/mcp/lib/apps.mjs`）

テーマの MCP ブリッジ（`script/mcp/lib/protocol.mjs`）で任意の対話型 UI リソースを公開するには、`/mcp-apps.json` または `/_data/mcp_apps.json` を配置します。

```json
{
  "apps": [
    {
      "uri": "ui://docs/search-widget",
      "name": "Search widget",
      "description": "Compact documentation search view.",
      "mimeType": "text/html; charset=utf-8",
      "tool": "search_docs",
      "html": "<section><p>Docs search UI</p></section>"
    }
  ]
}
```

有効なマニフェスト（最大 100 件）がある場合、次のように動作します。

- `server/discover` が `capabilities.ui: {}` を通知します。
- `resources/list` に検証済み `ui://` リソースが追加され、`resources/read` が内容を返します。
- `tools/list` で `tool` 名が一致するツールに `_meta.ui.resourceUri` が付与されます。

URI は `ui://` で始まり 256 文字以内で、制御文字・バックスラッシュ・空白・クエリ・フラグメント・`//`・`.`・`..` を含まない `[A-Za-z0-9._-]` のパスセグメントのみ許可されます。

関連ページ: [AI エージェントガイド](../../guides/agents.ja.md)、[公開 API](../../reference/api.ja.md)。
