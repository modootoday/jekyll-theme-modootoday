---
lang: ja
permalink: /ja/recipes/standards/analytics-forms-preview/
source_rev: sha256:b7bd5704d933
translation_of: true
nav_order: 60
title: 解析、フォーム、コードプレビュー
description: Cookie レス解析の正確な CSP ヘッダー設定、BYO 静的フォームの HTTPS 検証とレート制限、サンドボックス実行のコードプレビュー手順です。
last_modified_at: 2026-12-24T09:37:31+00:00
---
# 解析、フォーム、コードプレビュー

3 つの機能はいずれも既定で無効であり、初回読み込み時に Cookie・追跡スクリプト・iframe を一切生成しません。

## 1. 任意の Cookie レス解析

`_config.yml` の `modootoday.analytics` に `plausible`、`umami`、`cloudflare` のいずれかを指定します。

```yaml
modootoday:
  analytics:
    provider: plausible          # plausible | umami | cloudflare
    domain: example.org          # plausible
    src: "https://analytics.example.org/js/script.js"
    integrity: "sha384-..."      # 厳格な SRI 規則では必須
```

プロバイダー別の必須キーと正確な CSP 許可設定:

| プロバイダー | 必須キー | `script-src` | `connect-src` |
| --- | --- | --- | --- |
| `plausible` | `domain`（任意 `src`、`integrity`） | `https://plausible.io`（または独自オリジン） | `https://plausible.io`（または独自オリジン） |
| `umami` | `website_id`、`src`（任意 `integrity`） | 独自オリジン | 独自オリジン |
| `cloudflare` | `token`（任意 `src`、`integrity`） | `https://static.cloudflareinsights.com`（または独自オリジン） | `https://cloudflareinsights.com`（または独自オリジン） |

出力されるタグは常に `data-*` 属性のみを使った `<script defer crossorigin="anonymous">` です（インライン JavaScript なし）。`modootoday-check` は不正なプロバイダー、`https://` 以外の `src`、必須キー欠落、厳格規則での `integrity` 欠落を拒否します。

## 2. 静的フォームエンドポイントの衛生管理

`c: subscribe` と `contact` フォームの `action:` URL は、認証情報（`user:pass@`）を含まない有効な `https://` ホストである必要があります。`modootoday-check` は `http://`、`javascript:`、`data:`、制御文字を拒否します。

BYO フォームバックエンドの推奨事項:

1. CORS の `Access-Control-Allow-Origin` を公開オリジンのみに限定してください。
2. サーバー側でレート制限、ペイロード上限、スパム対策を行ってください。
3. 個人情報を静的リポジトリ内のファイルに保存しないでください。

## 3. サンドボックス付きクリック実行コードプレビュー

`assets/js/modootoday/content/code-preview.js` は読者が実行をクリックするまで `<iframe>` も通信も作りません。クリック時は `srcdoc` と `<iframe sandbox="allow-scripts">`（`allow-same-origin` とは併用しない）で表示し、ホスト側の厳格な CSP と Trusted Types を維持します。

閉じるボタンは iframe を破棄し、キーボードフォーカスを元に戻します。

詳細は [CSP](../csp.ja.md)と [設定](../../guides/configuration.ja.md) を参照してください。
