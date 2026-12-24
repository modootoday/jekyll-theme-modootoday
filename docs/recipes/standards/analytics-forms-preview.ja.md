---
lang: ja
permalink: /ja/recipes/standards/analytics-forms-preview/
source_rev: sha256:50df30dc77fb
translation_of: true
nav_order: 60
title: 解析、フォーム、コードプレビュー
description: Cookie レス解析の正確な CSP ヘッダー設定、BYO 静的フォームの HTTPS 検証とレート制限、サンドボックス実行のコードプレビュー手順です。
last_modified_at: 2026-12-24T09:48:19+00:00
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
| `plausible` | `domain`（任意 `src`、外部 `https://` は `integrity` 必須） | `https://plausible.io`（または独自オリジン） | `https://plausible.io`（または独自オリジン） |
| `umami` | `website_id`、`src`（外部 `https://` は `integrity` 必須） | 独自オリジン | 独自オリジン |
| `cloudflare` | `token`（任意 `src`、外部 `https://` は `integrity` 必須） | `https://static.cloudflareinsights.com`（または独自オリジン） | `https://cloudflareinsights.com`（または独自オリジン） |

出力されるタグは常に `data-*` 属性のみを使った `<script defer>` です（インライン JavaScript なし）。外部 `https://` スクリプトは `crossorigin="anonymous"` を付与し SRI `integrity` を必須としますが、セルフホストの `/...` パスは `relative_url` を使い `crossorigin` を省きます。`modootoday-check` は不正なプロバイダー、`https://` 以外の `src`、必須キー欠落、外部スクリプトでの `integrity` 欠落を拒否します。

## 2. 静的フォームエンドポイントの衛生管理

`modootoday.subscribe.action`、`contact` の `form.action`、`c: subscribe` の `sections[].action` の URL は、認証情報（`user:pass@`）を含まない有効な `https://` ホストである必要があります。`modootoday-check` は `http://`、`javascript:`、`data:`、制御文字を拒否します。

BYO フォームバックエンドの推奨事項:

1. CORS の `Access-Control-Allow-Origin` を公開オリジンのみに限定してください。
2. サーバー側でレート制限、ペイロード上限、スパム対策を行ってください。
3. 個人情報を静的リポジトリ内のファイルに保存しないでください。

## 3. サンドボックス付きクリック実行コードプレビュー

`assets/js/modootoday/content/code-preview.js` は `[data-code-preview]` コンテナー（`data-title`、`data-label-run`、`data-label-close`、`data-code-preview-src`、または子要素の `<template data-code-preview-src>`、`[data-code-preview-source]`、`<pre><code>` を受け付け）で有効になります。読者が実行をクリックするまで `<iframe>` も通信も作りません。クリック時は `referrerPolicy="no-referrer"`、`srcdoc`、`<iframe sandbox="allow-scripts">`（`allow-same-origin` とは併用しない）で表示し、ホスト側の厳格な CSP と Trusted Types を維持します（強制時は `modootoday-preview` Trusted Types ポリシーを使用）。

閉じるボタンまたは `Escape` キーで iframe を破棄し、キーボードフォーカスを元に戻します。

詳細は [CSP](../csp.ja.md)と [設定](../../guides/configuration.ja.md) を参照してください。
