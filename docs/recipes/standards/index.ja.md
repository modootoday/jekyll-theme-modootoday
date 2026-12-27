---
lang: ja
permalink: /ja/recipes/standards/
source_rev: sha256:8fc403b3c426
translation_of: true
nav_order: 40
title: 標準と来歴証明
description: 静的 GitHub Pages の出力を補う AIPREF Content-Usage のエッジヘッダー例と、外部 GitHub Actions による C2PA 来歴証明の手順です。
last_modified_at: 2026-12-27T20:50:31+00:00
---
# 標準と来歴証明

これらのレシピでは、静的 GitHub Pages の出力に任意のリバースプロキシヘッダーや外部ビルド時の署名手順を組み合わせる方法を説明します。

<!-- spec:docs-index:begin -->
- [エッジヘッダーと AIPREF](edge-headers.ja.md) — 静的 GitHub Pages サイトの CDN やリバースプロキシで layout robots の AIPREF 設定と揃えた HTTP Content-Usage ヘッダーを返す手順です。
- [C2PA コンテンツ資格情報](c2pa.ja.md) — Ruby の依存関係を増やさず、外部 GitHub Actions ワークフローで静的メディアの C2PA コンテンツ資格情報を署名・検証する手順です。
- [Docs MCP ブリッジ](mcp-bridge.ja.md) — 静的 llms.txt と検索シャードを使い、ローカル stdio JSON-RPC やステートレス Cloudflare Worker からコーディングエージェントへ文書を配信します。
- [Sveltia CMS セットアップ](sveltia-cms.ja.md) — Jekyll のコレクション、言語、front matter 契約から決定論的な Sveltia CMS 静的設定と HTML 入口ページを生成します。
- [Pagefind とアセットハッシュ](pagefind-and-hashing.ja.md) — 大規模な Track B サイトで任意の Pagefind 検索を有効にし、コロケーション配置のコンポーネントと CSS ハッシュを運用する手順です。
- [解析、フォーム、コードプレビュー](analytics-forms-preview.ja.md) — Cookie レス解析の正確な CSP ヘッダー設定、BYO 静的フォームの HTTPS 検証とレート制限、サンドボックス実行のコードプレビュー手順です。
- [マルチプロトコル API 仕様](api-specs.ja.md) — 標準ライブラリ Ruby のみで OpenAPI 3.1 の Webhook とスキーマ、GraphQL SDL、AsyncAPI から静的参照ページを生成する手順です。
- [監査レポートと翻訳ラグ追跡](audit-and-localization.ja.md) — 決定論的な AEO 監査レポート生成、SSRF 保護付きの任意の外部 HTTP リンク検査、BYOK・Sveltia 連携の翻訳ラグ出力手順です。
- [AI 検索と API プレイグラウンド](ai-search-and-playground.ja.md) — ビルド時検索チャンクを使う任意の BYO Ask-AI ファサード設定と、セッション限定認証の API プレイグラウンド v2 利用手順です。
- [スキーマ、開発オーバーレイ、フェデレーション](authoring-dx-and-federation.ja.md) — JSON Schema 2020-12 による設定検証、ループバック開発オーバーレイ、複数リポジトリーの文書統合、バージョン別スナップショット手順です。
- [印刷・学術変換・規模ベンチマーク](print-academic-and-scale.ja.md) — 製本余白と 2 段組み論文、標準ライブラリ SVG QR コード、Marimo ノートブック、APA/IEEE 引用、1,000 ページ規模計測の手順です。
- [短縮リンクとメンテナンスワークフロー](maintenance-workflow.ja.md) — --shortlinks で決定論的な /s/<id>/ 静的リダイレクトスタブを生成し、画像寸法・更新日時・AAA 品質の差分を週次ワークフローで検査します。
<!-- spec:docs-index:end -->
