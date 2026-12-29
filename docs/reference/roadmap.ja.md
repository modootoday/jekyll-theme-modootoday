---
lang: ja
permalink: /ja/reference/roadmap/
translation_of: true
source_rev: sha256:34b8f3ccd91c
nav_order: 50
title: ロードマップ
description: テーマがいまサポートしている機能、動作する環境とバージョン、次に計画している作業のテーマをまとめます。進み具合はリポジトリの Issue で追えます。
last_modified_at: 2026-12-29T11:17:56+00:00
---
# ロードマップ

## いまサポートしているもの

- [コンポーネント](../components/index.ja.md)ページのすべてのコンポーネントをライト・ダークで。インラインのテキストからページセクション、サイトの枠まで。
- [公開 API](api.ja.md) の一覧にあるすべてのレイアウト: `doc`、ページシェル、ディレクトリレイアウト、詳細ページ、マーケティングページ、ブログとニュース、ドキュメント拡張、文書。
- GitHub の Markdown のままのコンテンツルール (`md-components v1`) と、安定した[公開 API](api.ja.md)。
- 既定で有効な canonical、`hreflang`、Open Graph タグ。サイトマップとフィードはプラグインを追加すると使えます。
- 言語切り替え、言語一覧のすべての言語のインターフェース文言、右から左に書く文字 ([RTL キッチンシンク](../components/kitchen-sink-rtl.md))。
- AI エージェント向けの Markdown 版と `llms.txt` ([AI エージェント](../guides/agents.ja.md))。
- 静的な図として表示する図、数式、グラフと、独自のインタラクティブ要素 ([図とウィジェット](../recipes/figures/index.ja.md))。
- 従来の GitHub Pages でデータファイルから作るページ ([生成ページ](../recipes/generated-pages.ja.md)) と、ヘッダー検索と一覧のフィルター ([検索](../recipes/search.ja.md))。
- 厳格なコンテンツセキュリティポリシー ([CSP](../recipes/csp.ja.md))。
- 英語、韓国語、日本語のドキュメント。
- キー1つでサイト全体の見た目を変える5つのプリセットと、3つの色の入力（アクセント、ニュートラル、コントラスト）。[プリセット](../guides/customize.ja.md#プリセット)と[ブランドトークン](../recipes/brand-tokens.ja.md#三つの色の入力)を参照してください。
- ライブデモ付きのテンプレートリポジトリである14 のスターターサイト（[スターターサイト](../guides/install.ja.md#スターターサイト)）。
- インストールしてオフラインでも読めるサイト（[インストールできるサイト](../recipes/pwa.ja.md)）、ブログとリリースのフィード、リリースページとダウンロード表。
- 見出しのアンカーリンク、ページ下のリンク（このページを編集、問題を報告、フィードバックの質問）、印刷用スタイルシート、ページ間のクロスフェード遷移。
- 検索の制御: ページごとの `robots:` ディレクティブ、AI クローラーの方針を選べる `robots` レイアウト、git 履歴から取る `modootoday-stubs --last-modified`、`modootoday-check --rich-results`、`indexnow` レイアウト、要点から始める `summary:` / `sources:`。
- ポッドキャストの RSS フィード（`layout: podcast-feed`）、アクセシビリティ宣言のレイアウト（`layout: accessibility`）、任意の画像拡大と読書の進み具合のバー、`content_visibility`、同期タブグループ（`tabs_sync`）。
- 言語別の検索シャードと見出しアンカー（`h2`/`h3`）、任意の WebMCP（`document.modelContext`）による宣言的・読み取り専用のツール登録。
- 任意の `llms-<section>.txt` シャード、相互 `hreflang` リンク付きの Liquid 専用 `sitemap` レイアウト、`source_rev` に基づく翻訳の遅れの案内、Bing `ai-grounding`/`ai-training` メタ制御、IETF `aipref` の `content_usage`、NLWeb の `schemamap` / `schema-feed`（`.jsonl`）レイアウト。
- 正規化されたカタログ、決定論的なアーカイブ、チェックサム、順序付きのディスカバリーリンクを公開する Static Agent Marketplace（`modootoday-marketplace`）。
- `_data/agent_marketplace.json` を単一の元データとしたレコード生成と、マーケットプレイスサイト向けの CI ドリフト検証。
- `modootoday.pwa` 有効時のページ操作メニューの「オフラインで読めるようにする」/「オフラインコピーを削除」ボタン。
- ビルド時の `c: contributors` セクションとリポジトリ数値（JS・実行時通信なし）、自動読み込み埋め込み拒否チェック付きの任意クリック読み込み式 `modootoday.comments`（`provider: giscus`）コメントファサード。
- 任意の入れ子の構造化データ厳格チェック（`--strict-schema` / `modootoday.schema.strict`）、古い Sass パーシャルパスの移行診断、diff 可読性と Jekyll 4 行マークフックの説明、`c: details`・`c: faq`・`c: accordion` の任意 `exclusive:` グループ化。
- Track A スターター向けのオフライン Sigstore バンドル付き `modootoday-cli` リリースアーカイブ検証、Track B ワークフロー向けの厳密キー `.jekyll-cache`、並列 `docs site QA` シャーディングと 320px 表リフローの丸め修正、`1.x` 互換のスタイルシート・ヒーロー・読み進み表示チェック。
- 任意の `layout: security-txt`（RFC 9116）、`layout: speculation-rules`（WICG JSON）、段階的な `view-transition-class`、WCAG 2.2 SC 2.5.8 ターゲットサイズ監査、テーマスクリプトの Trusted Types シンク整理、任意の `Cmd/Ctrl+K` コマンドパレット（`modootoday.search.palette: true`）。
- 任意のバージョン別ドキュメント（`modootoday.versions`）の Liquid プレフィックス解決、ヘッダー・サイドバー切り替え、バージョン別ナビゲーション、旧版・プレビュー案内、`noindex_older`・検索スコープ制御。さらに条件付き `push-worker.js` と RFC 8292 公開鍵検証を備えた任意の BYO Web プッシュ（`modootoday.pwa.push`、`c: push`）。
- 任意の印刷拡張（`modootoday.print: {size: A4|Letter, footer}`、ページ `print: workbook|paper`、セクション `print: false|only|{break: none, page: landscape}`、スタイル指定ページの `---` 改ページと `details`/FAQ 展開印刷、`.mt-math` を除いた画面・印刷の自動採番）とヘッドレス Chromium による実 PDF 検証。
- `modootoday.print` 有効時のページ操作メニュー「印刷 / PDF で保存」ボタン（`print.js`、`data-mt-print-act`、`page_actions.print`、Markdown 版がなくても動作、厳格な CSP 準拠、表示メニューボタンのキーボード移動）、スターター公開時のマーケットプレイス `generator.version` 自動同期（`>= 1.22.0`）、並列 CI・Lighthouse バジェットのシャーディング、ドキュメントサイトでの `search.palette`・`schema.strict`・`speculation-rules` 実運用。
- 任意の 2パス・ヘッドレス Chromium PDF ビルド（`script/pdf/build-pdf.mjs`、しおり不一致チェックと `textContent` のみの `[data-mt-pdf-toc]` 目次差し込み）、条件付きスターターワークフロー PDF ステップ（`>= 1.23.0`、`modootoday.print.pdf: true`、条件付き `fonts-noto-cjk`）、front matter 表キャプション（`tables:`、`mt-t` カウンター、`print.table`）、ヘッダー（`modootoday.print.header`）、ワークブック表紙メタデータ（`edition`、`date`、`author`/`authors`）、自己完結型の[印刷と PDF の移行](../recipes/print-migration.ja.md)チェックリストとフィクスチャ。
- 任意の Search v2（`fuzzy`、`synonyms`、重み付きランキング、`facets`）、標準ライブラリ専用 OpenAPI 3.x ジェネレーター（`modootoday-stubs --openapi`）、任意の `script/media/{images,og-cards}.mjs`、ビルド時 `modootoday.backlinks`、薄い `layout: changelog-feed`、任意の SAM `0.2.0-draft` / Agent Skills Discovery `0.2.0` ヘルパー、`aipref` / `c2pa` サイドカー検証、`QA_TT=1` Trusted Types 強制監査、`docs/recipes/standards/`・`docs/recipes/media/` レシピ。
- `2.0.0` の整理: 旧 Sass パーシャルパス 37 件を削除（`modootoday-check` エラー）、`strict-schema` 既定 `true`、DTCG `2025.10` 既定、`search.js` 分割（`loader`/`query`/`fuzzy`/`rank`/`facets`）、任意のハッシュ付き ESM マニフェスト（`asset_version: hash`）、コロケーション配置の試験投影（`src/components/content/callout/`）、段階的な CSS Anchor Positioning。
- `2.1.0` の DX と AI/API: Sveltia CMS スキーマ生成（`modootoday-stubs --cms=sveltia`）、多言語 OpenAPI `c: tabs` サンプルとクリック実行 `openapi-try.js` ファサード、依存ゼロの stdio Docs MCP サーバー（`script/mcp/docs-mcp.mjs`）と Cloudflare Worker `/mcp` レシピ、`docs/guides/tools/` の静的・厳格 CSP テーマカスタマイザー。
- `2.2.0` のスケールと仕上げ: Track B 任意の Pagefind（`modootoday.search.engine: pagefind`）、第 2 波 `src/components/content/` コロケーション、CSS アセットハッシュ化（`script/assets/css-manifest.mjs`）、Cookie レス `modootoday.analytics`（`plausible` | `umami` | `cloudflare`）、静的フォーム HTTPS 検証、サンドボックスクリック実行 `code-preview.js`。
- `2.3.0` のエッジ MCP、マルチプロトコル仕様、学術出版、ローカル DX: デプロイ可能な Cloudflare Worker `/mcp`（`script/mcp/worker-mcp.mjs`）、OpenAPI 3.1 の `webhooks`・上限付きローカル `$ref`・例と GraphQL SDL・AsyncAPI（`--spec`）、標準ライブラリ BibTeX/CSL-JSON・`.ipynb` 変換（`--academic`）、ローカル開発ラッパー（`script/dev/serve.rb`）。
- `2.4.0` のコロケーション、Baseline UI、監査、ローカライズ: 第 3・4 波 `src/components/`（`26/56`）、段階的 `commandfor`（`invoker.js`）・`::scroll-marker`（`@supports selector(...)` 不使用）、`modootoday-check --report=json|md`、SSRF 保護付き任意 `--links --external`、`modootoday-stubs --translation-lag [--json]`。
- `2.6.0` デュアルトラックビルドエンジンと 8 クレートのネイティブワークスペース（[ガイド](../recipes/standards/print-academic-and-scale.ja.md#4-デュアルトラックビルドエンジンとネイティブワークスペース)）: 任意の `modootoday.build`（`_data/build_index.json` スキーマ v1、`baseurl` 対応 `NavCache`、`DiffCache`、ページ・投稿/コレクション文書対応 `OutputCache`、`TransformBridge`、`modootoday-stubs --precompute`、ファイル分割 `modootoday-check --jobs=N`）と、純粋 Ruby gem を保った任意の 8 クレート Rust ワークスペース（`crates/jekyll-modootoday-*`、`transform` および 9 個目の C-ABI シンボル `jekyll_modootoday_transform_html`、`SafeRoot` ディレクトリーキャッシュ + 直接 `write_all`、`rayon::join` + `global_digest` スキップ、並列 `scan.rs`、`build --baseurl --flat-urls`、`audit --baseurl=PREFIX`）、3 ターゲット（`linux-x86_64`、`linux-arm64`、`macos-arm64`）の Sigstore 証明付きリリースアーカイブ。
- `2.7.0` ネイティブ DX、構文ハイライト、規模分割、執筆 UX: 純粋安全 Rouge 互換 Rust ハイライター、`flat_urls` ディレクトリー分割（`--shard-depth=1|2`）、言語別 Search v2 シャード（`search*.json`）、`jekyll-modootoday watch`、`jekyll-modootoday-native` CLI（`install`/`doctor`/`path`）、並列 `push` テスト付き 4 ターゲットリリースマトリクス（`+ windows-x86_64`）、`serve.rb --native`、シェルプロンプト除去コピー・折り返し切替・`.mt-code-terminal`・構文コントラスト検証、`modootoday-check --freshness[=DAYS]`、`modootoday-stubs --eject=<ns>/<id>|list`、MCP Skills（`skills/list`、`skill://`）、拡張された宣言型 WebMCP フォーム、コマンドパレット `<mark>` スニペットおよびクイックアクション。
- `2.8.0` 標準、フィードバック UX、文書シリーズ、ネイティブプレビューサーバー: `layout: rsl`（RSL 1.0）+ `robots.html` `license:`、`layout: json-feed`（JSON Feed 1.1）、`layout: mcp-card`（`.well-known/mcp.json`）、`modootoday.page_actions.open_in`（`claude`/`chatgpt`/`perplexity`）、トラッカーなしの `modootoday.feedback.endpoint` + `comment:`（`feedback.js`）、`doc` `series:`/`series_order:` + `doc_reading_time`（韓国語 400 文字/分）、25 言語純粋安全 Rust ハイライター、Tier-3 `--theme-shell` 厳格 CSP HTML シェル、`/__mt_reload` SSE ライブリロード付きループバック `jekyll-modootoday serve`。
- `2.9.0` エージェント発見、エッジネゴシエーション、ナレッジ UX、完全 Tier-3 クローム: `layout: api-catalog`（RFC 9727 `/.well-known/api-catalog`）、`layout: agent-card`（A2A `/.well-known/agent-card.json`）、MCP SEP-1649 `/.well-known/mcp/server-card.json`、`pages.yml` `include-hidden-files: true` ガード、`modootoday-check --llms-budget[=TOKENS]`、デプロイ可能な `script/edge/markdown-negotiate.mjs` + Worker/Vercel/Deno アダプター、任意の `modootoday.link_preview`・`modootoday.backlinks_graph`、Rust ネイティブ `_config.yml` 既定値（`--title`/`--lang`/`--preset`）・完全 `--theme-shell` クローム・ループバック `/__mt_reload.js` 自動リロード。
- `2.10.0` オフラインハイブリッド検索、サンドボックス JS 実行機能、文書テスト、SEP-1649 v1、Jekyll レス単独実行: 任意の `modootoday.search.hybrid`（`chrome/search/hybrid.js` BM25F + 任意 `search-vec.json` コサインとバイグラムフォールバック）、任意の `modootoday.code_run`（`src/components/content/code-run/`、Trusted Types `modootoday-code-run`、`sandbox="allow-scripts"`）、`layout: mcp-card` の `format: sep-1649`、`modootoday-check --code-lint`・`--doc-drift[=MANIFEST]`、Rust ネイティブ `--theme-root=DIR`・`--emit-feeds`・`--no-feeds`（単独 `feed.xml`/`feed.json`/`robots.txt` と増分テーマ・サイトアセットコピー）、JS アセット上限の適正化（`59` コンポーネント）。
- `2.11.0` 全ギャップ解消 — 単独パリティ・標準・フロントエンド/TT セキュリティ・国際化・CI 強化: Cloudflare `Content-Signal`（`layout: robots` の `content_signal`）、任意の W3C `layout: tdmrep`（`/.well-known/tdmrep.json`）、SARIF 2.1.0（`--report=sarif --output=PATH`）、オフライン Int8 ベクトル生成（`--search-vectors`、`--emit-vectors`）、公式テーマスキル生成（`--agent-skill`、`docs/.well-known/agent-skills/` で公開）、事前コンパイル CSS バンドル（`script/assets/css-bundle.rb`、`--css-dir`）、ネイティブ単独パリティ（`--site-url`、`--no-twins`、`--no-diff-cache`、`--llms-budget`、`--freshness`）、CI の `QA_TT=1` 強制監査、機能別 CSS シート 9 件、30 言語 JS ラベル。
- `2.12.0` テーマ堅牢化と AAA スターターエンジン: `sections.html` 実行後の `doc_reading_time` 挿入（`.mt-hero-lead`・`.mt-hero-plain`・`<h1>` -> `.mt-summary` 隣接関係保持）、クラシック Pages 互換の `SKILL.md.txt` スタブ（`layout: null`）と `modootoday-check` SHA-256 バイト検証・`script/release-prep` 同期、Track A PDF `_site/` 所有権ガード、`modootoday-check --aaa`（6 柱・100 点スコアカード、テキスト/JSON/SARIF）+ `rake starters:aaa`、`>= 2.12.0` ゲートのスタータースタブ同期（`pwa`、`search-vectors`、`agent-skill`）、AAA スターター `README.md.erb`（`<=150L`）、`search-vectors --check` ワークフローゲート、`csp: true` スターター `QA_TT=1` Trusted Types 監査。
- `2.13.0` 自動画像寸法、汎用 AEO、MCP `2026-07-28`、執筆 UX、ネイティブ `c:` セクション: `modootoday-stubs SRC --image-dims`（共有 `Modootoday::ImageSize` + AVIF `ispe`、`_data/image_dims.yml`、Liquid/Rust `width`/`height`/`decoding="async"`）、`modootoday.css: compact` モード（`print/paper.css` 上限 `768 B`）、全 13 コンテンツレイアウトファイルへの汎用 `summary:`/`sources:`、MCP `2026-07-28` ステートレスコア（`server/discover`、`MCP-Protocol-Version`、SEP-2640 `skills/list`・`skills/get`、`layout: mcp-card` `protocolVersions`）、WebMCP 二重バインディング（`document.modelContext ?? navigator.modelContext`、`waitForToolsUntil`）、任意折りたたみ `c: filetree`、`modootoday.backlinks_graph: global`（上限 120 ノード、動的 import）、インライン静的 MathML（`$...$`）、`parse_security_txt` 引用符除去、空 `url:` の robots 案内改善、Rust ネイティブ `c:` セクション（`callout`、`cards`/`features`、`steps`、`faq`）。
- `2.14.0` v2.13 完了、OpenAPI 3.2、A2A v1.0、スクリプトなしソーシャルコメント、短縮リンク: CI JS テストグロブ（`test/js/doc/backlinks-global.test.js`）、32 ロケール `backlinks-global` i18n、`math.html`/`figures.rb` 強化、Rust `_data/image_dims.yml` およびネイティブ `c:` セクション連携、OpenAPI 3.2 `QUERY`/`itemSchema`/階層型 `tags`、A2A Agent Card v1.0 `supportedInterfaces`・JWS `signatures`、スクリプトなしクリック読み込み Bluesky/Mastodon コメント（`provider: bluesky | mastodon`）、決定論的 `modootoday-stubs SRC --shortlinks`（`s/<id>/index.html` + `_data/shortlinks.yml` +「短縮リンクをコピー」）、週次 `maintenance.yml.erb` ワークフローレシピ。
- `2.14.1` パッチ修正: `c: filetree` `<details><summary>` の WCAG 2.2 SC 2.5.8 ターゲットサイズ（`min-block-size: 1.5rem`、`line-height: 1.75`）、線形純粋 Liquid インライン静的 `$...$` 数式描画、Liquid・Rust `image_dims` での `page.url` 基準の相対 `../` 画像パス解決。
- `2.15.0` Track B パリティ、単独セクション・短縮リンク、コード注釈、エッジ・エージェント標準: `TransformBridge` の `image_dims`/`baseurl`/`page_url`/`code_annotations` 転送および 8 件の JS gzip 上限調整（`adr:modootoday/20261228194501`）、単独 Rust `c:` セクション 5 種（`filetree`、`details`、`quote`、`cta`、`timeline`）および `/s/<id>/index.html` 短縮リンクリダイレクト（`adr:modootoday/20261228194502`）、構文保持の任意 `modootoday.code_annotations: true`（`[!code ++]`、`[!code --]`、`[!code highlight]`、`[!code focus]`、Liquid/Rust パリティ、JS なし、`adr:modootoday/20261228194503`）、宣言型 `script/edge/headers.mjs`・任意 `layout: bot-auth`（RFC 9421 JWKS ディレクトリー）・MCP Apps `ui://` メタデータ（`script/mcp/lib/apps.mjs`、`adr:modootoday/20261228194504`）。
- `2.16.0` v2.15 P2 クローズ、Expressive Code DX、Rust 単独パリティ、RFC 9842/JCS/IDE CLI、CSS カルーセル、学術パリティ: MCP Apps の `initialize` `capabilities.ui: {}`・`mimeType` 許可リスト・HTML 既定 `_meta.ui.csp`、`css-manifest.mjs` Liquid パーシャルハッシュ化、`registry.html` 行数上限、AAA 探索チェック（`adr:modootoday/20261229011501`）、JS なし `modootoday.code_line_numbers: true`・`[!code title:...]`・`[!code word:...]`（`adr:modootoday/20261229011502`）、単独 Rust `code_annotations`/`code_line_numbers` 設定・キャッシュ・`prune_shortlinks`・再帰パーセントデコード拒否・9 ロケール短縮リンク・`pricing`/`linkcards`/`params`/`gallery` `c:` セクション（`adr:modootoday/20261229011503`）、RFC 9842 `Use-As-Dictionary`（`script/edge/dictionary.mjs`）・A2A v1.0 RFC 8785 JCS/JWS 検証（`agent_card_jcs.rb`）・`modootoday-stubs SRC --ide`（`adr:modootoday/20261229011504`）、プログレッシブ CSS カルーセル（`@supports (scroll-marker-group: after)`）・`--csl=chicago`・安全な `ipynb` 出力（`adr:modootoday/20261229011505`）。
- `2.17.0` タブ内のコードタイトル互換、JS なし開始行番号、AI メニュー拡張・ドキュメントフィードバック、Rust 単独の静的 `c:` 完全パリティ、オフライン A2A JWS 検証、MCP エッジ強化: `c: tabs` + `[!code title:...]` の安全な DOM ラップ・`[!code start:N]`（`1..999999`、`data-mt-ln` + CSS `attr(data-mt-ln)`）・`registry.html` 圧縮（`adr:modootoday/20261229104501`）、`page_actions.open_in` の `gemini`/`grok` と任意の JS なし・トラッキングなし `modootoday.doc_feedback`（`adr:modootoday/20261229104502`）、単独 Rust `sections/` 整理と残り 5 種の静的 `c:` セクション（`install`、`subscribe`、`tabs`、`accordion`、`split`）による完全パリティ（`adr:modootoday/20261229104503`）、オフライン標準ライブラリ OpenSSL A2A JWS 検証（`well_known/jcs/verify.rb`）および厳格な MCP エッジ `Origin`・`MCP-Protocol-Version`・`MCP-Session-Id` 検証（`script/mcp/lib/origin.mjs`、`adr:modootoday/20261229104504`）。

## 互換性

- テーマが動作する環境は[インストール > 動作要件](../guides/install.ja.md)にあります。
- 公開 API の変更は[変更履歴](changelog.ja.md)に、サイトで変えることは[移行とアップグレード](../guides/upgrade.ja.md)にあります。

## 今後

次に予定している作業で、順序は約束しません。新しいコンポーネントとオプションは、既存のサイトを壊さずに追加します。

- 今後のマイナーリリースでは、コミュニティからのフィードバック、ネイティブパリティの強化、追加のスターター・レシピガイドに取り組みます。

`2.0.0` で再評価済み（[決定の記録](https://github.com/modootoday/jekyll-theme-modootoday/blob/main/.spec/adr/20261216141824-code-line-marks-and-script-free-tabs-stay-out-of-1-x.adr.md)）: クラシックな GitHub Pages が行マーク属性に対応し、スクリプトなしのタブが WAI-ARIA キーボード操作を満たすまで、```` ```diff ```` ブロックと段階的な `tabs.js` を維持します。
