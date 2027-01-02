---
lang: ja
permalink: /ja/reference/roadmap/
translation_of: true
source_rev: sha256:1de3c8104cdc
nav_order: 50
title: ロードマップ
description: テーマがいまサポートしている機能、動作する環境とバージョン、次に計画している作業のテーマをまとめます。進み具合はリポジトリの Issue で追えます。
last_modified_at: 2027-01-02T06:11:34+00:00
---
# ロードマップ

## いまサポートしているもの

### コア機能

- [コンポーネント](../components/index.ja.md)ページのすべてのコンポーネントをライト・ダークモードでサポートします。
- [公開 API](api.ja.md) のすべてのレイアウト（`doc`、ページシェル、ディレクトリ、詳細、マーケティング、ブログ・ニュース、文書拡張、文書）を提供します。
- GitHub Markdown のままのコンテンツルール（`md-components v1`）と安定した[公開 API](api.ja.md)を維持します。
- 既定の canonical・`hreflang`・Open Graph タグ、任意の Atom/RSS/JSON フィードとサイトマップ、厳格な [CSP](../recipes/csp.ja.md) をサポートします。
- 30 言語のロケール、言語切り替え、RTL 文字（[RTL キッチンシンク](../components/kitchen-sink-rtl.md)）、日英韓のドキュメントを提供します。
- 5 つのプリセット（[プリセット](../guides/customize.ja.md#プリセット)）、3 つの色入力（[ブランドトークン](../recipes/brand-tokens.ja.md#三つの色の入力)）、14 のスターターサイト（[スターターサイト](../guides/install.ja.md#スターターサイト)）を提供します。
- AI 向け Markdown 版、`llms.txt` とセクションシャード、Static Agent Marketplace、WebMCP、MCP サーバーレシピ、探索レイアウト（`api-catalog`、`agent-card`、`mcp-card`、`bot-auth`、`security-txt`、`tdmrep`）をサポートします。
- 静的な図、静的・インライン MathML 数式、表ベースグラフ、ウィジェット（[図とウィジェット](../recipes/figures/index.ja.md)）、[生成ページ](../recipes/generated-pages.ja.md)をサポートします。
- 言語別ヘッダー検索、`Cmd/Ctrl+K` コマンドパレット、任意のハイブリッド検索、Track B Pagefind 連携（[検索](../recipes/search.ja.md)）をサポートします。
- オフライン対応のインストール型サイト（[PWA](../recipes/pwa.ja.md)）、Web プッシュ、バージョン別文書、印刷・教材・論文スタイル、2 パス PDF ビルド（[印刷移行](../recipes/print-migration.ja.md)）をサポートします。
- 見出しアンカー、フィードバック行、追跡なし `doc_feedback`、読書の進み具合バー、画像拡大、`content_visibility`、同期タブ、リンクプレビュー、ローカル・全体バックリンクグラフを提供します。

### 最近のリリース

- **`2.25.0`:** ネイティブ Rust `--theme-shell` スターター完全パリティ（マーケティング 6・基本 `detail` と 5 種・ディレクトリ別名 6・グローバル `hero:`/`hero.image`）と任意のループバック専用 `serve --studio` ライブ JSON/SARIF/SSE 診断。
- **`2.24.0`:** 多言語 OpenAPI SDK スニペット強化（認証・ヘッダープレースホルダー、Python リテラル、Ruby `QUERY`）、`openapi-controls.js` 分離（メモリ認証 `apikey-query`、編集可能ボディ、応答コピー、cURL マスク）、OpenAPI 3.1/3.2 `webhooks:` 完全描画、`--openapi-diff=OLD:NEW` 破壊的変更比較 CLI、標準ライブラリ `--resume=FILE` JSONResume v1.0.0 変換。
- **`2.23.1`:** 宣言型 `src/assets/*.yml` を領域別 `registry/{sheets,sections,scripts,fixed}.html` へ投影し、Liquid マップ事前計算と静的 ESM 依存自動抽出を適用。
- **`2.23.0`:** `registry/fixed.html` 分離、`stubs/`・`check/build/`・`check/layouts/`・`render/tests/` ディレクトリ整理、複数 CLI フラグ・CSS 変数除外を備えた `--doc-drift`/`--freshness`、宣言型 `modootoday.llms.budget`、GitHub Actions（`cache@v6`、`upload-artifact@v7`、`download-artifact@v8`）整合、任意の Cookie レス `modootoday.search.zero_endpoint`（`search/zero.js`）。
- **`2.22.0`:** 共通 Ask-AI クライアント（`ai/client.js`）と遅延パレット RAG、`openapi-try` 拡張（`servers[]`、パス/クエリ引数、Body/Headers 切替）、共通 `Migrate::Walker`（`--check`、`--copy-assets`）および Hugo・Astro Starlight・Obsidian アダプター、`init/profiles.rb`、CodeQL `#50` 修正、`doc-drift.yml.erb` バージョン固定、Cookie レスエッジ AI/MCP/検索ゼロ件分析（`worker-analytics.mjs`、`<edge-analytics-report>`）、静的 `<section-builder>`、Rust `--theme-shell` パリティ（`directory`、`archive`、`changelog`、`roadmap`）、型付き SSE CSS HMR。
- **`2.21.0`:** テーマカスタマイザー v2（DTCG `2025.10` 出力、`#hash` 共有リンク、WCAG コントラストバッジ、ヘッダー・検索プレビュー）、`openapi-try` v2（メモリ認証、cURL マスク、JSON ツリー、指標、純粋 Markdown スキーマツリー）、任意の検索パレット Ask-AI ストリーミング（`ai_search.palette`、`stream`、`allow_origins`）、再利用可能 PR doc-drift ワークフロー、ネイティブ `--theme-shell` の `home`・`hub`・`blog`・`news` パリティ、複数プラットフォーム `--import=` 移行ツール（MkDocs・Just the Docs・Chirpy・Docusaurus）、オフライン `modootoday-init` CLI。
- **`2.20.0`:** 条件付き `showcase` スタイルシート分離（`modootoday-components.css` 約 886 B gzip 削減）、依存ゼロの HTML/SVG/JS 縮小および Brotli q11/Gzip L9 事前圧縮ツール、ネイティブ `--minify-html` ビルドフラグ、ループバック `.br`/`.gz` 配信（`Vary: Accept-Encoding`）、純粋 Liquid 4.0.4 `image-dims`、Playwright CI キャッシュ・再試行強化。
- **`2.19.1`:** レイアウト全体への `image_dims` 自動注入とスターターヒーロー画像の寸法補完（zero-CLS）。
- **`2.19.0`:** `url:` 付き上部グループの 1 クリック直行リンク、簡潔な README 要約表、CSP 安全な SVG 図 3 種、軽量化した日英韓文書、自動文書肥大化リント。
- **`2.18.0`:** JS なし `[!code collapse]` ブロック、diff・折りたたみ文言を除いたコピー、外部リンクの重複 `rel` 修正、HTML5 重複属性チェック、MCP キャッシュヒントと弱い `ETag`/`304`、CSS `reading-flow`・`::target-text`、単独シェルパリティ。
- **`2.17.0`:** `c: tabs` 内の `[!code title:...]` 対応、JS なし `[!code start:N]` 開始行番号、`gemini`・`grok` AI 連携リンク、任意の追跡なし `doc_feedback`、単独静的コンポーネント完全パリティ、オフライン A2A JWS 検証、厳格な MCP エッジ検証。
- **`2.16.0`:** 任意の JS なし `code_line_numbers`・`[!code title:...]`・`[!code word:...]`、単独パリティと短縮リンク整理、RFC 9842 圧縮辞書ヘッダー、A2A JCS/JWS 検証、`--ide` スキーマ生成、CSS カルーセル、Chicago CSL 引用。
- **`2.15.0`:** 任意の構文保持 `code_annotations`、追加の単独 `c:` セクションと短縮リンクリダイレクト、宣言型エッジヘッダー、任意の `layout: bot-auth`（RFC 9421 JWKS）、MCP Apps `ui://` メタデータ。

### 以前のリリース

- **`2.14.x`:** OpenAPI 3.2 `QUERY`・ストリーミング仕様、A2A Agent Card v1.0、スクリプトなし Bluesky・Mastodon コメント、決定論的 `--shortlinks`（`/s/<id>/`）、32 ロケールの全体バックリンク、`c: filetree` のターゲットサイズとインライン数式修正。
- **`2.13.0`:** 自動画像寸法（`--image-dims`）、`css: compact`、汎用 `summary:`・`sources:`、MCP `2026-07-28`・SEP-2640、WebMCP 二重バインディング、折りたたみ `c: filetree`、全体バックリンクグラフ、インライン静的 MathML。
- **`2.12.0`:** `doc_reading_time` 配置改善、クラシック Pages 互換の `SKILL.md.txt`、PDF 所有権ガード、`--aaa` スタータースコアカード。
- **`2.11.0`:** `robots.txt` の `content_signal`、`layout: tdmrep`、SARIF 2.1.0 監査、オフライン Int8 検索ベクトル、テーマスキル生成、事前コンパイル CSS バンドル、30 言語 JS ラベル。
- **`2.10.0`:** オフラインハイブリッド検索（BM25F + 任意ベクトル）、サンドボックス JS `code_run`、SEP-1649 `mcp-card`、`--code-lint`・`--doc-drift`、単独フィード・アセット出力。
- **`2.9.0`:** `api-catalog`、`agent-card`、SEP-1649 サーバーカード、`--llms-budget`、エッジ Markdown ネゴシエーションテンプレート、`link_preview`、`backlinks_graph`、拡張された単独プレビュークローム。
- **`2.8.0`:** `rsl`、`json-feed`、`mcp-card`、`open_in` AI リンク、HTTPS フィードバックエンドポイント、`doc` シリーズ情報、韓国語読了時間補正、ループバック SSE ライブリロード。
- **`2.7.0`:** ネイティブ構文ハイライト、`flat_urls` 分割、言語別検索シャード、`watch`、ネイティブ導入 CLI、プロンプト除去コピー、`--freshness`、`--eject`、MCP Skills、拡張 WebMCP フォーム。
- **`2.6.0`:** 事前計算インデックス、ページ・出力キャッシュ、並列チェック（`--jobs=N`）、任意の署名付きネイティブ FFI/CLI アーカイブを備えたデュアルトラックビルド（`modootoday.build`）。
- **`2.5.0`:** コンポーネントのコロケーション完了、BYO `ai_search`、API プレイグラウンド v2、JSON Schema `2020-12`、開発オーバーレイ、フェデレーション、スナップショット、`indieweb`、`layout: slides`、対話型チャート。
- **`2.0.0–2.4.0`:** 旧 Sass パーシャルパス削除、`strict-schema`・DTCG `2025.10` 既定化、検索モジュール分割、Sveltia CMS、Pagefind、Cookie レス解析、Worker `/mcp`、OpenAPI・GraphQL・AsyncAPI、BibTeX・`.ipynb` ツールを追加。

## 互換性

- テーマが動作する環境は[インストール > 動作要件](../guides/install.ja.md)にあります。
- 公開 API の変更は[変更履歴](changelog.ja.md)に、サイトで変えることは[移行とアップグレード](../guides/upgrade.ja.md)にあります。

## 今後

次に予定している作業で、順序は約束しません。新しいコンポーネントとオプションは、既存のサイトを壊さずに追加します。

- 今後のマイナーリリースではスタータープリセット全体の視覚回帰ベースライン、エディタースキーマヒント、自動アクセシビリティ検査を拡充する予定です。
- クラシックな GitHub Pages が行マーク属性に対応し、スクリプトなしのタブが WAI-ARIA キーボード操作を満たすまで、```` ```diff ```` ブロックと段階的な `tabs.js` を維持します。
