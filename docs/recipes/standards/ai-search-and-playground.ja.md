---
lang: ja
permalink: /ja/recipes/standards/ai-search-and-playground/
source_rev: sha256:9ea4c58569d3
translation_of: true
nav_order: 90
title: AI 検索と API プレイグラウンド
description: ビルド時検索チャンクを使う任意の BYO Ask-AI ファサード設定と、セッション限定認証の API プレイグラウンド v2 利用手順です。
last_modified_at: 2026-12-26T08:41:38+00:00
---
# AI 検索と API プレイグラウンド

どちらの機能も既定で無効であり、読者が質問やリクエストを送信するまで実行時バイト・Cookie・追跡スクリプト・外部通信を一切発生させません。

## 1. 任意の BYO Ask-AI ファサード

有料 AI サービスやベンダーキーを同梱せず、独自の HTTPS バックエンドへ質問応答 UI を接続できます。

```yaml
modootoday:
  ai_search:
    endpoint: "https://ai.example.org/ask"
    max_chunks: 6
    model: "your-model-name"
```

- `modootoday-check` が `modootoday.ai_search` を検証します（既定オフ。認証情報や制御文字を含まない有効な `https://` の `endpoint` が必須、`max_chunks`・`model` を検証）。
- `_layouts/search-chunks.html` は安全な Liquid エスケープのみで決定論的なビルド時 JSON チャンク索引（`title`、`url`、`heading`、`snippet`、`lang`）を生成します（JavaScript なし）。
- `assets/js/modootoday/ai/ask.js` は送信時のみ通信し、引用 URL（同一オリジンまたは `https://` のみ）を検証し、DOM テキストノードのみで描画するため（`innerHTML` なし）厳格な CSP と Trusted Types を守ります。`connect-src` には `endpoint` のオリジンのみを追加してください。

## 2. API プレイグラウンド v2

`assets/js/modootoday/api/` の対話型 API モジュールが OpenAPI・GraphQL 参照ページを拡張します。

- **折りたたみ可能な JSON ツリー表示**: `innerHTML` なしの DOM 専用描画でステータス・ヘッダー・応答時間を表示し、厳格な HTTPS とストリーミング上限を適用します。
- **セッション限定認証**: 任意の Bearer・API-Key 資格情報はメモリまたは `sessionStorage` のみに保持し、切り替え・アンロード時に消去します（`localStorage` 不使用）。
- **サンプル言語の拡張**: `lib/modootoday/stubs/openapi/` が cURL・JavaScript・Python に加えて **Go**、**Ruby**、**HTTPie** の `c: tabs` サンプルを生成します。
- **GraphQL クエリ実行**: `assets/js/modootoday/api/graphql-try.js` が HTTPS 専用の `POST` JSON（`query` と `variables`）をバイト上限付きで送信し、DOM 専用 JSON ツリー表示を再利用します。

詳細は [CSP](../csp.ja.md)、[設定](../../guides/configuration.ja.md)、[マルチプロトコル API 仕様](api-specs.ja.md) を参照してください。
