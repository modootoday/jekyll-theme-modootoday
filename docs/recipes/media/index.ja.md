---
lang: ja
permalink: /ja/recipes/media/
source_rev: sha256:b942b1e93d12
translation_of: true
nav_order: 45
title: メディアと OpenAPI ワークフロー
description: 純粋な Liquid ビルドに依存関係を増やさず、レスポンシブ AVIF/WebP 画像、決定論的な OG カード、複数リポジトリ静的文書を作るレシピです。
last_modified_at: 2026-12-23T22:27:27+00:00
---
# メディアと OpenAPI ワークフロー

これらのレシピは純粋な Liquid ランタイムの外で実行し、クラシックな GitHub Pages ビルドをプラグインなし・決定論的に保ちます。

<!-- spec:docs-index:begin -->
- [レスポンシブ画像と OG カード](media-og.ja.md) — Ruby の実行時依存関係なしで、ビルド時に AVIF/WebP バリアントと決定論的な OpenGraph カードを生成します。
- [複数リポジトリの静的文書公開](multi-repo.ja.md) — 複数リポジトリの OpenAPI リファレンス、変更履歴フィード、バックリンクを 1つの静的サイトへ集約してビルドします。
<!-- spec:docs-index:end -->
