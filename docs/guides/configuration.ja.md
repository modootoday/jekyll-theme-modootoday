---
lang: ja
permalink: /ja/guides/configuration/
translation_of: true
source_rev: sha256:f7f4cebfcfdd
nav_order: 20
title: 設定
description: _config.yml の modootoday キーに書くサイト全体の設定をすべてまとめ、それぞれの既定値、変わる点、詳しく説明しているページを示します。
sections:
  - keys
  - new-window
  - head
  - i18n
  - registry
last_modified_at: 2027-01-01T09:23:50+00:00
---
# 設定

すべての設定は任意です。他のプラグインと競合しないよう `modootoday:` キー一つにまとめています。

## キー

```yaml
modootoday:
  color_scheme: auto  # auto | auto-dark | auto-light | light | dark
  components: [callout, badge, cta, card, tabs]
  tokens: {primary: "#4f46e5", radius: "0.5rem"}
  nav: main
```

説明が太字のリリース番号で始まる行は、そのリリースで追加されたキーや新しい形式です。古い gem に固定されたサイトではまだ使えません。リリースごとの変更点は[移行とアップグレード](upgrade.ja.md#アップグレード)をご覧ください。

### テーマ・色・レイアウト

| キー | 既定値 | 役割 |
|---|---|---|
| `badges` | `true` | ステータスのコードスパンをバッジ表示にします。`false` ではコードのままです。 |
| `color_scheme` | `auto` | ライト・ダーク表示。`auto` は端末に追従し、`auto-dark`・`auto-light` は初期値、`light`・`dark` は固定です。 |
| `color` | なし | **1.11** 3 つの色入力（`accent`、`neutral`、`contrast`）。[ブランドトークン](../recipes/brand-tokens.ja.md#三つの色の入力)を参照。 |
| `preset` | なし | **1.11** `studio`、`editorial`、`product`、`terminal`、`stage` から選びます。ディレクトリの `preset:` とは別です。[プリセット](customize.ja.md#プリセット)を参照。 |
| `tokens` | テーマの値 | 色などのデザイントークンを上書きします。厳格 CSP サイトは[トークンブリッジ](customize.ja.md#トークンブリッジ)を使います。 |
| `tokens_dark` | テーマの値 | ダークモード専用のデザイントークンを上書きします。 |
| `site_css` | なし | `[/assets/css/site.css]` のような独自シートをテーマの後に読み込みます。[ブランドトークン](../recipes/brand-tokens.ja.md)を参照。 |
| `css` | `split` | `split` は使用分のみ、`bundle` は単一シート、（**2.13**）`compact` はコア・コンポーネント・条件付きバンドルを読み込みます。 |
| `css_layers` | `false` | テーマ CSS を `@layer mt.*` レイヤーで包みます。 |
| `components` | すべて | 配信するコンポーネントの CSS と JS モジュールを絞ります。 |
| `logo` | なし | `brand` はサイト名の前にテーママークを、パスは独自画像を表示します。 |
| `favicon` | なし | `brand` はテーママークを、パスは独自アイコンをサイトアイコンに使います。 |
| `header` | `{compact_title: true}` | `compact_title: false` でスマートフォンでもロゴ横にサイト名を表示します。 |
| `theme_color` | ページ背景 | ブラウザーのバー色。`"#hex"`、`{light: "#hex", dark: "#hex"}`、または `false`。 |
| `viewport_fit` | `cover` | `auto` でスマートフォンのノッチを避けて表示します。[アクセシビリティ](accessibility.ja.md#設定)を参照。 |
| `preload` | なし | フォントなど先に取得するファイルを `{href, as, type}` のリストで指定します。 |
| `scripts` | なし | `script:` や `element`（ウィジェット）があるページのみ読み込む独自 JS モジュールです。[ウィジェット](../recipes/figures/widgets.ja.md)を参照。 |
| `loading` | `false` | `true` で独自スクリプト向けにスピナーとスケルトンを全ページへ読み込みます。 |
| `showcase` | 無効 | `{enabled: true, style: bar, starter:, docs_url:, use_url:}`: デモビルドに文書リンクのバー・ピルを表示します。[ショーケース](../reference/showcase.ja.md)を参照。 |

### ナビゲーションと読書 UX

| キー | 既定値 | 役割 |
|---|---|---|
| `nav` | `main` | `_data/nav/` のメニューファイル。`items:` がある項目はグループになります。 |
| `sidebar` | `auto` | `doc` ページのサイドメニュー。`auto`（グループ時）、`true`、`false` を指定します。 |
| `tabs_sync` | `false` | **1.13** 同じ `group:` のタブを連動。`page` はタブ名も、`true` は次ページまで選択を記憶します。[タブ](../components/index.ja.md#タブ)を参照。 |
| `heading_anchors` | `false` | **1.7** `true` で文書と投稿の `##`・`###` 見出し末尾に自己リンクを付けます。 |
| `zoom` | `false` | **1.13** `true` で単独の写真・スクリーンショットを JS なしポップオーバーで拡大します。[図](../components/index.ja.md#図)を参照。 |
| `lists` | なし | `{link_chips: true, titled_items: true}` でリンク一覧をチップ、`**タイトル**:` を見出し付き項目にします。 |
| `view_transitions` | `true` | **1.11** ヘッダー・サイドバーを保ったままページ遷移をクロスフェードします。動きを減らす設定を尊重します。 |
| `back_to_top` | `false` | `true` で全ページの末尾に「先頭へ戻る」リンクを付けます。 |
| `reading_progress` | `false` | **1.13** `true` で上端に CSS のみの進み具合バーを描きます。[読み進み表示](accessibility.ja.md#読み進み表示)を参照。 |
| `content_visibility` | `false` | **1.13** `true` で長いページの画面外セクションの描画を遅らせます。[長いページ](performance.ja.md#長いページ)を参照。 |
| `external_links` | なし | `new_window: true` で外部リンクを新ウィンドウで開きます。[新しいウィンドウで開くリンク](#新しいウィンドウで開くリンク)を参照。 |
| `link_preview` | `false` | **2.9** `true` で `search*.json` を使い `doc` 内部リンクのホバー・フォーカスポップオーバーを表示します。 |
| `backlinks` | `false` | **1.24** `true` で JS なしのビルド時バックリンク一覧を表示します。 |
| `backlinks_graph` | `false` | **2.9** `true` で最大 24 ノードの放射状 SVG グラフ（`backlinks: true` 必須）、**2.13** `"global"` は 120 ノードの全体グラフです。 |
| `doc_reading_time` | `false` | **2.8** `true` で `doc` ページに読了時間を表示（韓国語補正あり）。タイトル・要約直後に配置します（**2.12**）。 |
| `page_actions` | `true` | コピー・Markdown 表示メニュー。AI で開く（**2.8**、**2.17** `gemini`・`grok`）や短縮リンク（**2.14**）に対応します。 |
| `versions` | なし | **1.20** バージョン別文書（`{current, list, switcher, noindex_older, search_older}`）とナビ・検索スコープです。 |

### コード・数式・図・グラフ

| キー | 既定値 | 役割 |
|---|---|---|
| `code_theme` | `theme` | コードの色。テーマ（`theme`）または GitHub（`github`）。[コードの色](customize.ja.md#コードの色)を参照。 |
| `code_annotations` | `false` | **2.15** JS なしの行注釈（`++`、`--`、`highlight`、`focus`）。タイトル・語強調（**2.16**）、開始番号（**2.17**）、折りたたみ（**2.18**）対応。[コード注釈](../recipes/docs/code-annotations.ja.md)を参照。 |
| `code_line_numbers` | `false` | **2.16** フェンスコードブロック用の任意の JS なし CSS 行番号。[コード注釈](../recipes/docs/code-annotations.ja.md)を参照。 |
| `code_run` | `false` | **2.10** `allow-scripts` サンドボックス iframe で動く任意の JS コンソール実行機能（タイムアウト・停止付き）。 |
| `mermaid` | 無効 | ブラウザーで ```` ```mermaid ```` ブロックを描画します。[ローダー](../recipes/figures/loaders.ja.md#組み込みローダー)を参照。 |
| `diagrams` | `{dir: /assets/diagrams/, dark: true, source: details}` | [静的な図](../recipes/figures/math-diagrams.ja.md#静的な-mermaid-の図)の保存先、ダーク対、ソース表示を決めます。 |
| `math` | 無効 | KaTeX で数式を描画するか、`mode: static` で `_data/math` の MathML を表示します。[静的な数式](../recipes/figures/math-diagrams.ja.md#静的な数式)を参照。 |
| `chart` | 無効 | `{enabled: true, src:, integrity:}`: 表直前の `chart:<type>` 行を Chart.js グラフにします。[グラフ](../recipes/figures/charts.ja.md)を参照。 |
| `embed_consent` | `false` | **1.11** `true` で埋め込みを同意リンクに替え、選択時のみフレームを読み込みます。 |

### 検索・AI エージェント・発見

| キー | 既定値 | 役割 |
|---|---|---|
| `search` | なし | ヘッダー検索、`headings`、言語別シャード、`hybrid: true` オフライン BM25F・ベクトル検索、（**2.23**）任意の Cookie レス `zero_endpoint` 設定。[検索](../recipes/search.ja.md)を参照。 |
| `ai_search` | オフ | **2.5** 任意の BYO Ask-AI ファサード（HTTPS `endpoint`、初期通信なし）。**2.21** で `palette`、`stream`（SSE/NDJSON）、`allow_origins` を追加しました。[AI 検索](../recipes/standards/ai-search-and-playground.ja.md)を参照。 |
| `webmcp` | `false` | **1.14** 実験的な WebMCP 検索ツール属性。フィルター・購読・API フォーム（**2.7**）と二重バインディング（**2.13**）対応。 |
| `twins` | スタブ | ページの Markdown 版の公開方式。`source` は front matter なしの元ファイルを使います。[AI エージェント](agents.ja.md)を参照。 |
| `llms` | 既定 | **1.8** `llms.txt`、`llms-full.txt`、セクションシャード（`group_by: nav`、`shards:`、`optional:`、`false`）、（**2.23**）既定の `--llms-budget` トークン上限（`budget:`）。[llms.txt](agents.ja.md#llmstxt)を参照。 |
| `aliases` | なし | エージェント向け追加 URL。`md: true` は `/<page>.md`、`html: true` は `/<page>.html` リダイレクト。[URL エイリアス](agents.ja.md#url-エイリアス)を参照。 |
| `marketplace` | なし | **1.14** Static Agent Marketplace 設定（`source`、`input`、`base`、`pages`、`site_url`、`version`、`license`、`lock`）。[マーケットプレイス](agents.ja.md#static-agent-marketplace)を参照。 |
| `robots` | なし | **1.14** `{image_preview: large}` などのサイト全体のスニペット既定値。[スニペットの制御](#スニペットの制御)を参照。 |

### SEO・フィード・言語

| キー | 既定値 | 役割 |
|---|---|---|
| `seo` | `true` | `false` で組み込みの canonical、`hreflang`、Open Graph タグを止めます。 |
| `hreflang` | `seo` に従う | `true` で `seo: false` でも `hreflang` を維持します（`jekyll-seo-tag` 併用時）。 |
| `schema` | `url` があれば有効 | JSON-LD 構造化データ。**2.0** から `strict` 既定 `true`（移行時は `strict: false` 可）。[構造化データ](structured-data.ja.md)を参照。 |
| `og_image` | なし | **1.7** リンクプレビュー既定画像（パスまたは `{path, alt, width, height}`）。ページ `image:` やヒーローが優先します。 |
| `feed` | `/feed.xml` があれば有効 | **1.13** Atom フィード（またはポッドキャスト RSS）を head とブログ一覧へリンクします。`layout: feed` ページが必要です。 |
| `archive` | なし | `{tags: /tags/, categories: /categories/}` のようなタグ・カテゴリ URL。[記事とアーカイブ](../reference/api.ja.md#記事とアーカイブ)を参照。 |
| `blog` | なし | `per_page` などのブログ設定。[ブログとニュース](../layouts/blog-news/index.ja.md#設定)を参照。 |
| `authors` | `true` | `false` で署名を隠します。`_data/authors.yml` のデータは維持されます。 |
| `news` | なし | トップページの `sections:` などのニュース設定。[ブログとニュース](../layouts/blog-news/index.ja.md#設定)を参照。 |
| `languages` | なし | `[en, ko]` のような言語コード。`hreflang`（`url:` 必須）と言語メニューに使います。 |
| `full_languages` | なし | 全ページを翻訳する言語一覧。`modootoday-check --i18n-pages` が未翻訳を検出します。 |
| `language_switcher` | なし | 言語メニューを `header`（地球儀ボタン）または `footer`（一覧）に配置します。 |
| `translation_lag` | `false` | **1.14** `source_rev` が `_data/source_revs.yml` より古い翻訳に案内を出します。[サイトを翻訳する](translate-site.ja.md)を参照。 |
| `records` | なし | `_data` の各項目からページを 1 つ生成します。[生成ページ](../recipes/generated-pages.ja.md)を参照。 |
| `banner` | なし | **1.7** 全ページのお知らせバー。`{text, url, link}`、`release: latest`、`release: {version, url}` を受けます。 |

### フィードバック・コメント・解析・プライバシー

| キー | 既定値 | 役割 |
|---|---|---|
| `doc_feedback` | `false` | **2.17** JS・追跡なしの文書フィードバックバー（`true` または `{repo, labels, url}`）。ページ別 `doc_feedback: false` で非表示。 |
| `feedback` | オフ | **1.7** ページ下部のフィードバック行（`issues`、`helpful`、`discuss`、`labels`）。**2.8** HTTPS `endpoint:`・`comment:` に対応。 |
| `comments` | オフ | **1.16** クリック読み込み `giscus`（CSP 例外要）、**2.14** スクリプトなし `bluesky`・`mastodon` に対応。[CSP](../recipes/csp.ja.md#コメント)を参照。 |
| `analytics` | オフ | **2.2** Cookie レス解析（`plausible`、`umami`、`cloudflare`）。外部 HTTPS は SRI `integrity` が必須です。[解析](../recipes/standards/analytics-forms-preview.ja.md)を参照。 |
| `indieweb` | オフ | **2.5** 任意の `fediverse_creator`、HTTPS `webmention`、`h_card: true` 設定。[IndieWeb](../recipes/media/indieweb-slides-and-charts.ja.md)を参照。 |
| `subscribe` | なし | `{action: https://…}`: `c: subscribe` フォームの送信先 URL です。 |
| `edit_url` | なし | **1.7** 「このページを編集」URL 接頭辞（末尾 `/`）、または GitHub Pages 情報の `auto`。 |
| `build_link` | `false` | **1.7** `true` でビルド元コミットの GitHub リンクを表示します。 |

### ビルド・キャッシュ・CSP・PWA・印刷

| キー | 既定値 | 役割 |
|---|---|---|
| `build` | `false` | **2.6** デュアルトラックビルドエンジン（`index`、`nav_cache`、`diff_cache`、`markdown`、`transport`、`strict`）。[規模ガイド](../recipes/standards/print-academic-and-scale.ja.md#4-デュアルトラックビルドエンジンとネイティブワークスペース)を参照。 |
| `asset_version` | `theme` | `?v=` の値。`theme`、`build`、`hash`（**2.0** ESM、**2.2** CSS）、または `false`。[パフォーマンス](performance.ja.md#バージョン付きアセット-url)を参照。 |
| `csp` | なし | `strict` で初期テーマスクリプトをインラインではなく外部ファイルで読み込みます。 |
| `pwa` | オフ | **1.7** インストール可能マニフェストとオフラインワーカー（`enabled: true\|kill`、`precache`、`shortcuts`、`screenshots`、**1.20** `push`）。[PWA](../recipes/pwa.ja.md)を参照。 |
| `print` | `false` | **1.7** 印刷シート。マップで `size`/`footer`（**1.21**）、PDF ボタン（**1.22**）、`header`/`pdf: true`（**1.23**）。[印刷移行](../recipes/print-migration.ja.md)を参照。 |

`modootoday-check` はすべてのキーを検証します。安定した名前の一覧は[公開 API](../reference/api.ja.md)にあります。

### いくつかのキーの詳細

- `color_scheme`: `auto-dark`・`auto-light` は切替ボタンを残して選択を記憶します。`light`・`dark` はボタンを出さず、初期配色は HTML に書き出してちらつきを防ぎます。
- `components`: `lists`、`bleed`、`terminal`、`visual`、`filter`、`table`、`table-stack`、`showcase` は常に登録され、使うページだけに読み込まれます。絞る場合は `figure` と一緒に `figure-svg` と `diagram` を残してください。
- `nav`: 前後リンクはメニュー順に従います。`_data/nav/` がない場合は `_data/navigation.yml`、`header_pages`、最上位ページ（最大 100 件）の順で読みます。`nav: false` で自動一覧を止めます。
- `sidebar`: 64rem 未満では本文上の折りたたみメニューになります。front matter の `sidebar: false` でページ単位に隠せます。
- `page_actions`: Markdown 版があるページに表示され、`modootoday.print` 有効時は PDF ボタン、短縮リンクデータがあるときはコピーボタン（**2.14**）を加えます。全体で外すなら `components` から `page-actions` を除きます。
- `tokens`, `tokens_dark`: 値はインライン `<style>` に出力されます。厳格 CSP では[トークンブリッジ](customize.ja.md#トークンブリッジ)を使います。
- `site_css`, `preload`: `site_css` はテーマと同じ `?v=` を付けます。`preload` は `{href, as}`（`font`、`image`、`style`、`script`、`fetch`）形式で、フォントと fetch に `crossorigin` を付けます。
- `scripts`: サイトパスで指定する `{src, css, preload, element}` のリストです。`element` はハイフンを含む小文字名（`mt-` 除く）で `c: widget`・`widget:` が配置します。
- `aliases`: `modootoday-stubs --aliases` で生成し、`modootoday-check --aliases` で検証します。`twins: source` と `md` は併用できません。
- `records`: `{data, key, dir, permalink, layout, title, description, facts, labels, body, lang}` を受け、`modootoday-stubs --records` でページを書きます。
- `schema`: `publisher`、`search_url`、`layouts`、`faq` を指定できます。
- `languages`: ヘッダーのサイト名が該当言語のホーム（`/<lang>/`）にリンクします。
- `lists`: 通常のセクションとページでリンク一覧を `ul.mt-chips` に、`**タイトル**:` を見出し付き項目に変換します。
- `heading_anchors`: JS なしで `##`・`###` 末尾に `a.mt-anchor` を付けます。`c:` セクション内は変更せず、`components` を絞るときは `anchor` を残してください。
- `language_switcher`: 翻訳ページか言語ホームへ移動します。JS なしで開き、`menu.js` がキーボードと外側クリックの操作を加えます。2 言語未満では非表示です。
- `logo`, `favicon`: `brand` は `currentColor` でライト・ダークに追従します。独自ロゴは装飾扱い（`alt=""`）で、`brand` ファビコンは SVG・32px PNG・Apple タッチアイコンをリンクします。
- `header`: 30rem（480px）未満では `logo` があればアイコンのみ表示し、サイト名はスクリーンリーダー向けに保持します。
- `diagrams`: ```` ```mermaid ```` フェンスごとに `diagrams:` 項目を書きます。`dark: false` は単一 SVG、`source: none` は HTML からソースを外します。
- `mermaid`, `math`: `{enabled, src, integrity}` を受け、該当ブロックがあるページのみ読み込みます。KaTeX はセルフホスト用の `base:` とインライン `$…$` 用の `inline: true` に対応し、`mode: static` は JS なしで `_data/math/` の MathML（インライン含む、**2.13**）を出力します。
- `chart`: 固定 URL と SRI `integrity` の Chart.js 4 を使い、グラフのあるページだけ読み込みます。`src` がなければ表のままです。
- `banner`, `loading`: `banner` はスキップリンク直下に表示されます。`loading` のスタイルはスピナー・スケルトンを使うページで自動読み込みされます。
- ドキュメントサイトでの有効化: 本サイトは `search.palette`、`schema.strict`、`layout: speculation-rules` を有効にしています。

## 新しいウィンドウで開くリンク

新しいウィンドウで開く動作は任意です。リンクごと、または外部リンク全体（`url:` で始まらないリンク）に指定できます。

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

該当リンクには `target="_blank"`、`rel="noopener noreferrer"`、CSS の矢印、`aria-describedby` の多言語案内が付きます。スクリプト不要で厳格 CSP でも動作し、`new_window: false` で個別に無効化できます。

## head と SEO

`url:` を設定すると、プラグインなしで全ページに canonical と Open Graph タグが出力されます。ホームページとサイト名と同じタイトルのページはサイト名を 1 回だけ出力し、他は「ページ · サイト」になります。

`languages:` と `url:` を併用すると `hreflang` リンクが付きます。投稿は `ref:`・`translation_key:` またはファイル名で組になり、`og:locale` は地域形式（`en_US`、`ja_JP`）を使います。

GitHub Pages は `url` を自動設定します。サイトマップは `jekyll-sitemap` を使うか、プラグインなしで相互 `hreflang` と `noindex` 除外が必要なら `layout: sitemap` スタブ（`sitemap.xml`）を置いてください。

```yaml
url: https://example.github.io
modootoday:
  languages: [en, ko]
  edit_url: https://github.com/OWNER/REPO/edit/main/docs/
plugins: [jekyll-remote-theme, jekyll-sitemap]
```

フィードバック行は任意のマップを受けます。

```yaml
modootoday:
  feedback:
    issues: auto        # または https://github.com/OWNER/REPO/issues、または false
    helpful: true       # true か false。issues が必要
    discuss: https://github.com/OWNER/REPO/discussions
    labels: [docs, feedback]
```

各リンクは事前入力済みの GitHub フォームを開き、クリック前に通信しません。ラベルは権限がある場合だけ付きます。

`edit_url: auto`、`build_link: true`、`feedback.issues: auto` は `site.github` を参照します。GitHub Pages 以外では `jekyll-github-metadata` か `github:` マップを設定してください。明示した `edit_url` は常に `auto` に優先します。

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

`jekyll-seo-tag` を使う場合は `seo: false` にし、`_includes/head-custom.html` に `seo` タグを置きます。`last_modified_at:` は [`modootoday-stubs --last-modified`](#git-から最終更新日を記録する) で更新できます。パンくずリスト先頭はホームの `short_title:` または `title` です。厳格 CSP は [CSP](../recipes/csp.ja.md) を参照してください。

### スニペットの制御

front matter の `robots:` で検索スニペットの規則を指定します。`noindex: true` とまとめて `<meta name="robots">` を 1 つだけ出力し、検索エンジンが文書化したディレクティブのみ許可します。

- 真偽値: `noindex`（または `index: false`）、`nofollow`、`noimageindex`、`notranslate`、`indexifembedded`、`none`、`all`、`nosnippet`、`noarchive`
- 上限と日付: `max_snippet`（`0` なし、`-1` 無制限）、`max_image_preview`（`none`、`standard`、`large`）、`max_video_preview`（秒、`-1` 無制限）、`unavailable_after`（日付）

Google の AI による概要と AI モードも同じ制御に従います。`modootoday-check` は `noai` のような未文書化キーを報告します。

```yaml
---
title: Release notes
robots: {max_snippet: 160, max_image_preview: large, unavailable_after: 2027-06-30}
---
```

フォルダー単位は `defaults:`、サイト全体は `modootoday.robots.image_preview` を指定します。一部だけ除外するには `sections:` の項目に `nosnippet: true` を付けます。本文外のテーマ UI にはすでに `data-nosnippet` が付いています。

### 要約と出典

回答エンジンと斜め読みする読者を助ける front matter キーです。

- `summary:` は対応レイアウト（`doc`、`detail`、`directory`、`reference`、`course`、`book`、`changelog`、`glossary`、`roadmap`、`feature`、`download`、`pricing`、`legal`、`status`）の見出し下に一行の要約を表示します。JSON-LD の `abstract` や Markdown 版冒頭の引用にもなります。
- `sources:` はページ末尾に番号付きの出典一覧（`{title, url}` または文字列）を表示します。JSON-LD の `citation` や Markdown 版の出典節にも含まれます。ニュース記事は従来どおり末尾の注記に出ます。

両値ともテキストとしてエスケープされ、本文にある場合は重複出力しません。`modootoday-check` は `summary:` の 300 文字超過や不正な `sources:` を警告します。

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

### robots.txt と AI クローラー

サイトルートに `layout: robots` の `robots.txt` スタブを置くと front matter から生成します。`ai:` で AI クローラー方針を選びます。

| `ai:` の方針 | 拒否するクローラー |
| --- | --- |
| `allow-all`（既定値） | AI クローラーを書きません。 |
| `block-training` | 学習クローラー: `GPTBot`、`ClaudeBot`、`Google-Extended`、`Applebot-Extended`、`CCBot`、`meta-externalagent`、`Amazonbot`、`Bytespider`、`AI2Bot`、`Webzio-Extended`。 |
| `block-all-ai` | 学習クローラーと AI 検索・ユーザー取得: `OAI-SearchBot`、`ChatGPT-User`、`Claude-SearchBot`、`Claude-User`、`PerplexityBot`、`Perplexity-User`、`meta-externalfetcher`、`Amzn-SearchBot`、`Amzn-User`。 |

ユーザー起動の取得は運営者方針により `robots.txt` に従わない場合があります。Googlebot と Applebot は拒否しません。`disallow:` で除外パス、`sitemaps:` でサイトマップ URL（`jekyll-sitemap` 使用時は既定 `/sitemap.xml`、無効は `false`）を指定し、本文は末尾に追加されます。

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

**AI 利用ポリシー設定:** `modootoday.robots` は `bing_grounding`（`allow`、`disallow`、`disallowextended`）と `bing_training`（`disallow`）も受け付けます。`layout: robots` は `block-training`・`block-all-ai` で既定の `User-agent: __usage_ai-training` を出力し（`usage_ai_training:` で制御）、IETF `content_usage:` と NLWeb 用 `schemamap:` に対応します。

クローラーはホストルート（`https://example.com/robots.txt`）のみを読みます。`OWNER.github.io/REPO/` のプロジェクトサイトではカスタムドメインを使うか、ルートサイトの `robots.txt` に各サイトマップを記載してください。

### IndexNow

[IndexNow](https://www.indexnow.org/documentation) で Bing、Yandex、Seznam、Naver などの参加エンジン（Google 除く）へ更新 URL を通知できます。英数字と `-` の 8〜128 文字のキーを決め、ルートに `<キー>.txt`（`layout: indexnow`）を置いてください。ファイル名がキーとして書き込まれるため不一致が起きません。

キーは公開値でありホスト管理権限の証明に使われます。`modootoday-check` はファイル名を検証し、サブフォルダー配置、重複、`keyLocation` が必要な `baseurl` 環境を警告します。

```yaml
---
layout: indexnow
---
```

GitHub Pages は通知を送れないため、GitHub Actions のデプロイ後に更新 URL を送るジョブを追加してください。名前変更時は旧 URL も送信し、シークレットは不要です。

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

`200`・`202` は受理成功です。`403` はキーファイルの欠落・不一致、`422` はホスト外 URL を示します。`baseurl` のプロジェクトサイトでは JSON にキーファイルの完全 URL を入れた `"keyLocation"` を加えてください。

### git から最終更新日を記録する

`last_modified_at:` は「最終更新」表示、署名欄、`article:modified_time`、JSON-LD の `dateModified`、サイトマップ `lastmod` に使われます。GitHub Pages では git が動かないため `modootoday-stubs` で記録します。

```sh
bundle exec modootoday-stubs . --last-modified --write
git commit -am "chore: stamp last_modified_at"
```

追跡中のページ・記事・コレクション文書について、他の行を変更した最新コミットの作成日を記録します。`last_modified_at: false` と `layout: redirect` は対象外です。CI の `--last-modified --check` には全履歴（`fetch-depth: 0`）が必要です。

## 言語

手順は[サイトを翻訳する](translate-site.ja.md)をご覧ください。この節は完全なリファレンスです。

UI 文字列は `_data/i18n/<lang>.yml` に、翻訳ページは原文の隣または `<lang>/` に置きます。

```yaml
language: 日本語
site_title: modoo.today テーマ # ヘッダー、<title>、og:site_name、JSON-LD の名前。ない場合は site.title
callout: {note: メモ, tip: ヒント, important: 重要, warning: 警告, caution: 注意}
tabs: {label: インストール方法}
status: {available: 利用可能, partial: 一部実装, planned: 予定}
skip: 本文へ移動
```

既定の文言は 23 言語に対応しています（en、zh-CN、zh-TW、ja、ko、tr、ru、vi、th、de、es、fr、uk、pl、pt-BR、ar、fa、id、it、el、ml、ur-Latn、ro）。地域コードがなければ基本言語（`pt`→pt-BR、`zh`→zh-CN）、それ以外は英語を使います。

優先順位は次のとおりです。

1. サイトの `_data/i18n/<lang>.yml`（キー単位）
2. テーマ内蔵の言語カタログ
3. 英語

拡張子は `.yml` を使ってください（`.yaml` はエラー）。コピーと検査は次のコマンドで行います。

```sh
modootoday-check . _site --i18n-init=ko   # optional: copy the theme's ko.yml to edit
modootoday-check . _site --i18n           # unknown keys and placeholder mismatches
```

- **独自言語:** 英語カタログのキーで `_data/i18n/<code>.yml` を作り `languages` に追加します。RTL 言語は自動で `dir="rtl"` になります（`ur-Latn` を除く）。
- **配置方法:** 原文の隣（`guides/start.ko.md`、`lang: ko`、`permalink: /ko/guides/start/`）またはフォルダー（`ko/guides/start.md`、`defaults` で指定）に置きます。
- **言語ホーム:** 既定以外の各言語に `/<lang>/` ホーム（`index.<lang>.md` または `<lang>/index.md`）を置かないと言語メニューのリンクが切れます。
- **異なるパスの組:** 同じ `ref:` を付けると `hreflang` と言語メニューが連携します。include では `modootoday/link.html` の `ref=` で現在言語の URL を取得します。
- **翻訳漏れ・遅延検査:** `full_languages` 設定後に `modootoday-check . _site --i18n-pages` で未翻訳と古い `source_rev:` を警告します（`--strict` で失敗）。投稿・レコード・`/404.html` は対象外です。
- **サイト固有ラベル:** タブ一覧の名前は各言語カタログの `tabs.label` に指定します。
- **独自 include:** `modootoday/t.html` に `key="nav.label"` を渡して同じ順序で文言を取得できます。

## コンポーネントレジストリ

任意の `_data/components.yml` を置くと、チェッカーが `sections:` のパラメーターを検証します。

```yaml
features: {params: {cols: {allowed: [2, 3, 4], required: false}, badge: {allowed: [bottom], required: false}}}
tabs: {i18n: [tabs.label]}
cta: {}
```
