---
lang: ja
permalink: /ja/recipes/system/edge-ai-analytics/
translation_of: true
source_rev: sha256:53306a36143d
nav_order: 150
title: エッジ AI・MCP・ゼロ件検索アナリティクス
description: Cookie・IP ログ・個人情報を使わず、Cloudflare エッジで AI クローラー、MCP、Markdown 版、ゼロ件検索の指標を安全に収集・集計します。
last_modified_at: 2027-01-01T09:23:50+00:00
---
# エッジ AI・MCP・ゼロ件検索アナリティクス

`Accept: text/markdown` ネゴシエーションや MCP エンドポイントを提供する静的サイトでは、追跡スクリプト・Cookie・個人情報ログを増やさずに需要を把握したい場面があります。`script/edge/analytics.mjs` と `script/edge/worker-analytics.mjs` は、`modootoday.edge-analytics.v1` JSON スナップショットを出力する任意のゼロ依存 Cloudflare Worker 収集テンプレートです。

## 既存エッジワーカーをラップする

`wrapFetch` で `worker-markdown.mjs` や任意の fetch ハンドラーを包むと、上流の HTML/Markdown 応答を変更せずに通過させます。

```js
import markdownWorker from "./script/edge/worker-markdown.mjs";
import { wrapFetch } from "./script/edge/worker-analytics.mjs";

export default {
  fetch: wrapFetch(markdownWorker),
};
```

`env.ANALYTICS_KV` と `env.ANALYTICS` のどちらも未設定の場合、ヘッダー追加や処理負荷なしで上流応答をそのまま返します。

## バインディングと環境変数

| バインディング / 変数 | 用途 |
| --- | --- |
| `ANALYTICS_KV` | 集計済み `modootoday.edge-analytics.v1` JSON スナップショットを保存する任意の Cloudflare KV 名前空間 |
| `ANALYTICS` | 任意のカスタムシンク（`recordEvent`/`getReport`）または Workers Analytics Engine バインディング（`writeDataPoint`） |
| `ANALYTICS_KEY` | 任意の KV キー名（既定値 `edge-analytics:v1`） |
| `ALLOWED_ORIGIN` | 任意のカンマ区切り CORS 許可オリジン一覧。未設定・制限時はワイルドカード `*` を返しません |
| `REPORT_TOKEN` | `GET /_analytics/report.json` に必要な Bearer トークン。未設定時は無効（`403`） |

## エンドポイント

### `POST /_analytics/search-zero`

検索結果がゼロ件だった語を `{ "query": "検索語" }` として記録します。

- 本文サイズは `1024` バイトに制限します（`Content-Length` とストリーム長の両方を検査し、超過時は `413`）。
- 保存前に制御文字、メールアドレス、`Bearer` 文字列、認証情報・クエリ文字列付き URL、主要な API トークン形式（`sk-`, `ghp_`, `AKIA`, JWT）を除去します。
- クエリはトリム・連続空白の圧縮後に `80` 文字へ切り詰めます。
- 応答には常に `Cache-Control: no-store` と `X-Content-Type-Options: nosniff` を設定し、`Set-Cookie` は発行しません。

テーマの検索 UI（ヘッダー・検索ページ・コマンドパレット）をこのエンドポイントへ接続するには次を追加します。

```yaml
modootoday:
  search:
    zero_endpoint: /_analytics/search-zero
```

### `GET /_analytics/report.json`

定数時間 Bearer トークン比較で保護された現在の `modootoday.edge-analytics.v1` スナップショットを返します。

- `REPORT_TOKEN` 未設定時は `403` を返します。
- `Authorization` ヘッダーがない場合は `WWW-Authenticate: Bearer` とともに `401` を返します。
- トークン不一致時は値を記録・返却せず `403` を返します。
- 正常応答は `Cache-Control: no-store` で、`Set-Cookie` なしで `200` を返します。

## プライバシー保証

`recordEvent` は IP アドレス、生の `User-Agent`、Cookie、認証ヘッダー、クエリ文字列を一切保存しません。リクエストはエージェント分類（`mcp-client`, `ai-assistant`, `ai-crawler`, `search-bot`, `cli-agent`, `browser`, `other`）、エッジ面（`mcp`, `llms`, `md-twin`, `skill`, `search-zero`, `api-catalog`, `agent-card`, `other`）、ステータス帯（`2xx`–`5xx`, `other`）のみで集計されます。

取得した JSON はローカルの [エッジアナリティクスレポートビューア](../../guides/tools/edge-analytics.md) でオフライン表示し、CSV / Markdown 形式で出力できます。
