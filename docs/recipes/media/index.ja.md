---
lang: ja
permalink: /ja/recipes/media/
source_rev: sha256:b942b1e93d12
translation_of: true
nav_order: 45
title: メディアと OpenAPI ワークフロー
description: 純粋な Liquid ビルドに依存関係を増やさず、レスポンシブ AVIF/WebP 画像、決定論的な OG カード、複数リポジトリ静的文書を作るレシピです。
last_modified_at: 2026-12-25T03:15:00+00:00
---
# メディアと OpenAPI ワークフロー

これらのレシピは純粋な Liquid ランタイムの外で実行し、クラシックな GitHub Pages ビルドをプラグインなし・決定論的に保ちます。

<!-- spec:docs-index:begin -->
- [レスポンシブ画像と OG カード](media-og.ja.md) — Ruby 外の任意スクリプトで AVIF/WebP srcset バリアントと決定論的な 1200x630 OpenGraph カードをビルド時に生成するレシピです。
- [複数リポジトリの静的文書公開](multi-repo.ja.md) — OpenAPI リファレンス、変更履歴 Atom フィード、ビルド時バックリンクを 1つの静的 GitHub Pages ビルドにまとめる手順です。
- [学術出版とノートブック](academic-publishing.ja.md) — BibTeX・CSL-JSON の参考文献と Jupyter ノートブックを print paper モードや静的 MathML 互換の静的ページへ変換する手順です。
- [IndieWeb・スライド・対話型チャート](indieweb-slides-and-charts.ja.md) — 任意の Fediverse・Webmention タグ設定、layout slides による Markdown スライド作成、SVG チャートツールチップと 30 ロケールの手順です。
<!-- spec:docs-index:end -->
