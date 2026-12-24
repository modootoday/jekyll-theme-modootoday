---
lang: ja
permalink: /ja/recipes/standards/
source_rev: sha256:8fc403b3c426
translation_of: true
nav_order: 40
title: 標準と来歴証明
description: 静的 GitHub Pages の出力を補う AIPREF Content-Usage のエッジヘッダー例と、外部 GitHub Actions による C2PA 来歴証明の手順です。
last_modified_at: 2026-12-24T09:03:08+00:00
---
# 標準と来歴証明

これらのレシピでは、静的 GitHub Pages の出力に任意のリバースプロキシヘッダーや外部ビルド時の署名手順を組み合わせる方法を説明します。

<!-- spec:docs-index:begin -->
- [エッジヘッダーと AIPREF](edge-headers.ja.md) — 静的 GitHub Pages サイトの CDN やリバースプロキシで layout robots の AIPREF 設定と揃えた HTTP Content-Usage ヘッダーを返す手順です。
- [C2PA コンテンツ資格情報](c2pa.ja.md) — Ruby の依存関係を増やさず、外部 GitHub Actions ワークフローで静的メディアの C2PA コンテンツ資格情報を署名・検証する手順です。
- [Docs MCP ブリッジ](mcp-bridge.ja.md) — 静的 llms.txt と検索シャードを使い、ローカル stdio JSON-RPC やステートレス Cloudflare Worker からコーディングエージェントへ文書を配信します。
- [Sveltia CMS セットアップ](sveltia-cms.ja.md) — Jekyll のコレクション、言語、front matter 契約から決定論的な Sveltia CMS 静的設定と HTML 入口ページを生成します。
<!-- spec:docs-index:end -->
