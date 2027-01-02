---
lang: ja
permalink: /ja/guides/upgrade/
translation_of: true
source_rev: sha256:d61bea12cd55
nav_order: 30
title: 移行とアップグレード
description: 別の Jekyll テーマからサイトを移す方法、既存のプロジェクトにテーマを導入する方法、バージョン間でアップグレードするときに変える点を順に説明します。
sections:
  - from-another-theme
  - adopting
  - markdown-twins
  - from-jekyll-seo-tag
  - upgrading
  - {name: release-history, c: details}
last_modified_at: 2027-01-02T06:11:34+00:00
---
# 移行とアップグレード

## 別のテーマから

1. `theme:` または `remote_theme:` をこのテーマに置き換え（[インストール](install.ja.md)を参照）、バージョンを固定します。
2. `_config.yml` で `layout: doc` を既定にするか、独自のレイアウトを残して必要な部分だけ include します。
3. 本文はそのまま保てます。GitHub アラート・表・コードブロックはそのまま動き、移植できない HTML・Liquid は `modootoday-check` が報告します。
4. 色とフォントは CSS セレクターの上書きではなく `modootoday.tokens` に移します。
5. `jekyll build` と `modootoday-check SRC _site` を実行して指摘を直します。

`jekyll new`（minima）のサイトでは、`gem "minima"` を `gem "jekyll-theme-modootoday"` に変えて `bundle install` を実行し、[インストール](install.ja.md)の `sass: silence_deprecations` を追加してください。GitHub Pages では代わりに `remote_theme` の 2 行を使います。

`layout: page` は `doc` の別名で、ホームには記事一覧、最上位のタイトル付きページはヘッダーに並びます。`modootoday-check` の対象にするため `.markdown` ファイルは `.md` に改名してください。

よくある対応: just-the-docs `layout: default` → `layout: doc`、`include note.html` → `> [!NOTE]`、HTML バッジ → `` `status:available` `` コードスパン。

## 既存プロジェクトへの導入

| 方法 | 使う場面 | 更新 |
|---|---|---|
| Gem (`theme:`) | サイトに `Gemfile` がある（Jekyll 4 または `github-pages`） | `bundle update jekyll-theme-modootoday` |
| `remote_theme:` | `Gemfile` のないクラシックな GitHub Pages | `@vX.Y.Z` タグを変える |
| コピーして取り込む | レイアウトを変更する必要がある、または依存を追加できない | リリースタグからテーマ一式をコピーし、更新は手動でマージする |

タグ固定の gem か `remote_theme:` を推奨します。コピーで取り込む場合は基準バージョンを記録し、変更ファイルの自動更新とチェッカー保証は失われます。

## Markdown 版

Markdown 版はスタブファイル・プラグイン・ソースモードのどれかで作り、切り替えても本文は変わりません。比較は [AI エージェント](agents.ja.md)を参照してください。

## jekyll-seo-tag から移る

1. `plugins:` と `Gemfile` から `jekyll-seo-tag` を外し、`_includes/head-custom.html` から `seo` タグを削除します。
2. `modootoday:` から `seo: false`・`hreflang: true` を外し、手書きの重複 alternate リンクを削除します。
3. ブラウザーバーの色は `modootoday.theme_color` で指定し（[設定](configuration.ja.md)を参照）、重複した `theme-color` タグを削除します。
4. 自動出力は `twitter:card` のみです。`twitter:site` が必要なら `_includes/head-custom.html` に追加してください。
5. 再ビルドして `modootoday-check SRC _site` で警告が消えたことを確認します。

## アップグレード

飛ばすバージョンの `CHANGELOG.md` を読み、安定名は[公開 API](../reference/api.ja.md)で確認してください。アップグレード後はサイトをビルドし `modootoday-check . _site --strict` を実行します。

新しいリリースを先頭に並べています。以前のリリースと移行手順は[リリース履歴](#リリース履歴)に折りたたんでいます。

| 移行元 | 移行先 | やること |
|---|---|---|
| 2.24 | 2.25 | `~> 2.25`（`@v2.25.0`）に固定します。非破壊の Rust `--theme-shell` スターターパリティ（マーケティング 6・詳細 6・ディレクトリ別名 6・グローバル `hero:`/`hero.image`）と任意のループバック `serve --studio`。 |
| 2.23 | 2.24 | `~> 2.24`（`@v2.24.0`）に固定します。非破壊の API ポータル・CV 拡張：SDK スニペット強化、`openapi-controls.js`、OpenAPI 3.1/3.2 `webhooks:` 完全描画、`--openapi-diff=OLD:NEW`、`--resume=FILE`。 |
| 2.23.0 | 2.23.1 | `~> 2.23.1`（`@v2.23.1`）に固定します。非破壊の内部リファクタリング：宣言型 `src/assets/*.yml` から領域別 `registry/{sheets,sections,scripts,fixed}.html` を自動生成し、Liquid マップを事前計算・ESM 依存を自動抽出します。 |
| 2.22 | 2.23 | `~> 2.23`（`@v2.23.0`）に固定します。非破壊の構造整理：`registry/fixed.html` 分離、飽和ディレクトリ解消、`--doc-drift`/`--freshness`/`llms.budget` 整備、Actions v6/v7/v8 整合、任意の `search.zero_endpoint`。 |
| 2.21 | 2.22 | `~> 2.22`（`@v2.22.0`）に固定します。非破壊更新：Ask-AI クライアント統合とパレット RAG、`openapi-try` 拡張、共通移行ウォーカーと Hugo/Starlight/Obsidian アダプター、`init` プロファイル、Cookie レスエッジ分析、Section Builder、Rust レイアウトパリティ、CSS HMR SSE。 |
| 2.20 | 2.21 | `~> 2.21`（`@v2.21.0`）に固定します。カスタマイザー v2、`openapi-try` v2、Ask-AI パレット、doc-drift ワークフロー、ネイティブレイアウト、移行ツール、`modootoday-init` を非破壊追加します。 |
| 2.19 | 2.20 | `~> 2.20`（`@v2.20.0`）に固定します。非破壊の圧縮・ネイティブ縮小・CI 強化でページ修正は不要です。 |
| 2.18 | 2.19 | `~> 2.19`（`@v2.19.0`）に固定します。`url:` 付き上部グループが 1 クリック直行リンクになり、非破壊の文書・リント改善です。 |
| 2.17 | 2.18 | `~> 2.18`（`@v2.18.0`）に固定します。非破壊の修正・追加でページ修正は不要です。 |
| 2.16 | 2.17 | `~> 2.17`（`@v2.17.0`）に固定します。非破壊の追加でページ修正は不要です。 |
| 2.15 | 2.16 | `~> 2.16`（`@v2.16.0`）に固定します。非破壊の追加でページ修正は不要です。 |
| 2.14 | 2.15 | `~> 2.15`（`@v2.15.0`）に固定します。非破壊の追加でページ修正は不要です。 |

- **2.25:** ネイティブ Rust `--theme-shell` パリティをマーケティング 6 種（`brand`、`contact`、`download`、`feature`、`links`、`pricing`）、基本 `detail` と 5 種（`project`、`case-study`、`job`、`event`、`episode`）、ディレクトリ別名 6 種（`events`、`integrations`、`jobs`、`portfolio`、`sponsors`、`team`）、グローバル `hero:`（`hero.image` 含む）へ拡張し、任意のループバック専用 `jekyll-modootoday serve --studio` ライブ JSON/SARIF/SSE 診断を追加します。
- **2.23.1:** 手動のパイプ区切り表を宣言型 `src/assets/{sheets,sections,scripts,fixed}.yml` に移し、`script/assets/registry-build`（静的 ESM `deps` 自動抽出）を追加します。`mt_context_sheets` と `mt_section_sheets` をビルド時に事前計算し、CSS ビルドが JS 行を走査しない構成に分離します。
- **2.23:** 未使用の `_mta_fixed` 行を `_includes/modootoday/assets/registry/fixed.html` に分離して飽和ディレクトリ 4 か所を解消し、`--doc-drift`・`--freshness` のルート/CSS 変数誤検知修正、宣言型 `modootoday.llms.budget`、GitHub Actions（`cache@v6`、`upload-artifact@v7`、`download-artifact@v8`）整合、任意の Cookie レス `modootoday.search.zero_endpoint`（遅延 `search/zero.js`）を追加します。
- **2.22:** 共通 `ai/client.js`・パレット遅延 RAG、`openapi-try` 拡張（`servers[]`、引数、Body/Headers）、共通 `Migrate::Walker`（`--check`、`--copy-assets`）と Hugo・Starlight・Obsidian アダプター、`init/profiles.rb`、CodeQL `#50` 修正、`doc-drift.yml.erb` 固定、Cookie レスエッジ分析（`worker-analytics.mjs`、`<edge-analytics-report>`）、静的 `<section-builder>`、Rust パリティ、CSS HMR SSE を追加します。
- **2.21:** テーマカスタマイザー v2（DTCG `2025.10` 出力、`#hash` 共有リンク、WCAG コントラストバッジ、ヘッダー・検索プレビュー）、`openapi-try` v2（一時認証、cURL マスク、JSON ツリー、応答指標、生 HTML なしスキーマツリー）、任意の検索パレット Ask-AI ストリーミング（`ai_search.palette`、`stream`、`allow_origins`）、再利用可能 PR doc-drift ワークフロー、ネイティブ `--theme-shell` の `home`・`hub`・`blog`・`news` パリティ、複数プラットフォーム `--import=` 移行ツール（MkDocs・Just the Docs・Chirpy・Docusaurus）、オフライン `modootoday-init` を追加します。
- **2.20:** `showcase` CSS を `modootoday-components.css` から条件付き読み込みへ分離し約 886 B gzip を確保します。任意の `script/assets/minify-site.mjs`・`script/assets/precompress.mjs`（Brotli q11・決定論的 Gzip L9）、ネイティブ `--minify-html` とループバック `.br`/`.gz` 配信（`Vary: Accept-Encoding`）、純粋 Liquid 4.0.4 `image-dims.html` スライシング、Playwright CI キャッシュ・再試行を追加します。

- **2.19:** `url:` と `items:` のある上部メニューを 1 クリック直行リンク（モバイルシート見出しもクリック可）にし、`url:` なし・`false` のグループはドロップダウンを維持します。README 要約表、CSP 安全な静的 SVG 3 種、内部 ADR 除去・文書軽量化、自動文書肥大化リントを追加します。
- **2.18:** 外部リンクの重複 `rel` 属性を修正し、HTML5 重複属性チェックを追加します。JS なしの `[!code collapse]` ブロック、diff・折りたたみ文言を除いたコピー、MCP キャッシュヒントと弱い `ETag`/`304`、段階的 CSS `reading-flow`・`::target-text`、単独シェルの `webmcp`・`doc_feedback`・`open_in` パリティを加えます。
- **2.17:** `c: tabs` 内の `[!code title:...]` 対応、JS なし `[!code start:N]` 開始行番号、`gemini`・`grok` AI 連携リンク、任意の追跡なし `doc_feedback`、単独静的コンポーネント完全パリティ、オフライン A2A JWS 検証、厳格な MCP エッジ検証を追加します。
- **2.16:** 任意の JS なし `code_line_numbers`・`[!code title:...]`・`[!code word:...]`、単独 `pricing`・`linkcards`・`params`・`gallery`・短縮リンク整理パリティ、RFC 9842 圧縮辞書ヘッダー、A2A JCS/JWS 検証、`--ide` スキーマ生成、CSS カルーセル、Chicago CSL 引用を追加します。
- **2.15:** 任意の構文保持 `code_annotations`（`++`、`--`、`highlight`、`focus`）、単独 `filetree`・`details`・`quote`・`cta`・`timeline` と短縮リンクリダイレクト、宣言型エッジヘッダー、任意の `layout: bot-auth`（RFC 9421 JWKS）、MCP Apps `ui://` メタデータを追加します。

## リリース履歴

下の見出しを開くと、過去のバージョンの固定方法・要約・移行手順を確認できます。

### 以前の 2.x リリース (2.0–2.14)

| 移行元 | 移行先 | やること |
|---|---|---|
| 2.13 | 2.14 | `~> 2.14`（`@v2.14.0`）に固定します。非破壊の追加でページ修正は不要です。 |
| 2.12 | 2.13 | `~> 2.13`（`@v2.13.0`）に固定します。非破壊の追加でページ修正は不要です。 |
| 2.11 | 2.12 | `~> 2.12`（`@v2.12.0`）に固定します。非破壊の修正・スタータースコアカードでページ修正は不要です。 |
| 2.10 | 2.11 | `~> 2.11`（`@v2.11.0`）に固定します。非破壊の標準・パリティ更新でページ修正は不要です。 |
| 2.9 | 2.10 | `~> 2.10`（`@v2.10.0`）に固定します。任意の追加でページ修正は不要です。 |
| 2.8 | 2.9 | `~> 2.9`（`@v2.9.0`）に固定します。`.well-known/` スタブ利用時は `include-hidden-files: true` を確認してください。 |
| 2.7 | 2.8 | `~> 2.8`（`@v2.8.0`）に固定します。ページ修正は不要です。 |
| 2.6 | 2.7 | `~> 2.7`（`@v2.7.0`）に固定します。ページ修正は不要です。 |
| 2.5 | 2.6 | `~> 2.6`（`@v2.6.0`）に固定します。ページ修正は不要です。 |
| 2.4 | 2.5 | `~> 2.5`（`@v2.5.0`）に固定します。ページ修正は不要です。 |
| 2.3 | 2.4 | `~> 2.4`（`@v2.4.0`）に固定します。ページ修正は不要です。 |
| 2.2 | 2.3 | `~> 2.3`（`@v2.3.0`）に固定します。ページ修正は不要です。 |
| 2.1 | 2.2 | `~> 2.2`（`@v2.2.0`）に固定します。ページ修正は不要です。 |
| 2.0 | 2.1 | `~> 2.1`（`@v2.1.0`）に固定します。ページ修正は不要です。 |
| 1.24 | 2.0 | `~> 2.0`（`@v2.0.0`）に固定します。下の破壊的変更チェックリストを確認してください。 |

- **2.14.1:** `c: filetree` のターゲットサイズ（WCAG 2.2 SC 2.5.8）、インライン静的 `$...$` 数式描画、画像寸法計算での相対 `../` パス解決を修正します。
- **2.14:** OpenAPI 3.2 `QUERY`・ストリーミング `itemSchema`、A2A Agent Card v1.0、スクリプトなし Bluesky・Mastodon コメント、決定論的 `--shortlinks`（`/s/<id>/`）、32 ロケールの全体バックリンク文言、単独画像寸法連携を追加します。
- **2.13:** `--image-dims`、`css: compact`、汎用 `summary:`・`sources:`、MCP `2026-07-28`・SEP-2640、WebMCP 二重バインディング、折りたたみ `c: filetree`、`backlinks_graph: global`、インライン静的 MathML、初期の単独コンポーネントセクションを追加します。
- **2.12:** `doc_reading_time` の配置を見出し・要約直後へ整え、クラシック Pages 互換の `SKILL.md.txt`、PDF 所有権ガード、`--aaa` スタータースコアカードを追加します。
- **2.11:** `layout: robots` の `content_signal`、`layout: tdmrep`、SARIF 2.1.0 出力、オフライン Int8 ベクトル生成、テーマスキル生成、事前コンパイル CSS バンドル、30 言語 JS ラベルを追加します。
- **2.10:** 任意のハイブリッド検索（BM25F + 任意ベクトル）、サンドボックス JS `code_run`、SEP-1649 `mcp-card`、`--code-lint`・`--doc-drift`、単独フィード・アセット出力を追加します。
- **2.9:** `layout: api-catalog`、`layout: agent-card`、SEP-1649 サーバーカード、`--llms-budget`、エッジ Markdown ネゴシエーションテンプレート、`link_preview`、`backlinks_graph`、拡張された単独プレビュークロームを追加します。
- **2.8:** `layout: rsl`、`layout: json-feed`、`layout: mcp-card`、`open_in` AI リンク、HTTPS フィードバックエンドポイント、`doc` シリーズ情報、韓国語読了時間補正、ループバック SSE ライブリロードを追加します。
- **2.7:** ネイティブ構文ハイライト、`flat_urls` 分割、言語別検索シャード、`watch` モード、ネイティブ導入 CLI、プロンプト除去コピー、`--freshness`、`--eject`、MCP Skills、拡張 WebMCP フォームを追加します。
- **2.6:** 事前計算インデックス、ページ・出力キャッシュ、並列チェック（`--jobs=N`）、任意の Sigstore 証明付きネイティブ FFI/CLI アーカイブを備えたデュアルトラックビルド（`modootoday.build`）を追加します。
- **2.5:** コンポーネントのコロケーションを完了し、BYO `ai_search`、API プレイグラウンド v2、JSON Schema `2020-12`、開発オーバーレイ、フェデレーション、スナップショット、`indieweb`、`layout: slides`、対話型チャート、30 ロケールを追加します。
- **2.4:** コロケーション拡大、段階的 `commandfor`・スクロールマーカー、JSON・Markdown 監査レポート、SSRF 安全な外部リンク検証、翻訳ラグ追跡を追加します。
- **2.3:** Cloudflare Worker `/mcp` テンプレート、OpenAPI 3.1 Webhook、GraphQL・AsyncAPI 生成、BibTeX/CSL-JSON・`.ipynb` 変換、ローカル開発ラッパーを追加します。
- **2.2:** 任意の Track B Pagefind 検索、CSS コンテンツハッシュ、Cookie レス解析（`plausible`、`umami`、`cloudflare`）、HTTPS フォーム検証、サンドボックスコードプレビューを追加します。
- **2.1:** Sveltia CMS スキーマ生成、多言語 OpenAPI サンプルとクリック実行ファサード、stdio Docs MCP サーバー、静的テーマカスタマイザーを追加します。
- **2.0（破壊的変更）:** 旧 Sass パーシャルパス 37 件を削除し、`strict-schema` と DTCG `2025.10` を既定化、検索モジュール分割、ハッシュ付き ESM マニフェスト、CSS Anchor Positioning を導入します。

### 1.x リリース (1.0–1.24)

| 移行元 | 移行先 | やること |
|---|---|---|
| 1.23 | 1.24 | `~> 1.24`（`@v1.24.0`）に固定します。ページ修正は不要です。 |
| 1.22 | 1.23 | `~> 1.23`（`@v1.23.0`）に固定します。ページ修正は不要です。 |
| 1.21 | 1.22 | `~> 1.22`（`@v1.22.0`）に固定します。ページ修正は不要です。 |
| 1.20 | 1.21 | `~> 1.21`（`@v1.21.0`）に固定します。ページ修正は不要です。 |
| 1.19 | 1.20 | `~> 1.20`（`@v1.20.0`）に固定します。ページ修正は不要です。 |
| 1.18 | 1.19 | `~> 1.19`（`@v1.19.0`）に固定します。ページ修正は不要です。 |
| 1.17 | 1.18 | `~> 1.18`（`@v1.18.0`）に固定します。ページ修正は不要です。 |
| 1.16 | 1.17 | `~> 1.17`（`@v1.17.0`）に固定します。ページ修正は不要です。 |
| 1.15 | 1.16 | `~> 1.16`（`@v1.16.0`）に固定します。ページ修正は不要です。 |
| 1.14 | 1.15 | `~> 1.15`（`@v1.15.0`）に固定します。ページ修正は不要です。 |
| 1.13 | 1.14 | `~> 1.14`（`@v1.14.0`）に固定します。ページ修正は不要です。 |
| 1.12 | 1.13 | `~> 1.13`（`@v1.13.0`）に固定します。マーケティング見出しは `--mt-hero-title-size` の代わりに `.mt-mk-head h1` を指定してください。 |
| 1.11 | 1.12 | `~> 1.12`（`@v1.12.0`）に固定します。 |
| 1.10 | 1.11 | `~> 1.11`（`@v1.11.0`）に固定します。 |
| 1.9 | 1.10 | `~> 1.10`（`@v1.10.0`）に固定します。 |
| 1.8 | 1.9 | `~> 1.9`（`@v1.9.0`）に固定します。 |
| 1.7 | 1.8 | `~> 1.8`（`@v1.8.2`）に固定します。 |
| 1.6 | 1.7 | `~> 1.7`（`@v1.7.1`）に固定します。 |
| 1.5 | 1.6 | `~> 1.6`（`@v1.6.0`）に固定します。 |
| 1.4 | 1.5 | `~> 1.5`（`@v1.5.0`）に固定します。下の 1.5 スタイル案内を参照してください。 |
| 1.3 | 1.4 | `~> 1.4`（`@v1.4.1`）に固定します。 |
| 1.2 | 1.3 | `~> 1.3`（`@v1.3.0`）に固定します。 |
| 1.0 または 1.1 | 1.2 | `~> 1.2`（最新の `v1.2.x` タグ）に固定します。 |
| 1.0 以前のビルド | 1.0 | `~> 1.0`（`@v1.0.0`）に固定します。 |

- **1.24:** Search v2（`fuzzy`、`synonyms`、ランキング、`facets`）、標準ライブラリ OpenAPI 3.x 生成、ビルド時 `backlinks`、`changelog-feed`、SAM `0.2.0-draft` ヘルパー、Trusted Types 監査を追加します。
- **1.23:** 2 パス Chromium PDF ビルド、表キャプション（`tables:`）、印刷ヘッダー、ワークブック表紙情報、[印刷と PDF の移行](../recipes/print-migration.ja.md)チェックリストを追加します。
- **1.22:** `modootoday.print` 有効時の「印刷 / PDF で保存」メニュー項目、スターター公開時のバージョン同期、並列 CI・Lighthouse 検証を追加します。
- **1.21:** 印刷拡張（`size`、`footer`、`print: workbook|paper`、セクション印刷制御、展開印刷）と実 PDF 検証を追加します。
- **1.20:** バージョン別ドキュメント（`modootoday.versions`）と任意の BYO Web プッシュ（`modootoday.pwa.push`、`c: push`）を追加します。
- **1.19:** `layout: security-txt`（RFC 9116）、`layout: speculation-rules`、`view-transition-class`、WCAG 2.2 ターゲットサイズ監査、Trusted Types 整理、`Cmd/Ctrl+K` コマンドパレットを追加します。
- **1.18:** Track A スターター向け署名付き `modootoday-cli` アーカイブ、Track B 厳密キーキャッシュ、並列 QA シャーディングを提供します。
- **1.17:** 任意の `--strict-schema`、旧 Sass パス警告、`exclusive:` グループ化、標準レジストリを追加します。
- **1.16:** `page-actions` のオフライン保存・削除、ビルド時 `c: contributors`、クリック読み込み式 `giscus` コメントを追加します。
- **1.15:** `_data` マップレコード向け `list:` と `marketplace_plugin:`・`marketplace_skill:` 自動生成を追加します。
- **1.14:** 言語別検索シャード、WebMCP、`modootoday.robots`、`nosnippet: true`、`llms` シャード、`layout: sitemap`、翻訳ラグ通知、NLWeb レイアウト、Agent Marketplace ツールを追加します。
- **1.13:** `radius-pill`・`radius-mark`、`layout: podcast-feed`、拡張 JSON-LD、自動 `/feed.xml` リンク、地域 `og:locale`、投稿 `hreflang` 連携を追加します。
- **1.12:** `modootoday.color.accent` 連動のグラフ配色とコントラスト検証、ホーム・最小シェルの主要操作プリセットを拡張します。
- **1.11:** `modootoday.color`、`modootoday.preset`、`embed_consent`、排他アコーディオン、ビュー遷移、高コントラストフォーカスリングを追加します。
- **1.9–1.10:** 14 個のスターターサイトをライブデモ付きテンプレートリポジトリとして公開します。
- **1.8:** `modootoday.llms`（`group_by: nav`、`optional:`）と `modootoday-check --twins` を追加します。
- **1.7:** `modootoday.pwa`、`heading_anchors`、`edit_url: auto`、`build_link`、`feedback`、`banner`、`print: true`、イベントチケットマップ、目次追従を追加します。
- **1.6:** 静的な図、静的な数式、表ベースグラフ、ウィジェット、`showcase`、入れ子 JSON-LD 警告を追加します。
- **1.5:** フラットで中立なスタイルとコンポーネント別の分割 CSS・ES モジュール読み込みを導入します（下記参照）。
- **1.2–1.4:** `bleed:`、`reveal:`、`c: split` ビジュアル、`reference` サイドバーとパッケージ表、アラート変換を追加します。

### 1.x から 2.0 への移行

本文 Markdown の規則（`md-components v1`）は変わりません。`1.24` から `2.0` へ上げる際に次の変更点を確認してください。

1. **旧 Sass パーシャル上書きの削除:** `core/chrome/`、`core/inline/`、`section/showcase/`、`section/structure/` のファイルは[カスタマイズ](customize.ja.md#旧-sass-パーシャルのパス次のメジャー向け移行対応表)の対応表に沿って移してください。
2. **`strict-schema` の既定を `true` に:** 入れ子 JSON-LD のエラーを修正するか、一時的に `--no-strict-schema`・`modootoday.schema.strict: false` を使ってください。
3. **DTCG `tokens-json` の既定を `2025.10` に:** 旧形式が必要なら `--format=legacy` を指定してください。
4. **検索モジュール分割とハッシュ付き ESM:** `search.js` は `chrome/search/` のモジュールを読み込みます。ハッシュ化は `modootoday.asset_version: hash` で有効化します。
5. **diff ブロックと段階的タブ:** クラシックな GitHub Pages が行マーク属性とスクリプトなし ARIA タブに対応するまで、```` ```diff ```` ブロックと `tabs.js` を維持します。
6. **1.0 以前の front matter 修正:** `sections:` の数を `##` 見出し数に合わせ、`resume`・`links` ページの `name:` を `display_name:` に改名してください。

### 1.5 の見た目と読み込み

1.5 ではフラットで中立な配色、不透明な 4rem ヘッダー、影のない細い枠線、ウェイト 600 の見出し、行高 1.75 の本文、コンポーネント別の分割 CSS・JS 読み込みを採用しました。トークン名は変わらず既定値のみ変更されています。

1.4 の色・サイズ・影を維持するには、`_sass/modootoday/_site.scss` に以下の値を入れ、`modootoday.theme_color: {light: "#ffffff", dark: "#0d1117"}` を設定してください。

```scss
// _sass/modootoday/_site.scss
$mt-overrides-base: (heading-weight: 650, line-height: 1.7, measure: 46rem, container: 76rem, header-height: 3.75rem,
  space-section: 3rem);
$mt-overrides: (
  foreground: #1f2328, card-foreground: #1f2328, accent-foreground: #1f2328, muted: #f6f8fa, accent: #eff2f5,
  muted-foreground: #59636e, status-planned: #59636e, code-comment: #59636e, border: #d1d9e0,
  shadow-sm: 0 1px 2px rgba(31, 35, 40, 0.06), shadow: 0 6px 20px -6px rgba(31, 35, 40, 0.16)
);
$mt-overrides-dark: (
  background: #0d1117, primary-foreground: #0d1117, foreground: #e6edf3, card-foreground: #e6edf3,
  accent-foreground: #e6edf3, muted: #1a212b, card: #1a212b, accent: #151b23, muted-foreground: #9198a1,
  status-planned: #9198a1, code-comment: #9198a1, border: #3d444d,
  shadow-sm: 0 1px 2px rgba(0, 0, 0, 0.3), shadow: 0 8px 24px -6px rgba(0, 0, 0, 0.5)
);
```

- `.mt-nav-flat` セレクターは `.mt-nav-sheet` へ、タイトル省略ルールは `.mt-site-name` へ置き換えてください。
- アクセント塗りの主ボタンを残すには `:root { --mt-button-primary-bg: var(--mt-primary); --mt-button-primary-fg: var(--mt-primary-foreground); }` を設定してください。
- `assets/css/modootoday.scss` を上書きしている場合は、重複読み込みを防ぐため更新または削除してください。
- 手動のスクリプト参照には `type="module"` と新しい `assets/js/modootoday/<group>/<name>.js` パスを使ってください。
