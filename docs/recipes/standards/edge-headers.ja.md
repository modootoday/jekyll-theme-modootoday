---
lang: ja
permalink: /ja/recipes/standards/edge-headers/
source_rev: sha256:e2d57b5b4c91
translation_of: true
nav_order: 10
title: エッジヘッダーと AIPREF
description: 静的 GitHub Pages サイトの CDN やリバースプロキシで layout robots の AIPREF 設定と揃えた HTTP Content-Usage ヘッダーを返す手順です。
last_modified_at: 2026-12-26T08:41:38+00:00
---
# エッジヘッダーと AIPREF

素の GitHub Pages では応答ヘッダーを自由に変更できません。CDN やリバースプロキシを前段に置く場合は、`layout: robots` の設定（`adr:modootoday/20261219144502`）と同じ値を HTTP `Content-Usage` ヘッダー（IETF AIPREF ドラフト）でも配信します。

## 1. 静的 `robots.txt` を正とする

HTTP ヘッダーを読まないクローラーにも同じ方針が届くよう、`robots.txt` に `layout: robots` を設定します。

```yaml
---
layout: robots
permalink: /robots.txt
usage_ai_training: "n"
content_usage: "train-ai=n, ai-use=n, search=y"
---
```

## 2. エッジで `Content-Usage` を返す

HTML と Markdown 版の応答に同じ方針文字列を付与します。

```text
Content-Usage: train-ai=n, ai-use=n, search=y
```

`_headers` ファイル例（対応するエッジホスト向け）:

```text
/*
  Content-Usage: train-ai=n, ai-use=n, search=y
  Vary: Accept
```

Nginx の例:

```nginx
add_header Content-Usage "train-ai=n, ai-use=n, search=y" always;
add_header Vary "Accept" always;
```

## 3. 整合性の確認

1. `curl -sI https://example.org/docs/` と `/robots.txt` を比べ、`Content-Usage` と `usage_ai_training` が矛盾しないことを確認します。
2. コンテンツネゴシエーションで Markdown 版も返す場合は `Vary: Accept` を維持します。
3. `Speculation-Rules: "/speculation-rules.json"` はそのパスにスタブが配置されている場合のみ付与します。

## 4. デプロイ可能な Markdown ネゴシエーション

依存ゼロのモジュール `script/edge/markdown-negotiate.mjs`（`estimateMarkdownTokens`、`parseAccept`、`prefersMarkdown`、`mapMarkdownCandidates`、`negotiateMarkdown`）と各ランタイム向けアダプターを利用できます。

- Cloudflare Workers: `script/edge/worker-markdown.mjs`
- Vercel Edge: `script/edge/vercel-markdown.mjs`
- Deno Deploy: `script/edge/deno-markdown.mjs`

動作:

- `Accept` の q 値を解析し、`text/markdown` が明示的に `q > 0` で指定され `text/html` より優先される場合のみ応答します。
- URL 正規化前にパストラバーサル（`..`、`.`、`\`、`\0`、`//`）を拒否し、`GET`/`HEAD` 以外は素通しします。
- 事前ビルド済みの Markdown 版（`/path/index.md` または `/path.md`）を `Content-Type: text/markdown; charset=utf-8`、`Vary: Accept`、`x-markdown-tokens`、任意の `Content-Usage` および `Content-Signal`（`layout: robots` の `content_signal: {ai_train, search, ai_input}` を反映）、RFC 8288 `Link: <path>; rel="alternate"; type="text/html"` 付きで返します。HTML フォールバックにも `Vary: Accept` を維持し、`HEAD` 応答に `x-markdown-tokens` を含めます。W3C TDMRep 予約メタデータには `layout: tdmrep`（`/.well-known/tdmrep.json`）を併用してください。

詳細は [AI エージェント](../../guides/agents.ja.md#エッジのコンテンツネゴシエーション)と [CSP](../csp.ja.md) を参照してください。
