---
lang: ja
permalink: /ja/guides/configuration/
translation_of: true
source_rev: sha256:8884bb1d3413
nav_order: 20
title: 設定
description: _config.yml の modootoday キーに書くサイト全体の設定をすべてまとめ、それぞれの既定値、変わる点、詳しく説明しているページを示します。
sections:
  - keys
  - new-window
  - head
  - i18n
  - registry
last_modified_at: 2026-12-30T11:01:25+00:00
---
# 設定

すべて省略できます。設定は一つの `modootoday:` キーの下にまとまっているので、ほかのプラグインとぶつかりません。

## キー

```yaml
modootoday:
  color_scheme: auto  # auto | auto-dark | auto-light | light | dark
  components: [callout, badge, cta, card, tabs]
  tokens: {primary: "#4f46e5", radius: "0.5rem"}
  nav: main
```

説明が太字のリリース番号で始まる行は、その番号のリリースで追加されたキー、または既存のキーの新しい形(`edit_url: auto` など)です。古い gem に固定したサイトにはまだありません。**1.8** の印が付いたキーは `llms`、**1.7** の印が付いたキーは `heading_anchors`、`og_image`、`pwa`、`edit_url`、`feedback`、`build_link`、`banner`、`print`、**1.11** の印が付いたキーは `color`、`view_transitions`、`embed_consent`、`preset`、**1.13** の印が付いたキーは `feed`、`tabs_sync`、`zoom`、`reading_progress`、`content_visibility`、**1.14** の印が付いたキーは `robots`、`translation_lag`、`webmcp`、`marketplace`、**1.16** の印が付いたキーは `comments`、**1.20** の印が付いたキーは `versions`、**1.21**・**1.22**・**1.23** の拡張は `print`、**1.24** の印が付いたキーは `backlinks`（`search`・`marketplace` の任意拡張を含む）、**2.2** の印が付いたキーは `analytics`（`asset_version: hash` の CSS ハッシュ化と `search.engine: pagefind` を含む）、**2.5** の印が付いたキーは `ai_search` と `indieweb`、**2.8** の印が付いたキーは `doc_reading_time`（`page_actions`・`feedback` の任意拡張を含む）、**2.9** の印が付いたキーは `link_preview` と `backlinks_graph`、**2.10** の印が付いたキーは `search.hybrid` と `code_run` です。**2.11** では `layout: robots` の `content_signal`、`layout: tdmrep`、オフライン `search-vec.json` 生成（`--search-vectors` / `--emit-vectors`）、事前コンパイル CSS バンドル、機能別 CSS シート 9 件、30 言語 JS ラベルが加わります。**2.12** では `sections.html` 実行後（`.mt-summary` があればその直後）への `doc_reading_time` 挿入順の修正、クラシック Pages 互換の `SKILL.md.txt`、`modootoday-check --aaa`、`>= 2.12.0` スタータースタブ同期が加わります。**2.13** では `modootoday-stubs --image-dims`、`css: compact`、汎用 `summary:`/`sources:`、MCP `2026-07-28` + SEP-2640、WebMCP 二重バインディング、折りたたみ `c: filetree`、`backlinks_graph: global`、インライン静的 MathML、Rust ネイティブ `c:` セクションが加わります。**2.14** では `modootoday.comments` `provider: bluesky | mastodon`、決定論的 `modootoday-stubs --shortlinks`（`s/<id>/index.html`、`short_id:`、「短縮リンクをコピー」）、OpenAPI 3.2（`QUERY`、`itemSchema`、タグ階層）、A2A Agent Card v1.0（`supportedInterfaces`、`signatures`）、Rust `_data/image_dims.yml`・ネイティブ `c:` セクション連携、32 ロケール `backlinks-global` i18n が加わります。**2.15** では任意の `code_annotations`、Track B `TransformBridge` の `image_dims`/`baseurl`/`page_url`/`code_annotations` 転送、Rust 単独 `c:` セクション 5 種と `/s/<id>/` 短縮リンクリダイレクト、宣言型エッジヘッダー（`script/edge/headers.mjs`）、`layout: bot-auth`、MCP Apps `ui://` メタデータ（`script/mcp/lib/apps.mjs`）が加わります。**2.16** では任意の `code_line_numbers`、`[!code title:...]`・`[!code word:...]`、Rust 単独 `code_annotations`/`code_line_numbers`・短縮リンク整理/多言語・`pricing`/`linkcards`/`params`/`gallery` パリティ、RFC 9842 `Use-As-Dictionary`、A2A RFC 8785 JCS/JWS 検証、`modootoday-stubs --ide`、プログレッシブ CSS カルーセル、`--csl=chicago`、安全な `ipynb` 出力が加わります。**2.17** では `[!code start:N]`、`c: tabs` + `[!code title:...]` 互換性、`page_actions.open_in` の `gemini`/`grok`、任意のトラッキングなし `doc_feedback`、Rust 単独の残り静的 `c:` セクション 5 種、オフライン OpenSSL A2A JWS 検証、厳格な MCP エッジ `Origin`/`MCP-Protocol-Version`/`MCP-Session-Id` 検証が加わります。**2.18** では JS なしの `[!code collapse]`/`[!code collapse:<label>]`/`[!code collapse:end]`、diff・折りたたみ表示を除いたコピー（`extractCodeText`）、`PillarUx::FEATURE_KEYS` の更新（`code_annotations`、`code_line_numbers`、`doc_feedback`）、`dup_attrs.rb`、`rake fix`/`script/ci/fast-gate`、MCP `2026-07-28` キャッシュヒントと弱い `ETag`/`304`、CSS の `reading-flow: grid-rows`/`::target-text`、Rust 単独 `--theme-shell` の `webmcp`/`doc_feedback`/`open_in` パリティが加わります。リリースごとの追加内容は[移行とアップグレード](upgrade.ja.md#アップグレード)にあります。

| キー | 既定値 | 役割 |
|---|---|---|
| `badges` | `true` | ステータスのコードスパンをバッジで表示する。`false` ならコードのまま。 |
| `code_theme` | `theme` | コードブロックの色。テーマの色(`theme`)か GitHub の色(`github`)を選ぶ。[コードの色](customize.ja.md#コードの色)を参照。 |
| `code_annotations` | `false` | **2.15** JavaScript なし・構文保持の任意のコード行注釈（`_includes/modootoday/markdown/code/annotations.html`、Rust `TransformRequest` パリティ）。`<pre class="highlight"><code>...</code></pre>` 内の末尾コメント（`//`、`#`、`--`、`/* ... */`、`<!-- ... -->`、平文または Rouge `<span class="c...">`）から `[!code ++]`、`[!code --]`、`[!code highlight]`、`[!code focus]` を走査する。**2.16** `[!code title:<label>]`（1 行目のフレームヘッダー `.mt-code-title`）と `[!code word:<term>]`（テキストノード専用の `<mark class="mt-cw">`）、単独 Rust 設定・キャッシュ対応も追加。**2.17** `[!code start:<N>]`（`1..999999`、JS なし `data-mt-ln` + CSS `attr(data-mt-ln)`）と `c: tabs` 内の `[!code title:...]` にも対応。**2.18** JS なしの `[!code collapse]` / `[!code collapse:<label>]` / `[!code collapse:end]`（`<details class="mt-code-collapse">`）、削除行と要約文言を除いてコピーする `extractCodeText`（`code-copy.js`）、共有コーパス `test/fixtures/code-dx/cases.json`、`PillarUx::FEATURE_KEYS` での管理を追加。[コード注釈](../recipes/docs/code-annotations.ja.md)を参照。 |
| `code_line_numbers` | `false` | **2.16** フェンスコードブロック向けの任意の JS なし CSS カウンター行番号（`_includes/modootoday/markdown/code/lines.html`、Rust `TransformRequest` パリティ）。`<pre class="highlight ...">` に `mt-code-lines` を追加し、`.mt-cl::before` で選択不可の行番号を描画する（ライト・ダーク・`forced-colors: active` 対応）。[コード注釈](../recipes/docs/code-annotations.ja.md)を参照。 |
| `code_run` | `false` | **2.10** 任意のサンドボックス JavaScript コンソール実行機能（`[data-code-run]`、`content/code-run.js`）。初回読み込み時の iframe・実行はなく、実行時に `<iframe sandbox="allow-scripts" referrerpolicy="no-referrer">`（`allow-same-origin` なし）、Trusted Types `modootoday-code-run`、`3000ms` タイムアウト、`role="status"` 内の `textContent` のみの出力、停止・消去・Esc 操作を提供する。 |
| `color` | なし | **1.11** 三つの色の入力。`accent`(`#hex` の色)、`neutral`(`neutral`、`warm`、`cool`)、`contrast`(`standard`、`more`)。[ブランドトークン](../recipes/brand-tokens.ja.md#三つの色の入力)を参照。 |
| `color_scheme` | `auto` | ライト・ダークの表示。`auto` は端末に合わせ、`auto-dark`・`auto-light` は開始時の表示を、`light`・`dark` は固定の表示を決める。 |
| `components` | すべて | サイトが配信するコンポーネントの CSS と JS を絞る。 |
| `css_layers` | `false` | テーマの CSS を `@layer mt.*` で包む。 |
| `nav` | `main` | メニューを作る `_data/nav/` のファイル。`items:` がある項目はグループになる。 |
| `sidebar` | `auto` | `doc` ページのサイドメニュー。`auto` はメニューにグループがあるとき、`true` は常に表示、`false` は表示しない。 |
| `tabs_sync` | `false` | **1.13** `group:` キーが同じタブのまとまりは、常にそのページで一緒に切り替わります。`page` はタブ名が同じまとまりも一緒に切り替え、`true` はさらに読者が選んだタブをブラウザーのローカルストレージに残し、サイトの次のページでも覚えます。[タブ](../components/index.ja.md#タブ)を参照。 |
| `page_actions` | `true` | ページのコピーや Markdown 表示ができるメニュー。`false` で消える。**2.8** `{open_in: [claude, chatgpt, perplexity]}`（**2.17** で `gemini`・`grok` を追加）マップも受け付け、絶対 Markdown 版 URL を指す静的「AI で開く」リンク（`rel="noopener noreferrer" target="_blank"`、JS なし）を出力する。**2.14** `site.data.shortlinks[page.url]` の項目がある場合（`modootoday-stubs --shortlinks`、front matter の `short_id:` または URL の SHA-256）、「短縮リンクをコピー」ボタン（`page_actions.copy_short`）も表示する。**2.18** 単独 Rust `--theme-shell` でも同じ `open_in` リンク（`claude`、`chatgpt`、`perplexity`、`gemini`、`grok`）を出力する。 |
| `view_transitions` | `true` | **1.11** 対応するブラウザーでサイト内のページを移るとき画面をなめらかに切り替え、ヘッダーとサイドバーはそのまま残す。動きを減らす設定の読者には使わない。`false` で無効にする。 |
| `embed_consent` | `false` | **1.11** `true` にすると、各埋め込みが相手のサイト名を示すリンクとして表示される。フレームとそのサイトが残すものは、読者が選択したときだけ読み込む。JavaScript がなければリンクが元の URL を開く。 |
| `preset` | なし | **1.11** 5つの見た目から1つを選ぶ。どれもスタイルシートが1つ増えるだけで、サイトの `tokens` と独自のシートが引き続き優先される。[プリセット](customize.ja.md#プリセット)で比べられ、それぞれを使うスターターのデモも見られる。`studio`: 四角い角、大きく細い見出し、狭い本文の幅、テキストリンクの主な操作。`editorial`: ラテン文字のセリフ体の見出し、紙色の背景、下線付きの主なリンク。`product`: より丸い角、一段大きく太く詰まった見出し、ブランド色で塗った主ボタン。`terminal`: ラテン文字の等幅の見出し、小さな角、広い本文の幅、グレーの面。`stage`: `color_scheme` を設定していなければダークモードで始まる、太い大文字の見出し、ブランド色で塗った主ボタン。`layout: directory` のページの front matter の `preset:` とは別物で、そちらはディレクトリの種類を選ぶ。 |
| `tokens` | テーマの値 | テーマの色などのデザイントークンを変える。厳格な CSP のサイトでは[トークンブリッジ](customize.ja.md#トークンブリッジ)を使う。 |
| `tokens_dark` | テーマの値 | 同じことをダークモードだけで行う。 |
| `site_css` | なし | `[/assets/css/site.css]` のような独自のスタイルシートを、テーマのシートの後に読み込む。[ブランドトークン](../recipes/brand-tokens.ja.md)を参照。 |
| `preload` | なし | フォントなど、ブラウザーに先に取得させるファイル。`{href, as, type}` のリストで書く。 |
| `scripts` | なし | 独自の JavaScript モジュール。`script:` で名前を指定したページか、その `element`（ウィジェット）があるページだけが読み込む。[モジュールスクリプトとポスター](customize.ja.md#モジュールスクリプトとポスター)と[ウィジェット](../recipes/figures/widgets.ja.md)を参照。 |
| `search` | なし | ヘッダー検索の設定。索引する本文の量、`headings` アンカー、言語別シャード、検索語の照合方法を決める。**2.10** `hybrid: true`（既定 `false`、`data-search-hybrid="1"` 出力）を指定すると、`chrome/search/hybrid.js` を遅延読み込みしてオフライン BM25F（`k1=1.2`、`b=0.75`）と任意の `search-vec.json` コサイン類似度を組み合わせる（不在時は BM25F + バイグラム重複へフォールバック）。[検索](../recipes/search.ja.md)を参照。 |
| `webmcp` | `false` | **1.14** 実験的なオプトイン WebMCP（W3C WebML CG ドラフト、Chrome Origin Trial）。`.mt-search-form` および（**2.7**）フィルター（`filter_items`）・購読（`subscribe_updates`）・API プレイグラウンド（`api_request`）フォームに宣言型属性を付け、読み取り専用の `search_site` ツールを登録する（**2.13** `document.modelContext ?? navigator.modelContext` 二重バインディングと任意の `waitForToolsUntil`、`search.js` 遅延 import ガード拡張）。**2.18** 単独 Rust `--theme-shell` は `modootoday.webmcp` を `BuildConfig` と `SectionCtx.webmcp` へ反映する。`Permissions-Policy: tools=()` には素の GitHub Pages 外のエッジヘッダーが必要。 |
| `ai_search` | オフ | **2.5** 任意の BYO Ask-AI ファサードです（`endpoint`、任意の `max_chunks`・`model`）。既定はオフ（読み込み時 0 バイト・通信ゼロ）で、`endpoint` は認証情報や制御文字を含まない `https://` URL が必須です。[AI 検索と API プレイグラウンド](../recipes/standards/ai-search-and-playground.ja.md)を参照。 |
| `twins` | スタブ | 各ページの Markdown 版の出し方。`source` は front matter のないページを使う。[AI エージェント](agents.ja.md)を参照。 |
| `llms` | 既定 | **1.8** `llms.txt`、`llms-full.txt` と (**1.14**) セクションシャードの設定。`group_by: nav` はメニューファイルに沿ってグループ化と並べ替えを行い、`shards:` は `## Sections` の下にシャードを並べ、`optional:` は `## Optional` 節を加える。`false` でプラグイン生成を止める。[llms.txt](agents.ja.md#llmstxt)を参照。 |
| `aliases` | なし | エージェント向けの追加 URL。`md: true` は `/<page>.md` を加え、`html: true` は `/<page>.html` をリダイレクトする。[URL エイリアス](agents.ja.md#url-エイリアス)を参照。 |
| `marketplace` | なし | **1.14** Static Agent Marketplace `0.1.0-draft` ジェネレーターの設定。`source`（`skills` または `marketplace`）、`input`（例: `_marketplace`）、`base`（既定 `/.agent-marketplace/`、`/.well-known/` や `/.claude-plugin/` 配下は不可）、`pages`、`site_url`、`marketplace`、`version`、`license`、`lock` を受け取る。Jekyll の前に `modootoday-marketplace SRC --write` を実行する。[Static Agent Marketplace](agents.ja.md#static-agent-marketplace)を参照。 |
| `records` | なし | `_data` ファイルの項目ごとにページを 1 つ作る。[生成ページ](../recipes/generated-pages.ja.md)を参照。 |
| `seo` | `true` | `false` で組み込みの canonical、`hreflang`、Open Graph タグを出さない。 |
| `robots` | なし | **1.14** `{image_preview: large}` のようなサイト全体のスニペットの既定値。ページの front matter の `robots:` が優先する。[スニペットの制御](#スニペットの制御)を参照。 |
| `hreflang` | `seo` に従う | `true` なら `seo: false` でも `hreflang` リンクを残す。`jekyll-seo-tag` を使うサイト向け。 |
| `schema` | `url` があれば有効 | schema.org の構造化データを出す。`false` で無効。**2.0** では `strict` の既定が `true`（入れ子オブジェクトの問題をエラー扱い、移行中は `--no-strict-schema` や `strict: false` で無効化可）。[構造化データ](structured-data.ja.md)を参照。 |
| `languages` | なし | `[en, ko]` のようなサイトの言語コード。`hreflang` と言語メニューに使う。`hreflang` リンクには `url:` も必要。 |
| `full_languages` | なし | すべてのページを翻訳する言語(例: `[ko, ja]`)。`modootoday-check --i18n-pages` が足りない翻訳を警告する。 |
| `lists` | なし | `{link_chips: true, titled_items: true}` で、リンクだけのリストをチップに、`**タイトル**:` の項目を見出し付きの項目にする。 |
| `heading_anchors` | `false` | **1.7** `true` で、ドキュメントと投稿の `##`・`###` 見出しの末尾に、その見出し自身へのリンクを付ける。ポインターを重ねるかフォーカスすると表示され、タッチ画面では常に表示される。 |
| `zoom` | `false` | **1.13** `true` にすると、段落や図に単独で置いた写真やスクリーンショットを読者がポップオーバーで大きく開けます。スクリプトは使いません。front matterの `zoom:` でページごとに決められます。[図](../components/index.ja.md#図)を参照。 |
| `language_switcher` | なし | 言語メニューを `header`(地球儀ボタン)か `footer`(言語名の一覧)に表示する。 |
| `translation_lag` | `false` | **1.14** `source_rev` が `_data/source_revs.yml`（`modootoday-stubs --source-revs` が生成）より古い翻訳ページに警告注記（`data-nosnippet`）を表示する。[サイトを翻訳する](translate-site.ja.md)を参照。 |
| `versions` | なし | **1.20** 任意のバージョン別ドキュメント: `{current, list, switcher, noindex_older, search_older}`。各 `list` 項目は `{id, path}` と任意の `label`、`status`（`current`、`maintenance`、`eol`、`preview`）、`nav`（バージョン別 `_data/nav/<name>.yml`）を受け取ります。ヘッダー・サイドバー切り替え、現行以外の `data-nosnippet` 案内、旧版の既定 `noindex` とサイトマップ除外、スコープ付き `search.json`（`include.version`）を追加します。 |
| `og_image` | なし | **1.7** (マップの形) リンクプレビューの既定の画像。パス、または画像の代替テキスト(`og:image:alt`)とサイズを加える `{path, alt, width, height}`。ページの `image:` が優先し、次に hero の画像かポスター。ページの `image.alt` か `image_alt` がその画像の代替テキスト。 |
| `feed` | `/feed.xml` があればオン | **1.13** すべてのページの head にサイトのフィード(`/feed.xml`、またはフィードがある言語のページでは `/<lang>/feed.xml`)を Atom として、`layout: podcast-feed` のページなら RSS としてリンクし、`category` も `tag` もないブログ一覧に購読リンクを加える。フィードのファイルは書かない。フィードは `layout: feed` の `feed.xml` ページがプラグインなしで書く([著者とフィード](../layouts/blog-news/index.ja.md#著者とフィード)を参照)。そのページと `jekyll-feed` はどちらも `/feed.xml` を書くので、一方だけを使う。未設定ならそのページがビルドにあるときにリンクし、`true` なら常に、`false` ならリンクしない。 |
| `logo` | なし | `brand` でサイト名の前にテーマのマークを、パスを指定するとその画像を表示する。 |
| `favicon` | なし | `brand` でテーマのマークを、パスを指定するとそのアイコンをサイトのアイコンにする。 |
| `pwa` | オフ | **1.7** `enabled: true` でサイトのタイトル、`theme_color`、ブランドのマークから作るウェブアプリマニフェストをリンクし、ブラウザーがサイトをインストールできるようにして、オフラインで読むためのサービスワーカーを登録します。`precache:` には追加で保存するサイトのパスを書きます(ページは front matter の `pwa: precache` で自分を加えられます)。`shortcuts:` と `screenshots:` はアプリアイコンのメニューとインストールダイアログの画像を加えます。`push:`（**1.20**）は `c: push` と組み合わせる任意の BYO Web プッシュ（`vapid_public_key`、`subscribe_url`、任意の `unsubscribe_url`）を加えます。`enabled: kill` は自分を取り除くワーカーを出します。[インストールできるサイト](../recipes/pwa.ja.md)を参照。 |
| `header` | `{compact_title: true}` | `compact_title: false` でスマートフォンでもロゴの横にサイト名を表示する。 |
| `csp` | なし | `strict` で、最初の描画前に動くテーマのスクリプトをインラインではなくファイルから読み込む。 |
| `asset_version` | `theme` | テーマのファイル URL の `?v=` に付ける値。`theme` はバージョン、`build` はコミットまで、`hash`（**2.0** ESM、**2.2** CSS）は `_data/esm_manifest.json` と `_data/css_manifest.json` のファイル単位ハッシュ（`theme` へフォールバック）、`false` は何も付けない。[パフォーマンス](performance.ja.md#バージョン付きアセット-url)を参照。 |
| `viewport_fit` | `cover` | `auto` でスマートフォンのノッチを避けてページを描く。[アクセシビリティ](accessibility.ja.md#設定)を参照。 |
| `theme_color` | ページ背景 | ブラウザーのバーの色。`"#hex"` 1 つ、`{light: "#hex", dark: "#hex"}`、または出さないなら `false`。 |
| `edit_url` | なし | **1.7** 「このページを編集」リンクの URL の先頭部分。末尾は `/`。`auto` なら GitHub Pages がビルドするリポジトリー、ブランチ、フォルダーから作ります(下記)。 |
| `doc_feedback` | `false` | **2.17** 任意の JS なし・トラッキングなしドキュメントフィードバックバー（`<aside class="mt-feedback">`、`_layouts/doc.html` の `page-meta.html` 直前、印刷時非表示）。既定は `false`（出力変更なし）。`false`、`true`（`repo` も `url` もなければ警告）、または `{repo: "owner/repo", labels: [...], url: "https://..."}`（`.`/`..` 除外の厳格な `owner/repo`、ユーザー情報・空白・制御文字なしの HTTPS URL、ラベル最大 10 件 x 50 文字）を受け付ける。ページごとの `doc_feedback: false` で非表示にできる。**2.18** 単独 Rust `--theme-shell` でも同じ `.mt-feedback` を出力し、`PillarUx::FEATURE_KEYS` に `doc_feedback` が含まれる。 |
| `feedback` | オフ | **1.7** ページ下の一行を作るマップです(例は head と SEO にあります)。`issues` は `auto`、`https://github.com/OWNER/REPO/issues` のようなリポジトリーの issue の URL、または `false` で、問題を報告するリンクを加えます。`helpful` は `true` か `false` で、`true` ならページが役に立ったかを尋ねる二択の質問を加え、`issues` が必要です。`discuss` はリポジトリーの Discussions ページのような http(s) の URL で、そこへのリンクを加えます。`labels` は事前入力する issue に付けるラベル名のリストです。**2.8** トラッカーなしの段階的 JSON フィードバック用 `endpoint:`（`https://` 専用、`issues:` なしでも `helpful: true` 可）と `comment:`（`true` または `false`）も受け付けます（`feedback.js`、静的リンクは JS なしフォールバックとして維持）。front matter の `feedback: false` でそのページから隠します。 |
| `analytics` | オフ | **2.2** 任意の Cookie レス解析です（`provider: plausible\|umami\|cloudflare`、任意の `src`・`integrity`。Plausible は `domain`、Umami は `website_id`・`src`、Cloudflare は `token`）。外部 `https://` スクリプトは `crossorigin="anonymous"` と SRI `integrity` を必須とし、セルフホストの `/...` パスは `crossorigin` なしで `relative_url` を使います。[解析、フォーム、コードプレビュー](../recipes/standards/analytics-forms-preview.ja.md)を参照。 |
| `indieweb` | オフ | **2.5** 任意の IndieWeb・Fediverse メタデータです（`fediverse_creator` `@user@host`、HTTPS 専用 `webmention` URL、任意の `h_card: true`）。未設定時は出力せず、設定時のみ `<meta name="fediverse:creator">` と `<link rel="webmention">` を出力します。[IndieWeb・スライド・対話型チャート](../recipes/media/indieweb-slides-and-charts.ja.md)を参照。 |
| `comments` | オフ | **1.16** オプトインのクリック読み込み式コメントファサードです(`provider: giscus`、`repo: OWNER/REPO`、`repo_id`、`category`、`category_id`、任意で `mapping`、`strict`、`reactions_enabled`、`emit_metadata`、`input_position`、`lang`、`theme`、`discussion_url`)。**2.14** スクリプトなしの `provider: bluesky`（任意で `bluesky_handle`、`discussion_url`；ページ別に `bluesky_uri` または `comments_url`）と `provider: mastodon`（任意で `mastodon_host`、`discussion_url`；ページ別に `mastodon_url` または `comments_url`）にも対応し、初期読み込み時のスクリプト・通信はゼロで、クリック時のみ `createElement`/`textContent` で描画します。`post` と `news-article` では `comments: false` でない限り表示され、通常の `doc` では `comments: true` のときだけ表示されます。`giscus` は厳格な CSP で `script-src https://giscus.app` と `frame-src https://giscus.app` の例外が必要です。[CSP](../recipes/csp.ja.md#コメント)を参照してください。 |
| `build_link` | `false` | **1.7** `true` なら、サイトをビルドしたコミットを「[commit] からビルド」と表示し、GitHub のそのコミットにリンクします。 |
| `build` | `false` | **2.6** 任意のデュアルトラックビルドエンジンです（`true` または `{index, nav_cache, diff_cache, markdown: kramdown\|native, transport: auto\|ffi\|cli, library, binary, strict}`）。事前計算 `_data/build_index.json`、`baseurl` 対応 `NavCache`、安全なページ単位差分キャッシュと全 `page.output` `OutputCache`（`.jekyll-cache/jekyll-theme-modootoday/v1/pages/`）、任意のネイティブ `Fiddle` FFI（`jekyll_modootoday_transform_html` を含む）または `jekyll-modootoday` CLI に対応します。**2.7** では純粋安全 Rouge 構文ハイライト、`flat_urls` `shard_depth`（`0..=2`）、Search v2 シャード（`emit_search`）、`watch`、`jekyll-modootoday-native`、4 ターゲットリリースアーカイブ（`+ windows-x86_64`）が加わります。**2.15** では Track B の `TransformBridge` が HTML に `<img ` を含む場合に `_data/image_dims.yml` で起動し、`image_dims`、`baseurl`、`page_url`、`code_annotations` を `jekyll_modootoday_transform_html` に転送するよう修正し、単独 Rust エンジンに `filetree`、`details`、`quote`、`cta`、`timeline` と `/s/<id>/` 短縮リンクリダイレクトを追加します。**2.16** では単独 `BuildConfig` に `code_annotations`・`code_line_numbers`（設定読み込み・キャッシュダイジェスト・無効化）、`prune_shortlinks`、再帰 `%252e%252e` デコード拒否、9 ロケール短縮リンクリダイレクト、ネイティブ `pricing`/`linkcards`/`params`/`gallery` `c:` レンダラー（`standalone/sections_showcase.rs`）を追加します。**2.17** では単独セクションレンダラーを `standalone/sections/` 配下に整理し、残り 5 種の静的 `c:` コンポーネント（`install`、`subscribe`、`tabs`、`accordion`、`split`）と任意の `subscribe_action`・`subscribe_method`・`subscribe_field`・`tabs_sync` 設定・ダイジェスト項目を追加します。[印刷・学術変換・規模ベンチマーク](../recipes/standards/print-academic-and-scale.ja.md#4-デュアルトラックビルドエンジンとネイティブワークスペース)を参照。 |
| `archive` | なし | `{tags: /tags/, categories: /categories/}` のようなタグ・カテゴリーページの URL。記事フッターのリンク先になる。[記事とアーカイブ](../reference/api.ja.md#記事とアーカイブ)を参照。 |
| `mermaid` | 無効 | ```` ```mermaid ```` ブロックを図として描く。[図と数式のローダー](../recipes/figures/loaders.ja.md#組み込みローダー)を参照。 |
| `diagrams` | `{dir: /assets/diagrams/, dark: true, source: details}` | [静的な Mermaid の図](../recipes/figures/math-diagrams.ja.md#静的な-mermaid-の図)の SVG を置く場所、ダークモード用の SVG があるかどうか、Mermaid のソースをページに残すかどうかを決める。 |
| `math` | 無効 | ```` ```math ```` と `$$` のブロックを ブラウザーの KaTeX で描画する。`mode: static` なら `_data/math` にコミットした MathML を表示する。[数式と図](../recipes/figures/math-diagrams.ja.md#静的な数式)を参照。 |
| `external_links` | なし | `new_window: true` で、ほかのサイトへのリンクを新しいウィンドウで開く。[新しいウィンドウで開くリンク](#新しいウィンドウで開くリンク)を参照。 |
| `blog` | なし | `per_page` などのブログ設定。[ブログとニュース](../layouts/blog-news/index.ja.md#設定)を参照。 |
| `authors` | `true` | `false` で記事と記事カードの署名を隠す。著者のデータは `_data/authors.yml` に残す。 |
| `news` | なし | トップページの `sections:` などのニュース設定。[ブログとニュース](../layouts/blog-news/index.ja.md#設定)を参照。 |
| `css` | `split` | `split` はページが使う CSS だけを、`bundle` はすべてを含むシート 1 つを読み込む。（**2.13**）`compact` はコア、`modootoday-components.css`、任意のレイアウトバンドル、およびセクションシートを使うときだけ `modootoday-sections.css` を読み込む。 |
| `banner` | なし | **1.7** `{text: "…", url: /path/, link: "詳しく"}` で、すべてのページにお知らせバーを表示する。`text` がないとき、`release: latest` はビルド時に `site.github` からリポジトリーの最新リリースを知らせ(バージョンを入れた「X.Y.Z を公開しました。」と「新機能」リンク。タグの先頭の `v` は除く)、GitHub Pages の外では `latest_release` がある `github:` マップから読む(例は head と SEO にある)。`release: {version, url}` は指定した値で同じバーを作る。マップを別の設定ファイルに置いたときは、チェッカーにも一緒に渡す(`modootoday-check --config=_config.yml,<ファイル>`)。 |
| `print` | `false` | **1.7** `true` で、印刷のときだけ読み込む印刷用スタイルシートを加える。ヘッダー、メニュー、バナー、更新のお知らせ、インストールのセクション、ページ下のリンクを除き、白地に黒で印刷し、タブのパネルをすべて印刷し、リンクの後にアドレスを付け、図・コード・表をページの境目で分けない。`details`、アコーディオン、FAQ の項目は、読者が先に開かなければ要約だけを印刷する。**1.21** マップ `{size: A4|Letter, footer: "..."}`（`size` 既定 `A4`、改行のない 1 行 `footer`）を指定するとページ分割拡張が有効になる。ページの `print: workbook`・`paper`（`paper` は `author:`/`authors:` と任意の `affiliations:`・`keywords:` に対応）、セクションの `print: false`（画面のみ）・`only`（印刷のみ。HTML と Markdown 版に残るため機密は不可）・`{break: none}`・`{page: landscape}`、`details`/FAQ の展開印刷、スタイル指定ページの `---` 改ページを扱い、既存の `print: true` の出力は変わらない。**1.22** `print` が有効なとき（`true` またはマップ）、`page-actions` メニューに「印刷 / PDF で保存」ボタンも出る（`print.js`、`data-mt-print-act`、Markdown 版がなくても動作、JS や `window.print` がなければ非表示）。**1.23** マップは 1行の `header: "..."`（表紙では非表示、`footer` と同じエスケープ規則）と `pdf: true`（`>= 1.23.0` スターターワークフローの 2パス PDF ビルドを有効化）も受け付け、ページは `tables: [{index, caption}]`（`mt-t` カウンターのセマンティック `<caption>`）と `print: workbook` の表紙メタデータ（`edition:`、`date:`、`author:`/`authors:`）に対応します。[印刷と PDF の移行](../recipes/print-migration.ja.md)を参照してください。 |
| `back_to_top` | `false` | `true` ですべてのページの末尾に「先頭へ戻る」リンクを追加する。 |
| `backlinks` | `false` | **1.24** `true` で `site.pages` と `site.posts` のビルド時バックリンク一覧を出力する（JS なし、厳格な CSP 準拠）。 |
| `backlinks_graph` | `false` | **2.9** `true` で任意の放射状 SVG バックリンクグラフを描画する（最大 24 ノード、`createElementNS`、`innerHTML`・インラインスタイルなし、`backlinks: true` 必須）。**2.13** `"global"` は動的 import の `backlinks-global.js` で上限 120 ノードのサイト全体グラフ（ライブフィルター、セマンティックフォールバック一覧）を出力する。 |
| `link_preview` | `false` | **2.9** `true` で `search*.json` を再利用した `doc` ページ内部リンクの遅延ホバー/フォーカスポップオーバーを表示する（ネイティブ `popover="manual"`、CSS のみで配置、`innerHTML`・インラインスタイルなし）。 |
| `doc_reading_time` | `false` | **2.8** `true` で `doc` ページに読了時間を表示します（韓国語 400 文字/分の補正に対応し、`post`・`news-article` のヘッダーとは重複しません）。**2.12** `sections.html` 実行後（`.mt-summary` があればその直後、なければ `</h1>` の直後）に挿入し、`.mt-hero-lead`・`.mt-hero-plain`・`<h1>` -> `.mt-summary` の隣接関係を保ちます。 |
| `reading_progress` | `false` | **1.13** `true` にすると、スクロールに合わせて伸びる細いバーをウィンドウ上端に加えます。CSS だけで描き、スクリーンリーダーには見えません。front matterの `reading_progress: false` で 1ページだけ止められます。[読み進み表示](accessibility.ja.md#読み進み表示)を参照。 |
| `content_visibility` | `false` | **1.13** `true` にすると、長いページの画面外のセクションは読者が近くまでスクロールするまでブラウザーが描画を省きます。[長いページ](performance.ja.md#長いページ)を参照。 |
| `loading` | `false` | `true` で、独自スクリプトのためにスピナーとスケルトンのスタイルを全ページで読み込む。 |
| `showcase` | 無効 | `{enabled: true, style: bar, starter:, docs_url:, use_url:}`: スターターのデモのビルドに、テーマのドキュメントへ戻るバー(`style: pill` なら浮かぶピル)を表示する。デモ専用の設定ファイルに書く。[スターターのデモのショーケース](../reference/showcase.ja.md)を参照。 |
| `chart` | 無効 | `{enabled: true, src:, integrity:}`: 表の直前に `chart:<type>` だけの行を置くと、その表がグラフの figure になり、サイトの Chart.js(`src`)が描画する。[グラフ](../recipes/figures/charts.ja.md)を参照。 |
| `subscribe` | なし | `{action: https://…}`: `c: subscribe` のメールフォームが登録を送る先。 |

`modootoday-check` はすべてのキーを検証します。安定した名前の一覧は[公開 API](../reference/api.ja.md)にあります。

### いくつかのキーの詳細

- `color_scheme`: `auto-dark`・`auto-light` は切り替えボタンを残し、読者の選択を記憶します。`light`・`dark` には切り替えボタンがありません。開始時の配色は HTML に書き出されるので、ちらつきません。
- `components`: `lists`・`bleed`・`terminal`・`visual`・`filter`・`table`・`table-stack`・`showcase` は常に含まれます。そのシートは `lists:` または `hero: {checks: true}`、`bleed:`、`chrome: terminal`、`script:` または `poster:`、`filter:` または `filter_text:`、`modootoday.showcase` で有効にしたページか、本文に表があるページにだけ読み込まれます。リストを絞るときに SVG 図のスタイル(ダークトーン、横スクロール、静的な数式を囲む領域も含む)を残すには `figure` と一緒に `figure-svg` を、静的な Mermaid の図のライトとダークの切り替えを残すには `diagram` を入れてください。
- `nav`: 前後のページへのリンクはこのファイルの順序(グループ自体のページ、次にその項目)に従います。このファイルがないとき、ヘッダーは `_data/navigation.yml` の `main`、次に `header_pages`(minima と同じページパスの一覧)、次に、HTML ページが 100 以下のサイトでは `title` のある最上位のページ(`/about/` など)をすべて読みます(`nav_order` が先、次にタイトル順。`nav: false` または `nav_exclude: true` のページは除く)。`nav: false` は最後の一覧を止めます。
- `sidebar`: 64rem より狭い画面では本文の上の折りたたみメニューになります。front matter の `sidebar: false` でそのページだけ隠せます。
- `page_actions`: Markdown 版があるページに「Markdown で表示」「ページをコピー」「AI 向けにコピー」(出典 URL のあとに Markdown)のメニューが出ます。`modootoday.print` が有効なときは Markdown 版がないページでも「印刷 / PDF で保存」が出ます。`site.data.shortlinks[page.url]` の項目がある場合（**2.14**、`modootoday-stubs --shortlinks` と任意の front matter `short_id:` で生成）、「短縮リンクをコピー」も出ます。front matter の `page_actions: false` はそのページだけ消し、完全に外すなら `components` から `page-actions` を除きます。
- `search.palette`、`schema.strict`、`layout: speculation-rules`: このドキュメントサイト（`docs/_config.yml`、`docs/speculation-rules.json`）で実際に有効にしている **1.17**/**1.19** の任意機能です。
- `tokens`, `tokens_dark`: 値はインラインの `<style>` に書き出されます。
- `site_css`, `preload`: `site_css` のシートにはテーマのシートと同じ `?v=` クエリが付きます。`preload` の `href` はサイトパス、`as` は `font`、`image`、`style`、`script`、`fetch` のいずれかです。フォントと fetch には `crossorigin` が付き、`?v=` クエリは付きません。front matter の `site_css:` と `preload:` はそのページだけに追加します。
- `scripts`: 各項目はサイトパスで書いた `{src, css, preload, element}` です。`src` は `.js` ファイル、`css` はシート、`preload` は `modulepreload` するモジュール、`element` はモジュールが定義するカスタム要素（ハイフンを含む小文字、`mt-` で始まらない、要素ごとに項目は一つ）で、`c: widget` と `widget:` がページに置きます。
- `aliases`: スタブは `modootoday-stubs --aliases` が書き、`modootoday-check --aliases` が確認します。`twins: source` とは `md` を併用できません。
- `records`: セットごとに `{data, key, dir, permalink, layout, title, description, facts, labels, body, lang}` を指定します。ページは `modootoday-stubs --records` が書き、`modootoday-check` が確認します。
- `schema`: グラフの設定は `publisher`、`search_url`、`layouts`、`faq` です。
- `languages`: ヘッダーのサイト名は、その言語のホーム(`/<lang>/`)があればそこにリンクします。
- `lists`: 通常のセクションとページで、リンクだけのリストは `ul.mt-chips` に、`**タイトル**:` で始まる項目は `strong.mt-item-title` になります。任意のシート `lists` がこれらと `hero: {checks: true}` を整え、使うページにだけ読み込まれます。
- `heading_anchors`: リンクは見出しの中、テキストの後に付く `a.mt-anchor` で、名前はページの言語の「セクション「[見出し]」へのリンク」です。スクリプトは要りません。コンポーネントセクション(`c:`)の見出しはそのままで、目次、検索、Markdown 版も変わりません。`components` のリストを使うときは `anchor` を入れると残ります。任意のシート `anchor` がリンクを整え、使うページにだけ読み込まれます。
- `language_switcher`: 各リンクはこのページの翻訳、なければその言語のトップページに移動します。ヘッダーのメニューの地球儀ボタンは現在の言語コード（`EN`。一覧の 2 つの言語が同じ基本コードなら `ZH-CN` と `ZH-TW`）を表示し、言語数によらず幅が一定で、言語が 2 つ未満なら表示しません。メニューは JavaScript なしで開き、`menu.js` が Esc、矢印キー、外側のクリックで閉じる動作を加えます。
- `logo`, `favicon`: `brand` のマークは `currentColor`(`brand` トークンなのでライト・ダークに追従)で描きます。`brand` のロゴは、文字が読めない 48 px 未満では文字のない六角形で描きます。独自のロゴ画像は装飾扱い(`alt=""`)です。別のロゴを描くには `modootoday/brand/logo.html` を上書きします。`brand` のファビコンは SVG、32px PNG、Apple タッチアイコンをリンクします。
- `header`: 画面の幅が 30rem(480px)より狭いと、`logo` のあるサイトはヘッダーにロゴだけを表示します。スクリーンリーダーはサイト名をそのまま読み上げます。`logo` がなければ名前は常に表示されます。
- `diagrams`: ページは front matter の `diagrams:` に、```` ```mermaid ```` フェンスごとに項目を一つずつ並べます。`dir` はサイトのパスです。`dark: false` なら図ごとに SVG を一つ使い、ほかの `.svg` の図と同じように暗くします。`source: none` ならフェンスは HTML から外れます。
- `mermaid`, `math`: 設定は `{enabled: true, src:, integrity:, theme: auto}` と `{enabled: true, engine: katex, src:, css:, integrity: {js:, css:}, auto_render_src:, auto_render_integrity:, inline: false}` で、ブロックのあるページでだけ読み込みます。`src` はバージョンを固定した https URL と SRI の `integrity` ハッシュ、またはサイト内のパスです。`inline: true` なら `$…$` も描画します。`base: /assets/vendor/katex/` は、KaTeX の `dist/` フォルダーを自分でホストするときに `src`、`css`、`auto_render_src` の代わりになります。`mode: static`（既定は `client`）はスクリプトを読み込まず、各ブロック（**2.13**: コード・`$$` ブロック・`\$`・通貨表記の外にある 1 行 `$…$` インライン数式を含む）を `_data/math/<key>.yml` の対応項目に置き換えます。このファイルは `modootoday-check SRC --math` が一覧にし、`script/figures/math.mjs` が書き出します。`enabled`、`src`、`integrity` は不要で、`enabled: false` で無効になります。CDN を使うと `script-src`(数式は `style-src` と `font-src` も)にそのオリジンが加わり、訪問者の IP アドレスが CDN に送られます。
- `chart`: `src` は Chart.js 4(`dist/chart.umd.min.js`)で、URL と `integrity` の規則は同じです。Chart.js とテーマのグラフモジュールはグラフのあるページでだけ読み込みます。`src` がなければグラフは表のままです。
- `banner`: バーはスキップリンクの下に表示されます。
- `loading`: Markdown でスピナーやスケルトンを使うページは、シートを自動で読み込みます。

## 新しいウィンドウで開くリンク

新しいウィンドウで開く動作は、明示的に有効にしたときだけ働きます。リンクごと、または外部リンク(サイトの `url:` で始まらないリンク)全体に設定できます。

```yaml
# _config.yml: 外部リンク全体
modootoday:
  external_links:
    new_window: true
    icon: true        # false で矢印を隠します
```

```yaml
# リンクごと: ナビ、カード、ボタン、リンクカード、ディレクトリ項目、料金プランのボタン、フッターのリンク
- {title: "ステータスページ", url: "https://status.example.com", new_window: true}
- {title: "フォーラム", url: "https://forum.example.com", target: _blank}
```

```markdown
[リリースノート](https://github.com/modootoday/jekyll-theme-modootoday/releases "new-window")
```

こうしたリンクには `target="_blank"`、`rel="noopener noreferrer"`、CSS で描いた小さな矢印、そしてスクリーンリーダーが `aria-describedby` で読み上げる非表示の案内（「新しいウィンドウで開きます」、ページの言語に翻訳）が付きます。スクリプトは使わないので、厳しいコンテンツセキュリティポリシー（CSP）でもそのまま動きます。サイト設定を有効にしていても、リンクに `new_window: false` を書くとそのリンクは同じウィンドウで開きます。

## head と SEO

`url:` を設定すると、すべてのページに canonical リンクと Open Graph タグが付きます。プラグインは要りません。ホームページと、タイトルがサイトタイトルと同じページは、`<title>`、`og:title`、JSON-LD のページ名にサイトタイトルを 1 回だけ書きます。ほかのページは「ページ · サイト」です。`languages:` と `url:` を設定すると、複数の言語にあるページが `hreflang` で互いにリンクします。`hreflang` リンクには完全なアドレスが必要なので、`url:` がなければ作られません。投稿(post)は共通の `ref:` か `translation_key:` で組になり、なければファイル名で組になります。サイトの言語の `2026-10-01-release.md` と `lang: ja` の `2026-10-02-release-ja.md` が 1 組です。`og:locale` は地域まで書きます(`en_US`、`ja_JP`。`pt-BR` のように地域のあるコードはそのまま)。`og:locale:alternate` はページのほかの言語を並べます。`_config.yml` に `url` がなければ GitHub Pages が補います。それ以外のビルドでは設定してください。サイトマップは GitHub Pages が許可するプラグイン（`jekyll-sitemap`、1.x では既定）を使う任意機能です。プラグインなしで相互 `xhtml:link` hreflang、`<image:image>`、`noindex`・多言語エラーページの自動除外を使いたい場合は `layout: sitemap` のスタブ（`sitemap.xml`）を置いてください。Atom フィードにはプラグインが要りません(上の `feed` キー)。

```yaml
url: https://example.github.io
modootoday:
  languages: [en, ko]
  edit_url: https://github.com/OWNER/REPO/edit/main/docs/
plugins: [jekyll-remote-theme, jekyll-sitemap]
```

フィードバックの行はマップを取り、どのキーも省略できます。

```yaml
modootoday:
  feedback:
    issues: auto        # または https://github.com/OWNER/REPO/issues、または false
    helpful: true       # true か false。issues が必要
    discuss: https://github.com/OWNER/REPO/discussions
    labels: [docs, feedback]
```

フィードバックのリンクは事前入力した GitHub のフォームを開きます。issue のタイトルはページのタイトルで(二つの答えでは前に "Helpful: " か "Not helpful: " が付きます)、本文はページの URL です。テーマはスクリプトを加えず、何も送りません。読者がクリックするまでブラウザーはリクエストせず、issue を作る前に GitHub がサインインを求めます。ラベルは読者がそのリポジトリーでラベルを付けられるときだけ付き、存在しないラベルは無視されます。

`edit_url: auto`、`build_link: true`、`feedback.issues: auto` は `site.github` を読みます。GitHub Pages はビルドするリポジトリーからこの値を埋め、リポジトリーやコミットがわからなければリンクを省きます。ほかの環境では `jekyll-github-metadata` プラグインを使うか、`_config.yml` に `repository_url`、`source: {branch, path}`、`build_revision` を書いた `github:` マップを置くと、その代わりになります。どれもなければ `modootoday-check` が警告します。`edit_url` に URL を直接書けば、常に `auto` より優先されます。GitHub Pages がリポジトリーの Pages 設定を読めないとき(GitHub の外でのビルドやトークンなしのビルド)、`source` はルートの `gh-pages` か `master` ブランチになるので、その場合は URL を直接書いてください。

GitHub Pages の外では、`github:` マップを次のように書きます。`source.path` はリポジトリー内でサイトがあるフォルダーで、先頭にスラッシュを付け、末尾には付けません。ルートは `/`、`docs` フォルダーは `/docs` です。キーはすべて任意で、値がないリンクは省かれます。

```yaml
github:
  repository_url: https://github.com/OWNER/REPO
  source:
    branch: main
    path: /docs  # リポジトリーのルートは /
  build_revision: 0123456789abcdef0123456789abcdef01234567  # build_link 用の完全なコミット SHA
  latest_release:  # banner: {release: latest} 用
    tag_name: v1.2.0
    html_url: https://github.com/OWNER/REPO/releases/tag/v1.2.0
```

代わりに `jekyll-seo-tag` を使うなら、`seo: false` にして jekyll-seo-tag の `seo` タグを `_includes/head-custom.html` に入れます。front matter の `last_modified_at:` でページに日付を表示でき、[`modootoday-stubs --last-modified`](#git-から最終更新日を記録する) が git からこの値を書きます。パンくずリストの最初の項目は、ホームページの front matter に `short_title:` があればそれを、なければ `title` を表示します。厳格な Content Security Policy については [CSP](../recipes/csp.ja.md) を参照してください。

### スニペットの制御

ページは front matter の `robots:` で、検索結果での引用のされ方を決めます。テーマはこの値と `noindex: true` をまとめて `<meta name="robots">` を 1 つ出力し、どちらもなければタグを入れません。出力するのは検索エンジンが文書化しているディレクティブだけです。`noindex`(または `index: false`)、`nofollow`、`noimageindex`、`notranslate`、`indexifembedded`、`none`、`all`(それぞれ `true` で出力)、`nosnippet`、`max_snippet`(文字数。`0` はスニペットなし、`-1` は無制限)、`max_image_preview`(`none`、`standard`、`large`)、`max_video_preview`(秒。`-1` は無制限)、`noarchive`、`unavailable_after`(日付)です。Google の AI による概要と AI モードも同じ制御に従います。`noai` のように、どの検索エンジンも文書化していないキーや値は `modootoday-check` が報告します(adr:modootoday/20261217004808)。

```yaml
---
title: Release notes
robots: {max_snippet: 160, max_image_preview: large, unavailable_after: 2027-06-30}
---
```

フォルダー内のすべてのページに使うなら、このマップを `defaults:` に書きます。サイト全体には `modootoday.robots.image_preview`(`none`、`standard`、`large`。既定値は未設定)を指定でき、ページが `robots.max_image_preview` で上書きするか `false` で消さない限り `max-image-preview:<値>` を出力します。ページの一部だけをスニペットから外すには、`sections:` の項目に `nosnippet: true` を書くと、その `<section>` に `data-nosnippet` が付きます。本文の外にあるテーマの UI(翻訳の案内、ショーケースのバナー、ページ操作とフィードバック、サイドバー、目次)も `<span>`、`<div>`、`<section>` 要素に `data-nosnippet` を付けます。ページ本文は素の Markdown なので、この属性を直接書くことはできません。

### 要約と出典

回答エンジンと、ざっと読む読者を助ける front matter のキーが二つあります。`summary:` は一行の答えで、対応するすべてのコンテンツレイアウト（**2.13**: `doc`、`project`・`case-study`・`job`・`event`・`episode`・`record` を含む `detail`、`directory`、`reference`、`course`、`book`、`changelog`、`glossary`、`roadmap`、`feature`、`download`、`pricing`、`legal`。`answer.rb` の `SUPPORTED` は `status` も含む）のヘッダーの下に「要約」というラベルの付いたブロックとして表示されます。`sources:` はページが根拠にした資料の一覧で、ページの末尾（詳細・機能 CTA の前）に番号付きの出典セクションとして表示されます。各項目は `{title, url}` のマップ（URL が `http(s)` のアドレスかサイトのパスならタイトルにリンクが付きます）か、ただの文字列です。本文にすでに `mt_mark_summary` や `mt_mark_sources` がある場合は重複出力しません。どちらもエスケープされ、テキストとして表示されます。要約は JSON-LD の `abstract`、出典は `citation` にもなり、ページの Markdown 版と `llms-full.txt` は要約の引用行で始まり、出典の一覧で終わります。ニュース記事はこれまでどおり末尾の注記に `sources:` を表示し、`citation` としても出力するようになりました。`modootoday-check` はテキストでない要約を報告し（300 文字を超えると警告）、文字列か正しい `url` のあるマップの一覧でない出典を報告します（adr:modootoday/20261217053059）。

```yaml
---
title: Install the theme
summary: Add the gem to your Gemfile, set theme in _config.yml and build; GitHub Pages users set remote_theme instead.
sources:
  - {title: GitHub Pages dependency versions, url: "https://pages.github.com/versions/"}
  - {title: Install the theme, url: /guides/install/}
  - Jekyll documentation, "Themes", 2026
---
```

検索エンジンがページを表示するのにこれらのキーは必要なく、Google は AI 機能に特別なマークアップは要らないとしています。生成エンジンの研究では、出典の明記、引用、数値が AI の回答でのページの見え方を高めたため、これらのキーはそうした書き方を助けます。

### robots.txt と AI クローラー

サイトのルートに `layout: robots` の `robots.txt` スタブを置くと、front matter からファイルを作ります。`ai:` で AI クローラーの方針を選びます。

| `ai:` の方針 | 拒否するクローラー |
| --- | --- |
| `allow-all`(既定値) | AI クローラーを書きません。 |
| `block-training` | 学習データを集めるクローラー: `GPTBot`、`ClaudeBot`、`Google-Extended`、`Applebot-Extended`、`CCBot`、`meta-externalagent`、`Amazonbot`、`Bytespider`、`AI2Bot`、`Webzio-Extended`。 |
| `block-all-ai` | それらに加えて、AI 検索と回答のクローラー、ユーザーが始める取得: `OAI-SearchBot`、`ChatGPT-User`、`Claude-SearchBot`、`Claude-User`、`PerplexityBot`、`Perplexity-User`、`meta-externalfetcher`、`Amzn-SearchBot`、`Amzn-User`。 |

`ChatGPT-User`、`Perplexity-User`、`meta-externalfetcher`、`Amzn-User` のようにユーザーが始める取得は、運営者自身が述べるとおり robots.txt に従わないことがあります。robots.txt は依頼であり、強制ではありません。どのプリセットも Googlebot と Applebot は拒否しないので、検索結果は変わりません。AI 検索のクローラーを拒否すると、そのサービスの回答にサイトが出なくなることがあります。`disallow:` にはどのクローラーにも取得させないパスを、`sitemaps:` にはサイトマップのパスか URL を書きます(`jekyll-sitemap` プラグインがあれば既定値は `/sitemap.xml`、出さないなら `false`。パスには `url:` が必要で、そのために行が出ないと `modootoday-check` が警告します)。本文に書いた内容は末尾に加わります(adr:modootoday/20261217005009)。

```yaml
---
layout: robots
ai: block-training
usage_ai_training: true
content_usage: {train_ai: "n", search: "y"}
schemamap: /schemamap.xml
disallow: [/drafts/]
---
```

**1.14 AI 利用ポリシー設定（`adr:modootoday/20261219144502`）:** `modootoday.robots` は Bing の 2027 年 2〜3 月 `NOARCHIVE` 移行に向けて `bing_grounding`（`allow`、`disallow`、`disallowextended`）と `bing_training`（`disallow`）も受け付けます（ページの front matter `robots:` で上書き、`false` で抑制可能）。`layout: robots` は `block-training` と `block-all-ai` で既定で `User-agent: __usage_ai-training` を出力し（`usage_ai_training: true|false` で制御）、任意の IETF `aipref` `content_usage:`（`train_ai`、`ai_use`、`search` に `"y"`/`"n"`）と NLWeb スキーマフィード用の `schemamap:` に対応します。HTTP `Content-Usage` レスポンスヘッダーには素の GitHub Pages 外のエッジプロキシが必要です。

クローラーが読むのは `https://example.com/robots.txt` のようにホストのルートにある robots.txt だけです。`https://OWNER.github.io/REPO/` のプロジェクトサイトには自分のホストのルートがないので robots.txt は無視され、`baseurl` があると `modootoday-check` が警告します。こうしたサイトで方針を決めるには、プロジェクトにカスタムドメインを使うか、`OWNER.github.io` のユーザーまたは組織サイトに robots.txt を置いて `sitemaps:` に各プロジェクトのサイトマップを書きます。どちらの場合も、サイトマップを Google Search Console と Bing Web マスターツールにも送信します。

### IndexNow

[IndexNow](https://www.indexnow.org/documentation) を使うと、サイトはクロールを待たずに Bing、Yandex、Seznam、Naver などの参加エンジン（Google は含まれません）へ変更した URL を知らせられます。一度の通知がすべてのエンジンに届きます。エンジンはまずホストのキーファイルを確認します。キーファイルを作るには、英字、数字、`-` からなる 8〜128 文字のキーを決め（ランダムな 16 進文字列で構いません）、その名前の空のスタブを `layout: indexnow` でサイトのルートに追加します。たとえば `3f9c2a7e5b1d4c8a.txt` です。レイアウトはファイル名からキーを取ってファイルに書くため、両者が食い違うことはありません。キーはもともと公開される値です。誰でも読めて、そのキーで通知を送ることもできます。ファイルが示すのは、ホストを管理する人がこのキーを認めたことだけで、エンジンは受け取った URL を引き続き自分でクロールします。`modootoday-check` は正しいキーでない名前を報告し、フォルダー内のキーファイル、2 つ目のキーファイル、そして `keyLocation` がなければエンジンが探さない `baseurl` について警告します（adr:modootoday/20261217053444）。

```yaml
---
layout: indexnow
---
```

GitHub Pages は通知を自分では送れません。サイトを GitHub Actions でデプロイしているなら、デプロイのジョブの後に、プッシュで変わったページを送るジョブを追加してください。このジョブはプッシュに含まれるコミットをすべて読み（最初のプッシュ、強制プッシュ、手動実行では最後のコミットだけ）、各ページの `permalink:` を使います。`start.ko.md` のような翻訳はこの値を置きます。値がなければ `permalink: pretty` の規則でパスから URL を作り、`_` フォルダー内のファイル、`README`、`:` のプレースホルダーを含む permalink は飛ばします。名前を変えたページは古い URL も送り、エンジンが削除できるようにします。サイトの `permalink:` 設定や `defaults:` からだけ来る permalink は読まず、`/guides/start/` のような pretty URL を前提にします。URL が `.html` で終わるなど別の規則なら、`url_of` の中でパスから URL を作る行を直すか、そのページに `permalink:` を置いてください。シークレットは要りません。

```yaml
  indexnow:
    needs: deploy
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0                # the whole push range, not only the last commit
      - name: Ping IndexNow with the pages this push changed
        env:
          SITE: https://example.com     # your url:, at the host root
          KEY: 3f9c2a7e5b1d4c8a         # the key file's name; public by design
        run: |
          set -euo pipefail
          # The push's previous head, from the event; first push (all zeros), a force push or a manual run: the last commit.
          base=$(jq -r '.before // empty' "$GITHUB_EVENT_PATH")
          if ! git cat-file -e "$base^{commit}" 2>/dev/null || ! git merge-base --is-ancestor "$base" HEAD; then
            base=$(git rev-parse -q --verify HEAD~1 || git hash-object -t tree /dev/null)
          fi
          # A page's URL from its text on stdin (LF or CRLF): its permalink: (translations set one), else its path ($1), pretty style.
          url_of() {
            local p
            p=$(tr -d '\r' | sed -E -n -e '1{/^---$/!q;}' -e '2,/^---$/{/^permalink:/{s/^permalink:[[:space:]]*//;s/[[:space:]]+#.*$//;s/[[:space:]]*$//;s/^(["'\''])(.*)\1$/\2/;p;q;};}')
            [ -n "$p" ] || p=/$(printf '%s' "${1%.md}" | sed -E 's#(^|/)index$#\1#; s#[^/]$#&/#')
            case $p in *:*) ;; *) printf '%s\n' "$p" ;; esac
          }
          skip() { case /$1 in */_*|/README*) return 0 ;; esac; return 1; }
          git -c core.quotePath=false diff --name-status -M --diff-filter=AMR "$base" HEAD -- '*.md' \
            | while IFS=$'\t' read -r st a b; do
                # A renamed page: the old URL too, so engines drop it.
                case $st in R*) skip "$a" || git show "$base:$a" | url_of "$a"; a=$b ;; esac
                skip "$a" || url_of "$a" < "$a"
              done > paths.txt
          # Percent-encode what a URL cannot hold as is; an existing %XX stays, a bare % becomes %25.
          urls=$(jq -R -s -c --arg site "$SITE" 'split("\n") | map(select(. != "") | gsub("%(?![0-9A-Fa-f]{2})"; "%25") | gsub("(?<c>[^A-Za-z0-9._~!$&()*+,;=@/%-])"; .c | @uri) | $site + .) | unique' paths.txt)
          if [ "$urls" = "[]" ]; then echo "no page changed"; exit 0; fi
          jq -n -c --arg host "${SITE#https://}" --arg key "$KEY" --argjson urls "$urls" '{host: $host, key: $key, urlList: $urls}' > body.json
          curl -sS --fail-with-body -X POST https://api.indexnow.org/indexnow \
            -H 'Content-Type: application/json; charset=utf-8' --data-binary @body.json
```

応答が `200` か `202` なら URL は受け付けられ、それ以外ならエンジンのメッセージを出してジョブが失敗します。`403` はキーファイルが見つからないかキーが一致しないこと、`422` は URL がそのホストのものでないことを表します。`baseurl` の下のプロジェクトサイトはキーファイルをホストのルートより下に置くため、JSON にファイルの完全な URL を入れた `"keyLocation"` を加えてください。IndexNow はそのフォルダー以下の URL だけを受け付けます。

### git から最終更新日を記録する

front matter の `last_modified_at:` は、ページのメタ行の「最終更新」日付、記事の署名欄、`article:modified_time`、JSON-LD の `dateModified`、そして `jekyll-sitemap` があればサイトマップの `lastmod` に使われます。GitHub Pages は git を実行しないので、テーマは日付を自分で読めません。代わりに `modootoday-stubs` がソースに書き込みます(adr:modootoday/20261217005305)。

```sh
bundle exec modootoday-stubs . --last-modified --write
git commit -am "chore: stamp last_modified_at"
```

front matter のあるすべてのページ、すべての記事、`output: true` のコレクションのすべてのドキュメントに `last_modified_at:` を書きます。値はそのファイルのほかの行を変えた最新のコミットの作成日なので、この値を含むコミットが日付を動かすことはありません。変更をコミットしてから実行します。git がまだ追跡していないファイルの front matter はそのままです。`last_modified_at: false` のページには触れず、日付も表示しません。`layout: redirect` のページにも触れません。CI では `--last-modified --check` が、値がないか古いと失敗します。全履歴が必要で(`actions/checkout` の `fetch-depth: 0`)、浅いクローンでは実行を拒否します。

## 言語

順に進める手順は[サイトを翻訳する](translate-site.ja.md)にあり、この節は完全なリファレンスです。

UI の文字列は `_data/i18n/<lang>.yml` に置きます。翻訳ページは原文の隣か `<lang>/` に置きます(後述)。

```yaml
language: 日本語
site_title: modoo.today テーマ # ヘッダー、<title>、og:site_name、JSON-LD の名前。ない場合は site.title
callout: {note: メモ, tip: ヒント, important: 重要, warning: 警告, caution: 注意}
tabs: {label: インストール方法}
status: {available: 利用可能, partial: 一部実装, planned: 予定}
skip: 本文へ移動
```

`lang:` を指定するだけで、テーマが表示する文言（本文へのスキップリンク、ナビゲーション、アラート、ステータスバッジ、目次、前後のページ、コードのコピー、検索、言語メニュー）が 23 言語でローカライズされます。対応言語は en、zh-CN、zh-TW、ja、ko、tr、ru、vi、th、de、es、fr、uk、pl、pt-BR、ar、fa、id、it、el、ml、ur-Latn、ro です。GitHub Pages でも Jekyll 4 でも、何もコピーする必要はありません。テーマにない地域コードは基本の言語を使い（`pt` → pt-BR、`zh` → zh-CN）、それ以外の言語は英語で表示されます。

各文言は次の順に決まります。

1. サイトの `_data/i18n/<lang>.yml`（キー単位）
2. テーマに含まれるその言語のカタログ
3. 英語

そのため、サイトのカタログには変更したいキーと、独自のコンポーネントが使うキーだけを書けば十分です。拡張子は `.yml` を使ってください。チェッカーは `.yaml` をエラーにします。テーマの文言をもとに編集する場合は、カタログをコピーしてからチェックします。

```sh
modootoday-check . _site --i18n-init=ko   # optional: copy the theme's ko.yml to edit
modootoday-check . _site --i18n           # unknown keys and placeholder mismatches
```

テーマにない言語を追加するには、英語のカタログと同じキーで `_data/i18n/<code>.yml` を作り、`languages` にコードを加えます。アラビア語、ペルシア語、ヘブライ語、ウルドゥー語などの RTL 言語のページには `dir="rtl"` が付きます（`ur-Latn` は左から右）。カタログか front matter の `direction: rtl` または `ltr` で上書きできます。ページ本文はカタログではなく Markdown で翻訳し、置き方は二通りです。原文の隣に置くなら、`guides/start.md` の隣に `guides/start.ko.md` を作り、front matter に `lang: ko` と `permalink: /ko/guides/start/` を書きます。Jekyll はこのファイル名からその URL を作れないためです。フォルダーに置くなら `ko/guides/start.md` を作り、`defaults` のスコープ(`path: ko`、`lang: ko`)を設定します。ホームページだけを翻訳する言語は `home/index.<lang>.md`(`permalink: /<lang>/`)に置けます。

`languages` にある言語のうち、サイトの `lang` 以外の言語にはすべて `/<lang>/` にホームページが必要です。言語メニュー(`language_switcher`)は、その言語の翻訳がないページから読者をそこへ送るので、ホームページがなければそうしたページのすべてでリンクが切れ、`modootoday-check --links` がそれを報告します。`index.md` の隣に `index.<lang>.md` を作り、front matter に `lang: <lang>` と `permalink: /<lang>/` を書いてください(フォルダーに置く場合は `<lang>/index.md`)。タイトルと、翻訳したページへのリンクが一行あれば足ります。

パスが異なる翻訳ページどうしは、front matter に同じ `ref:` を書きます。たとえば `guides/start.md` と `ko/guides/sijak.md` の両方に `ref: guide` を書きます。すると `hreflang` リンクと言語スイッチャーがそのページを使います。`ref:` があって翻訳がないページは `hreflang` から外れ、言語スイッチャーはその言語のホームへ案内します。include とレイアウトでは、`modootoday/link.html` に `ref="guide"` を渡すと、現在の言語の `ref: guide` ページの URL を、なければ既定言語のページの URL を返します(代替しない場合は `exact=true`、完全な URL は `absolute=true`)。どのページにもない `ref=` は `modootoday-check` がエラーにします。`full_languages` を設定すると、`modootoday-check . _site --i18n-pages` がその言語の翻訳(同じ `ref:`、ページの隣の `<name>.<lang>.md`、または `<lang>/` 以下の同じパス)がない既定言語のページを警告として表示します。`--strict` と併用すると失敗します。投稿、レコードページ、レコードの一覧、`/404.html` のようにファイルの URL にあるページは、ページごとに翻訳しないので対象外です。同じオプションは各翻訳の `source_rev:` も読みます。これは翻訳のもとになった原文のリビジョンです(原文の `title`、`description`、`nav_title` と本文から作る `sha256:` と 16 進数 12 桁)。この値がない翻訳や、その後に原文が変わった翻訳は警告になり、警告には現在の値が表示されます。`modootoday-stubs --pwa` が言語ごとに書くオフラインページには翻訳する内容がないので、`source_rev` は要りません。原文の隣に置いた翻訳の `permalink` が、原文の URL の前に `/<lang>` を付けた値と違う場合はエラーです。

テーマではなくサイト側で決める文言もあります。`tabs.label` はタブを使うページでタブ一覧に付ける名前です(例: `tabs: {label: インストール方法}`)。スクリーンリーダーが何を切り替えるタブかを読み上げるので、言語ごとのカタログに入れてください。

独自の include では、`modootoday/t.html` に `key="nav.label"` を渡すと、同じ順序で解決された文言を出力できます。

## コンポーネントレジストリ

任意の `_data/components.yml` を置くと、チェッカーが `sections:` のパラメーターを検証します。

```yaml
features: {params: {cols: {allowed: [2, 3, 4], required: false}, badge: {allowed: [bottom], required: false}}}
tabs: {i18n: [tabs.label]}
cta: {}
```
