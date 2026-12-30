---
lang: ja
permalink: /ja/guides/upgrade/
translation_of: true
source_rev: sha256:3a92e4d74cfb
nav_order: 30
title: 移行とアップグレード
description: 別の Jekyll テーマからサイトを移す方法、既存のプロジェクトにテーマを導入する方法、バージョン間でアップグレードするときに変える点を順に説明します。
last_modified_at: 2026-12-30T11:02:57+00:00
---
# 移行とアップグレード

## 別のテーマから

1. `theme:` または `remote_theme:` をこのテーマに置き換え ([インストール](install.ja.md)を参照)、バージョンを固定します。
2. `_config.yml` で `layout: doc` を既定にするか、独自のレイアウトを残して必要な部分だけを include します。
3. ページ本文はそのままにします。GitHub アラート、表、フェンスコードはすでに動きます。できるところでは本文から生の HTML と Liquid を取り除きます。移植できないものは `modootoday-check` が一覧にします。
4. 色とフォントは CSS セレクターを上書きせず `modootoday.tokens` に移します。
5. `jekyll build` と `modootoday-check SRC _site` を実行し、報告された内容を直します。

`jekyll new` で作ったサイト(minima)は 2 か所を変えます。`_config.yml` のテーマの行と `Gemfile` のテーマの gem です。`gem "minima"` を `gem "jekyll-theme-modootoday"` に置き換えて `bundle install` を実行してください。置き換えないと Jekyll 4 は "The jekyll-theme-modootoday theme could not be found" で止まります。GitHub Pages では代わりに[インストール](install.ja.md)の `remote_theme` の 2行を使います。インストールの `sass: silence_deprecations` の行も加えてください。加えないと Jekyll 4 のビルドが Sass の通知を数百件出力します。ほかに直すところはありません。`layout: page` は名前が違うだけの `doc` レイアウトで、本文に見出しがなければ `title:` をページの見出しとして表示し（About ページ）、ホームページはサイト名を見出しにして記事一覧を表示し、ヘッダーは `header_pages` または `title` のある最上位のページをすべて表示し、記事にはサイトの `author:` が出ます。`modootoday-check` は `.md` のページだけを読み、`jekyll new` が作った `.markdown` ファイルごとに警告します。確認するには名前を `.md` に変えてください。`modootoday-check` はサイトにもテーマにもないレイアウトを報告し、`single`(`doc` または `post`)や `splash` などの Minimal Mistakes のレイアウトには代わりのレイアウトを示します。

よくある対応: just-the-docs の `layout: default` は `layout: doc` になります。`include note.html` タグで作ったコールアウトは `> [!NOTE]` に、HTML で書いたバッジは `` `status:available` `` のコードスパンになります。

## 既存プロジェクトへの導入

| 方法 | 使う場面 | 更新 |
|---|---|---|
| Gem (`theme:`) | サイトに `Gemfile` がある (Jekyll 4 または `github-pages` gem) | `bundle update jekyll-theme-modootoday` |
| `remote_theme:` | `Gemfile` のないクラシックな GitHub Pages | `@vX.Y.Z` タグを変える |
| コピーして取り込む | レイアウトをフォークする必要がある、または依存を追加できない | リリースのタグから `_layouts`、`_includes`、`_sass`、`assets` をコピーし、更新は手作業でマージする |

gem か、タグに固定した `remote_theme:` を推奨します。コピーで取り込んだ場合は、どのバージョンをコピーしたかを記録してください。コピーで取り込むと、変更したファイルについてはアップグレードとチェッカーの保証を失います。

## Markdown 版

Markdown 版はスタブファイル、プラグイン、ソースモードのどれかで作り、切り替えてもページ本文は変わりません。三つの方法の比較は [AI エージェント](agents.ja.md)にあります。

## jekyll-seo-tag から移る

`jekyll-seo-tag` の代わりにキットに SEO タグを書かせるには、次のようにします。

1. `plugins:` と `Gemfile` から `jekyll-seo-tag` を削除し、`_includes/head-custom.html` から `seo` タグを削除します。
2. `modootoday:` から `seo: false` と `hreflang: true` を削除します。キットが canonical リンク、`hreflang` の alternate リンク、Open Graph を再び書きます。手で追加した alternate リンクは削除し、同じリンクが二重に出ないようにします。
3. ブラウザーのバーの色は `modootoday.theme_color` で指定します（[設定](configuration.ja.md)を参照）。キットは既定でライト用とダーク用の `theme-color` タグを 2つ書きます。独自の `theme-color` タグがあれば削除します。残すと 1ページに 3つになります。
4. キットが書くのは `twitter:card` だけです（ページに画像があれば `summary_large_image`）。`twitter:` の設定は読まないため、`twitter:site` が必要なら `_includes/head-custom.html` に meta タグで追加します。
5. 再ビルドして `modootoday-check SRC _site` を実行します。jekyll-seo-tag の JSON-LD に関する警告が消えているはずです。

## アップグレード

飛ばすすべてのバージョンについて `CHANGELOG.md` を読んでください。文書化された名前は[公開 API](../reference/api.ja.md)にあります。アップグレード後にサイトをビルドし、`modootoday-check . _site --strict` を実行してください（ソースのフォルダー、ビルドしたサイトの順）。

| 移行元 | 移行先 | やること |
|---|---|---|
| 1.0.0 より前のリポジトリからのビルド | 1.0 | `~> 1.0` または `@v1.0.0` に固定する。 |
| 1.0 または 1.1 | 1.2 | `~> 1.2` に固定する（`remote_theme` では最新の `v1.2.x` タグ）。 |
| 1.2 | 1.3 | `~> 1.3` に固定する（`remote_theme` では `@v1.3.0`）。 |
| 1.3 | 1.4 | `~> 1.4` に固定する（`remote_theme` では `@v1.4.1`）。 |
| 1.4 | 1.5 | `~> 1.5` に固定する（`remote_theme` では `@v1.5.0`）。 |
| 1.5 | 1.6 | `~> 1.6` に固定する（`remote_theme` では `@v1.6.0`）。 |
| 1.6 | 1.7 | `~> 1.7` に固定する（`remote_theme` では `@v1.7.1`）。 |
| 1.7 | 1.8 | `~> 1.8` に固定する（`remote_theme` では `@v1.8.2`）。 |
| 1.8 | 1.9 | `~> 1.9` に固定する（`remote_theme` では `@v1.9.0`）。 |
| 1.9 | 1.10 | `~> 1.10` に固定する（`remote_theme` では `@v1.10.0`）。 |
| 1.10 | 1.11 | `~> 1.11` に固定する（`remote_theme` では `@v1.11.0`）。 |
| 1.11 | 1.12 | `~> 1.12` に固定する（`remote_theme` では `@v1.12.0`）。 |
| 1.12 | 1.13 | `~> 1.13` に固定する（`remote_theme` では `@v1.13.0`）。`--mt-hero-title-size` でマーケティングページのタイトルの大きさを決めていたサイトは、代わりに自分のスタイルシートで `.mt-mk-head h1` を指定する。 |
| 1.13 | 1.14 | `~> 1.14` に固定する（`remote_theme` では `@v1.14.0`）。 |
| 1.14 | 1.15 | `~> 1.15` に固定する（`remote_theme` では `@v1.15.0`）。 |
| 1.15 | 1.16 | `~> 1.16` に固定する（`remote_theme` では `@v1.16.0`）。 |
| 1.16 | 1.17 | `~> 1.17` に固定する（`remote_theme` では `@v1.17.0`）。 |
| 1.17 | 1.18 | `~> 1.18` に固定する（`remote_theme` では `@v1.18.0`）。ページの修正は不要です。 |
| 1.18 | 1.19 | `~> 1.19` に固定する（`remote_theme` では `@v1.19.0`）。ページの修正は不要です。 |
| 1.19 | 1.20 | `~> 1.20` に固定する（`remote_theme` では `@v1.20.0`）。ページの修正は不要です。 |
| 1.20 | 1.21 | `~> 1.21` に固定する（`remote_theme` では `@v1.21.0`）。ページの修正は不要です。 |
| 1.21 | 1.22 | `~> 1.22` に固定する（`remote_theme` では `@v1.22.0`）。ページの修正は不要です。 |
| 1.22 | 1.23 | `~> 1.23` に固定する（`remote_theme` では `@v1.23.0`）。ページの修正は不要です。 |
| 1.23 | 1.24 | `~> 1.24` に固定する（`remote_theme` では `@v1.24.0`）。ページの修正は不要です。 |
| 1.24 | 2.0 | `~> 2.0` に固定する（`remote_theme` では `@v2.0.0`）。下の破壊的変更チェックリストを確認してください。 |
| 2.0 | 2.1 | `~> 2.1` に固定する（`remote_theme` では `@v2.1.0`）。ページの修正は不要です。 |
| 2.1 | 2.2 | `~> 2.2` に固定する（`remote_theme` では `@v2.2.0`）。ページの修正は不要です。 |
| 2.2 | 2.3 | `~> 2.3` に固定する（`remote_theme` では `@v2.3.0`）。ページの修正は不要です。 |
| 2.3 | 2.4 | `~> 2.4` に固定する（`remote_theme` では `@v2.4.0`）。ページの修正は不要です。 |
| 2.4 | 2.5 | `~> 2.5` に固定する（`remote_theme` では `@v2.5.0`）。ページの修正は不要です。 |
| 2.5 | 2.6 | `~> 2.6` に固定する（`remote_theme` では `@v2.6.0`）。ページの修正は不要です。 |
| 2.6 | 2.7 | `~> 2.7` に固定する（`remote_theme` では `@v2.7.0`）。ページの修正は不要です。 |
| 2.7 | 2.8 | `~> 2.8` に固定する（`remote_theme` では `@v2.8.0`）。ページの修正は不要です。 |
| 2.8 | 2.9 | `~> 2.9` に固定する（`remote_theme` では `@v2.9.0`）。ページの修正は不要で、`.well-known/` スタブを使う場合は `.github/workflows/pages.yml` の `include-hidden-files: true` 警告ガードを確認してください。 |
| 2.9 | 2.10 | `~> 2.10` に固定する（`remote_theme` では `@v2.10.0`）。非破壊のオプトイン追加で、ページの修正は不要です。 |
| 2.10 | 2.11 | `~> 2.11` に固定する（`remote_theme` では `@v2.11.0`）。単独実行パリティ・標準・フロントエンド強化・文書改善で、ページの修正は不要です。 |
| 2.11 | 2.12 | `~> 2.12` に固定する（`remote_theme` では `@v2.12.0`）。非破壊の修正（`doc_reading_time` の挿入順、クラシック Pages 互換の `SKILL.md.txt`、Track A PDF 権限ガード）と AAA スタータースコアカード・テンプレート追加で、ページの修正は不要です。 |
| 2.12 | 2.13 | `~> 2.13` に固定する（`remote_theme` では `@v2.13.0`）。非破壊の追加（`--image-dims`、`css: compact`、汎用 `summary:`/`sources:`、MCP `2026-07-28` + SEP-2640、WebMCP 二重バインディング、折りたたみ `c: filetree`、`backlinks_graph: global`、インライン静的 MathML、Rust ネイティブ `c:` セクション、`parse_security_txt` 引用符除去）で、ページの修正は不要です。 |
| 2.13 | 2.14 | `~> 2.14` に固定する（`remote_theme` では `@v2.14.0`）。非破壊の追加（Rust `_data/image_dims.yml` とネイティブ `c:` セクション連携、32 ロケール `backlinks-global` i18n、`math.html`/`figures.rb` 強化、OpenAPI 3.2 `QUERY`/`itemSchema`/タグ階層、A2A Agent Card v1.0 `supportedInterfaces`・JWS `signatures`、スクリプトなし Bluesky/Mastodon コメント、決定論的 `--shortlinks` `/s/<id>/` + メンテナンスワークフロー）で、ページの修正は不要です。 |
| 2.14 | 2.15 | `~> 2.15` に固定する（`remote_theme` では `@v2.15.0`）。非破壊の追加（Track B `TransformBridge` の `image_dims`/`baseurl`/`page_url` パリティと 8 件の JS 上限調整、Rust 単独 `c:` セクション 5 種と `/s/<id>/` 短縮リンクリダイレクト、任意の `modootoday.code_annotations: true`、宣言型 `script/edge/headers.mjs`、任意の `layout: bot-auth` RFC 9421 JWKS ディレクトリー、MCP Apps `ui://` メタデータ）で、ページの修正は不要です。 |
| 2.15 | 2.16 | `~> 2.16` に固定する（`remote_theme` では `@v2.16.0`）。非破壊の追加（v2.15 P2 クローズ、JS なしの `code_line_numbers`・`[!code title:...]`・`[!code word:...]`、Rust 単独 `code_annotations`・短縮リンク整理/多言語・`c:` セクション 4 種、RFC 9842 `Use-As-Dictionary`、A2A RFC 8785 JCS/JWS 検証、`modootoday-stubs --ide`、プログレッシブ CSS カルーセル、`--csl=chicago`、安全な `ipynb` 出力）で、ページの修正は不要です。 |
| 2.16 | 2.17 | `~> 2.17` に固定する（`remote_theme` では `@v2.17.0`）。非破壊の追加（`c: tabs` + `[!code title:...]`、`[!code start:N]`、`open_in` の `gemini`/`grok`、任意の `modootoday.doc_feedback`、Rust 単独の残り静的 `c:` セクション 5 種、オフライン OpenSSL A2A JWS 検証、MCP `origin.mjs` による厳格な `Origin`/`MCP-Protocol-Version`/`MCP-Session-Id` 検証）で、ページの修正は不要です。 |
| 2.17 | 2.18 | `~> 2.18` に固定する（`remote_theme` では `@v2.18.0`）。非破壊の修正と追加（重複 `rel` の HTML5 修正と `dup_attrs.rb` チェッカー、`rake fix`・`script/ci/fast-gate`、JS なしの `[!code collapse]`/`collapse:end`、diff・折りたたみ表示を除いたクリーンなコピー、共有パリティコーパス `test/fixtures/code-dx/cases.json`、MCP `2026-07-28` の `ttlMs`/`cacheScope: "public"` と弱い `ETag`/`304`、CSS の `reading-flow: grid-rows`・`::target-text`、Rust 単独 `--theme-shell` の `webmcp`/`doc_feedback`/`open_in` パリティ）で、ページの修正は不要です。 |

どのアップグレードでもページの修正は不要です。各バージョンで加わったもの:

- 1.2: 新しいセクションとヒーローのオプション(`bleed:`、`reveal:`、`visual:` と組み合わせる `c: split`)。すべて任意です。
- 1.3: `reference` のサイドバー(`sidebar: true`)とパッケージ表(`packages:`)。どちらも任意です。
- 1.4: `packages_compact` と `packages_position`(任意)。`reference` ページも `doc` と同じくアラートを変換するようになりました。
- 1.5: 既定の見た目と、ページがテーマの CSS と JavaScript を読み込むしくみが変わります（下記参照）。
- 1.6: 静的な Mermaid の図(front matter の `diagrams:`、[数式と図](../recipes/figures/math-diagrams.ja.md#静的な-mermaid-の図)を参照)、静的な数式(`modootoday.math.mode: static`、`_data/math` の MathML。[静的な数式](../recipes/figures/math-diagrams.ja.md#静的な数式)を参照)、Markdown の表から作るグラフ(`modootoday.chart`、`c: chart`。`modootoday.chart.src` で指定したサイトの Chart.js が描画。[グラフ](../recipes/figures/charts.ja.md)を参照)、`c: widget` や `widget:` で置く自作の custom element であるウィジェット(`modootoday.scripts` の `element:`。[ウィジェット](../recipes/figures/widgets.ja.md)を参照)、いずれも任意。`modootoday.math.base` は、ローダーが使う自分でホストした KaTeX のパスを短くします。`modootoday-check` は JSON-LD に 1つだけ入れ子になったオブジェクト(`offers`、`organizer` など)も検査し、問題を警告として報告します。次のメジャーバージョンからはエラーです([検査](structured-data.ja.md#検査)を参照)。ビルドはそのまま通りますが、`--strict` では失敗します。スターターのデモのビルドには、ショーケースのバーかピルを表示できます(`modootoday.showcase`、デモ専用の設定ファイルに書きます。[スターターのデモのショーケース](../reference/showcase.ja.md)を参照)。このときすべてのページに `noindex` が付きます。
- 1.7: イベントの `tickets:` に `{url, price, currency}` のマップも書けるようになり、販売情報に価格が、情報リストに料金の行が入ります([詳細ページ](../layouts/detail/index.ja.md#イベント)を参照)。`schema.offers` なしで `tickets:` に URL だけを書くと、`modootoday-check` がマップの形を示す警告を出します。URL だけのページも以前と同じくビルドされます。`modootoday.pwa`（既定はオフ）でサイトをインストールできるようになります。`enabled: true` と `modootoday-stubs . --pwa --write` で、サイトのタイトル、`theme_color`、ブランドのマークまたは独自のアイコンから作るウェブアプリマニフェストをリンクします([インストールできるサイト](../recipes/pwa.ja.md)を参照)。`enabled: true` ではサービスワーカーがテーマのファイルと訪れたページを保存してオフラインで読めるようにし(スタブ作成ツールが `sw.js` とオフラインページも書き出します)、`enabled: kill` は訪問者の端末からワーカーを取り除きます。テーマのファイルが変わるデプロイでは読者に再読み込みのボタンがある通知を表示し、ページだけが変わったデプロイは通知なしで反映されます。このキーがないサイトは同じ HTML でビルドされ、gem には `assets/modootoday/` の下にアイコンのファイルが 3つ加わります。
  - 1.7 で自分で有効にする機能はほかにもあります([設定](configuration.ja.md)のキー)。インストールしたアプリ向けの `c: install` セクションと `pwa.shortcuts`、`pwa.screenshots`、各 `##` と `###` の見出しの末尾に自身へのリンクを付ける `modootoday.heading_anchors: true`、`diagrams:` の項目の `min_width` と翻訳ページ独自の図の組([数式と図](../recipes/figures/math-diagrams.ja.md#静的な-mermaid-の図)を参照)、`modootoday-check --links`、フィードのためのブログ、著者、アーカイブ、ドキュメント拡張のページの front matter `feed:` と `author:`、`feed_source:`、`releases_feed:`([著者とフィード](../layouts/blog-news/index.ja.md#著者とフィード)を参照)、`edit_url: auto` と `build_link: true`、フィードバックのリンクの行である `modootoday.feedback`、`modootoday.banner: {release: latest}`、`modootoday.print: true` です。設定するまでは何も変わらず、フィードバックの行と見出しのアンカーも有効にしたときだけ表示されます。
  - 次の変更は、新しい設定なしで既存のサイトの出力を変えます。`modootoday.feed: true` のサイトでは、`category` も `tag` もないブログ一覧の紹介文の下にフィードの購読リンクが出ます(front matter の `feed: false` で外せます)。`image:` がなくヒーロー画像かポスターがあるページは、`og_image` より先にその画像を `og:image` に使い、わかる場合は `og:image:alt` と画像のサイズも加えます。目次の一覧は読んでいるセクションを示し、一覧があるページで小さなスクリプトを読み込みます。サイドバーがある文書ページには body のクラス `mt-body-sidebar` が付きます。`_layouts/default.html` を上書きしたサイトは広い文書の枠をそのまま保ち、このクラスを出力すれば最初の描画も同じになります。
- 1.8: `llms.txt` のための `modootoday.llms`（`group_by: nav` と `optional:` のリンク）。任意です。設定がなくても、`llms.txt` は Markdown 版があるときだけその版にリンクし（なければページの URL）、`/search.json` はエラー、リダイレクト、Markdown 版、llms、フィードのページを除き、`llms-full.txt` は見出しで始まってページごとに出典を示します。`modootoday-check --twins` は `llms.txt` の同じサイトへのリンクがすべて開けるかを確かめます。1.8.1: `/search/?q=` のリンクで検索ページに結果が入り、行の多い横向きのチャートはすべての行名が見えるよう高くなります。
- 1.9 と 1.10: 新しいキーはありません。saas と help-center のスターター（1.9）と最後の8つ（1.10）が、ライブデモのあるテンプレートリポジトリになりました（[スターターサイト](install.ja.md#スターターサイト)を参照）。既存のサイトにはレイアウトの修正だけが入ります。
- 1.11: 任意の `modootoday.color`（3つの色の入力、[ブランドトークン](../recipes/brand-tokens.ja.md#三つの色の入力)を参照）、`modootoday.preset`（5つの見た目、[プリセット](customize.ja.md#プリセット)を参照）、`modootoday.embed_consent`、`c: details` と `c: faq` の `exclusive: true`。フォーカスリングは `--mt-focus-color`、`--mt-focus-width`、`--mt-focus-offset` で決まる1本の輪郭線です。
  - 次の変更は、新しい設定なしで既存のサイトの出力を変えます。対応するブラウザーでは、ページがドキュメント間のビュー遷移でクロスフェードします（動きを減らす設定の読者には行わず、`modootoday.view_transitions: false` で止めます）。すべてのサイトが読者のコントラストを上げる設定に従ってより強い配色になり、そのときフォーカスリングは 3px に広がります。ブラウザーが自動の高さへアニメーションできる場合、詳細と FAQ のパネルがなめらかに開きます。
- 1.12: `modootoday.color.accent` を設定すると、チャートの系列の色がその色に従い、`accent_foreground` のせいで系列 1 のコントラストが 3:1 を下回ると `modootoday-check` が警告します。プリセットを使うと、studio、editorial、product、stage がホームページと最小のシェルの最初の操作にも効きます。
- 1.13: トークン `radius-pill` と `radius-mark` が、ピル、チップ、タグ、バッジ、ブランドマークの角を決めます。`layout: podcast-feed` がポッドキャストの RSS フィードを書きます（[ポッドキャストフィード](../layouts/detail/index.ja.md#ポッドキャストフィード)を参照）。JSON-LD がページの内容をより多く伝えます（[構造化データ](structured-data.ja.md)を参照）。
  - 次の変更は、新しい設定なしで既存のサイトの出力を変えます。プリセットを使うと、ボタン列の最初のリンクだけでなく、すべての主な操作がプリセットに従います。マーケティングページのタイトルは h1 の大きさとプリセットの太さになります。`layout: wide` のページの本文は読みやすい幅で折り返します。料金のグリッドはおすすめプランのボタンだけを塗り、そのプランを枠で囲みます。すべてのレイアウトの列がヘッダーのロゴの位置から始まり、クロームのないページはフッターを出しません。`modootoday.feed` が `false` でなければ、`/feed.xml` のページがあるかぎり head がそのフィードにリンクします。`og:locale` は地域の形（`ko_KR`）になってページのほかの言語を `og:locale:alternate` で示し、翻訳した投稿は `hreflang` で互いにリンクし、`layout: error` のページは `noindex` になります。
- 1.14: 任意の Search v2 言語別シャードと見出しアンカー、`modootoday.webmcp`（`document.modelContext` のみ）、`modootoday.robots`（`image_preview`、`bing_grounding`、`bing_training`）、`sections:` の `nosnippet: true`、`llms-<section>.txt` シャード、Liquid のみの `layout: sitemap`、`modootoday.translation_lag` と `modootoday-stubs --source-revs`、`layout: robots` の `usage_ai_training:`・`content_usage:`・`schemamap:`、`layout: schemamap` と `layout: schema-feed`（`.jsonl`）、Static Agent Marketplace `0.1.0-draft` 用の `modootoday-marketplace`（[AI エージェント](agents.ja.md#static-agent-marketplace)を参照）。
  - 次の変更は、新しい設定なしで既存のサイトの出力を変えます。`layout: author` と `layout: profile` が `Person` の `mainEntity` がある `ProfilePage` を出し、記事は著者の `@id` ノードを参照します。本文以外のクロームの許可タグに `data-nosnippet` が付き、`/llms.txt` が存在するときページが `rel="describedby"` でリンクします。`modootoday-check` は Schema.org v30 の `Quantity` サブクラスの規則を検査します。
- 1.15: `modootoday.records.<set>` にマップ形式のデータファイル用の `list:` が加わり、`data: agent_marketplace` では `key:` と `title:` の既定値が `name` になって `marketplace_plugin:` と `marketplace_skill:` の front matter が自動で出力されます（[生成ページ](../recipes/generated-pages.ja.md)を参照）。レコードの情報一覧は `{name, url}` マップを安全な URL 検証付きで表示します。`modootoday.marketplace` を設定したスターターのワークフローは CI で `modootoday-marketplace . --check` を実行します。
- 1.16: `modootoday.pwa` が有効なとき、ページ操作メニューに「オフラインで読めるようにする」/「オフライン保存を削除」ボタンが追加されます（Cache API で現在のページと同一オリジンのサブリソースを保存・削除し、JS/SW 非対応では非表示、[インストールできるサイト](../recipes/pwa.ja.md#オフラインで読む)を参照）。`_data/contributors.{yml,json}` や `site.github` を読む Liquid 専用の `c: contributors` セクションとビルド時のリポジトリ数値（JS・実行時通信なし、`modootoday-check` が必須項目と URL スキームを検証）、初回読み込みでサードパーティ要求を出さない任意のクリック読み込み式 `modootoday.comments`（`provider: giscus`）ファサード、CSP 例外の説明（[CSP](../recipes/csp.ja.md#コメント)）、自動読み込みのコメントスクリプト・iframe 拒否チェックが追加されます。
- 1.17: 次のメジャーバージョンに向けた非破壊ブリッジ（`modootoday-check --strict-schema` / `modootoday.schema.strict: true`、古い Sass パーシャルパスのシャドーイング警告と[カスタマイズ](customize.ja.md)の対応表、diff 可読性と Jekyll 4 行マークフックの説明、`c: details`・`c: faq`・`c: accordion` の任意 `exclusive: true | false | <group>`）、機械可読の標準レジストリ（`lib/modootoday/schema/standards.yml`）、SRI・PWA・WCAG・DTCG・フィード・Schema.org v30・WebMCP・RFC 8615 チェック強化、バイト同一性を保つ Liquid/Sass 配線最適化と並列 CI、README・CONTRIBUTING・変更履歴・`AGENTS.md`・グループ化 `llms.txt` の可読性改善が追加されます。
- 1.18: 既存サイトを壊さないビルド・CI の高速化です。Track A スターターワークフロー向けの決定論的・依存なしの `modootoday-cli` GitHub Release アーカイブ（`SHA256SUMS` とオフライン Sigstore バンドル、`permissions: contents: read`、`--links` 用の `nokogiri` は任意）、Track B Actions ワークフロー向けの厳密キー `.jekyll-cache` キャッシュ（`--incremental` は不使用）、並列 `docs site QA` シャーディング（`QA_SHARD`）と 320px 表リフローの丸め修正、`1.x` 互換のスタイルシート読み込み整理、ヒーロー `fetchpriority="high"` と JS なし `reading_progress` の回帰チェックが加わります。[パフォーマンス](performance.ja.md#ビルドと-ci-のパフォーマンス)を参照してください。
- 1.19: 任意の `layout: security-txt`（RFC 9116、`/.well-known/security.txt`）と `layout: speculation-rules`（WICG JSON、CSP 対応）および `modootoday-check` 検証（TDMRep はコア外）、段階的な `view-transition-class: mt-chrome`、WCAG 2.2 SC 2.5.8 ターゲットサイズ監査、テーマスクリプトの Trusted Types DOM シンク整理（生 HTML シンク除去）、検索シャードと見出しアンカーを再利用する任意の `modootoday.search.palette: true` ネイティブ `<dialog>` コマンドパレット、エッジ `Accept: text/markdown` と RFC 8288 `Link` / `Speculation-Rules` レシピ（[AI エージェント](agents.ja.md#エッジのコンテンツネゴシエーション)、[CSP](../recipes/csp.ja.md#speculation-rules-と-trusted-types)）が加わります。
- 1.20: Liquid プレフィックス解決、ヘッダー・サイドバー切り替え、バージョン別ナビゲーション（`nav:`）、旧版・プレビュー `data-nosnippet` 案内、既定 `noindex_older` の robots・サイトマップ除外、`search.json` スコープ制御を備えた任意のバージョン別ドキュメント（`modootoday.versions`）と、条件付き `push-worker.js`、クリック時のみの権限要求、POST 失敗時のロールバック、RFC 8292 P-256 公開鍵検証、同一オリジン・スコープ通知 URL チェックを含む任意の BYO Web プッシュ（`modootoday.pwa.push`、`c: push`）が加わります。
- 1.21: 教材・論文向けの任意印刷拡張（`modootoday.print: {size: A4|Letter, footer: "..."}`、`author`/`authors` と任意の `affiliations`/`keywords` を使うページ `print: workbook|paper`、セクション `print: false|only|{break: none, page: landscape}`、スタイル指定ページの `---` 改ページと `details`/FAQ 展開印刷、`.mt-math` を除いた画面・印刷の自動採番）、`modootoday-check` の印刷検証、ヘッドレス Chromium による実 PDF QA 検証、未公開の `print` スターター（`example/print/`）が加わります。既存の `print: true` の出力は変わりません。
- 1.22: `modootoday.print` 有効時にページ操作メニューへ出る「印刷 / PDF で保存」ボタン（`print.js`、`data-mt-print-act`、`page_actions.print`、Markdown 版がなくても動作、厳格な CSP 準拠、`menu.js` による表示ボタンの矢印・Home・End キーボード移動）、テーマバージョン `>= 1.22.0` のスターター公開時の `modootoday-marketplace --write` 自動同期、集約チェック名を維持した並列 CI（`github-pages`、`jekyll39`）と Lighthouse バジェットのシャーディング、および `docs/` での `modootoday.search.palette: true`・`modootoday.schema.strict: true`・`docs/speculation-rules.json` 採用が加わります。`modootoday.print` を使わないサイトのマークアップは変わりません。
- 1.23: 任意の 2パス・ヘッドレス Chromium PDF ビルド（`script/pdf/build-pdf.mjs`、`script/pdf/outline.mjs`、しおり不一致ガードと `textContent` のみの `[data-mt-pdf-toc]` 目次差し込み）、条件付きスターターワークフロー PDF ステップ（`>= 1.23.0` かつ `modootoday.print.pdf: true`、条件付き `fonts-noto-cjk`）、非破壊の front matter 表キャプション（`tables: [{index, caption}]`、`mt-t` カウンター、23言語 `print.table`）、ヘッダー（`modootoday.print.header`）、ワークブック表紙メタデータ（`edition`、`date`、`author`/`authors`）、改ページ・しおりの調整、自己完結型の[印刷と PDF の移行](../recipes/print-migration.ja.md)チェックリストと `test/fixtures/sites/print-guide/` フィクスチャが加わります。既存の `print: true` の出力と `md-components v1` は変わりません。
- 1.24: 任意の Search v2 拡張（`fuzzy`、`synonyms`、重み付きランキング、`facets`、`assets/js/modootoday/chrome/search/` で遅延読み込み）、標準ライブラリ専用の OpenAPI 3.x 静的ジェネレーター（`modootoday-stubs --openapi=SPEC`）、任意の `script/media/{images,og-cards}.mjs`、ビルド時 `modootoday.backlinks: true`、`layout: feed` を包む薄い `layout: changelog-feed`、任意の SAM `0.2.0-draft` / Agent Skills Discovery `0.2.0`（`lib/modootoday/marketplace/v02/`）、`modootoday.marketplace` の `aipref` / `c2pa` サイドカー検証、`QA_TT=1` Trusted Types 強制監査、`webmcp.js` の `AbortSignal` 対応、`docs/recipes/standards/`・`docs/recipes/media/` レシピが加わります。既存の既定値（`0.1.0-draft`、`backlinks: false`）は変わりません。
- 2.0（**破壊的変更**）: 旧 Sass パーシャルパス 37 件（`core/chrome/`、`core/inline/`、`section/showcase/`、`section/structure/`）を削除し、上書き時はエラーになります（[旧 Sass パーシャルのパス](customize.ja.md#旧-sass-パーシャルのパス次のメジャー向け移行対応表)を参照）。`modootoday-check` の入れ子 JSON-LD `strict-schema` の既定を `true`（`--no-strict-schema` / `modootoday.schema.strict: false` で無効化可）、`script/tokens-json` の既定形式を `$schema` 付き DTCG `2025.10`（`--format=legacy` を維持）へ切り替えます。`search.js` を `chrome/search/{loader,query,fuzzy,rank,facets}.js` に分割し、任意のハッシュ付き ESM マニフェスト（`modootoday.asset_version: hash`、`_data/esm_manifest.json`）、コロケーション配置の試験投影（`src/components/content/callout/`、`script/components/components-build --check`）、段階的な CSS Anchor Positioning（`@supports (position-anchor: --mt-zoom)`）を導入し、```` ```diff ```` ブロックと段階的な `tabs.js` を維持します（`adr:modootoday/20261216141824`）。残存する `md-*` / `--md-*` CSS エイリアスはありません。
- 2.1: 決定論的な Sveltia CMS スキーマ生成（`modootoday-stubs --cms=sveltia [--out=admin]`、[Sveltia CMS セットアップ](../recipes/standards/sveltia-cms.ja.md)）、多言語 OpenAPI `c: tabs` サンプル（`cURL`/`JavaScript`/`Python`）と任意のクリック実行 `openapi-try.js` ファサード（厳格 CSP・HTTPS 専用・初期通信ゼロ）、依存ゼロの stdio Docs MCP サーバー（`script/mcp/docs-mcp.mjs`）と Cloudflare Worker `/mcp` レシピ（[Docs MCP ブリッジ](../recipes/standards/mcp-bridge.ja.md)）、`docs/guides/tools/` の純粋静的・厳格 CSP テーマカスタマイザーを追加します。既存の `2.0` 既定値は変わりません。
- 2.2: 任意の Track B Pagefind インデックス（`modootoday.search.engine: pagefind`、`!remote?`・`>= 2.2.0` ワークフローゲート、Track A は Search v2 を維持）、第 2 波 `src/components/content/` コロケーション拡張、CSS アセットハッシュ化（`script/assets/css-manifest.mjs`、`_data/css_manifest.json`、`_includes/modootoday/assets/css-hashes.html`、[Pagefind とアセットハッシュ](../recipes/standards/pagefind-and-hashing.ja.md)）、Cookie レス任意解析（`modootoday.analytics`: `plausible` | `umami` | `cloudflare`）、静的フォームの HTTPS 検証（`c: subscribe` / `contact`）、サンドボックスクリック実行 `code-preview.js`（[解析、フォーム、コードプレビュー](../recipes/standards/analytics-forms-preview.ja.md)）を追加します。既存の既定値は変わりません。
- 2.3: デプロイ可能な依存ゼロ Cloudflare Worker `/mcp` テンプレート（`script/mcp/worker-mcp.mjs`、`wrangler.toml.example`、Streamable HTTP MCP `2025-03-26`、`Accept: text/markdown` ネゴシエーション、RFC 8288 `Link` ヘッダー、[Docs MCP ブリッジ](../recipes/standards/mcp-bridge.ja.md)）、OpenAPI 3.1 の `webhooks`・上限付きローカル `$ref`・レスポンス例と GraphQL SDL・AsyncAPI ジェネレーター（`modootoday-stubs --spec=graphql:PATH|asyncapi:PATH`、[マルチプロトコル API 仕様](../recipes/standards/api-specs.ja.md)）、標準ライブラリ BibTeX/CSL-JSON・`.ipynb` 変換（`modootoday-stubs --academic=bib:FILE|ipynb:PATH`、[学術出版とノートブック](../recipes/media/academic-publishing.ja.md)）、ローカル開発ラッパー（`script/dev/serve.rb`、[Sveltia CMS セットアップ](../recipes/standards/sveltia-cms.ja.md)）を追加します。既存の既定値は変わりません。
- 2.4: 第 3・4 波コロケーション（`src/components/` 計 `26/56` コンポーネント、`components-build` 投影）、段階的 `commandfor` フォールバック（`assets/js/modootoday/chrome/invoker.js`）と Ruby Sass 3.7 互換 CSS `::scroll-marker`（`@supports selector(...)` 不使用）、決定論的統合監査レポート（`modootoday-check --report=json|md`）、SSRF 保護付きの任意の外部 HTTP リンク検査（`--links --external`）、翻訳ラグ追跡 CLI（`modootoday-stubs --translation-lag [--json]`、[監査レポートと翻訳ラグ追跡](../recipes/standards/audit-and-localization.ja.md)）を追加します。既存の既定値は変わりません。
- 2.7: 純粋安全 Rouge 互換 Rust 構文ハイライター、任意 `flat_urls` ディレクトリー分割（`--shard-depth=1|2`）、言語別 Search v2 シャード出力（`search.json`/`search-<lang>.json`、`--no-search`）、`jekyll-modootoday watch`、標準ライブラリ `jekyll-modootoday-native` CLI（`install`/`doctor`/`path`）、並列 `push` テスト付き 4 ターゲットリリースマトリクス（`+ windows-x86_64`）、`script/dev/serve.rb --native`、シェルプロンプト除去コピー・折り返し切替・`.mt-code-terminal`・構文コントラスト検証、任意 `modootoday-check --freshness[=DAYS]`、`modootoday-stubs --eject=<ns>/<id>|list`、MCP Skills（`skills/list`、`skill://`）、拡張された宣言型 WebMCP フォーム（`filter_items`、`subscribe_updates`、`api_request`）、コマンドパレット `<mark>` スニペットおよびクイックアクションを追加します。既存の `2.6` 既定値は変わりません。
- 2.5: 厳格な SemVer 2.0.0 と残余ゼロ完成方針（`adr:modootoday/20261225014501`）に基づく統合マイルストーンです。**56/56** コンポーネントのコロケーション（`components-build --check` で 100% 検証）、エッジ MCP の UTF-8 安全切り詰め・`resources/*`・`prompts/*`・追加ツール・Deno/Vercel アダプター（[Docs MCP ブリッジ](../recipes/standards/mcp-bridge.ja.md)）、任意の BYO `modootoday.ai_search`（`search-chunks`、`ask.js`）と API プレイグラウンド v2（DOM JSON ツリー、セッション限定認証、Go/Ruby/HTTPie サンプル、`graphql-try.js`、[AI 検索と API プレイグラウンド](../recipes/standards/ai-search-and-playground.ja.md)）、JSON Schema `2020-12`・ループバック開発オーバーレイ・`--federate`・`--snapshot-version`（[スキーマ、開発オーバーレイ、フェデレーション](../recipes/standards/authoring-dx-and-federation.ja.md)）、製本余白・2 段組み論文・SVG QR・Marimo `.py`・APA/IEEE CSL・`scale.rb`（[印刷・学術変換・規模ベンチマーク](../recipes/standards/print-academic-and-scale.ja.md)）、任意の `modootoday.indieweb`・`layout: slides`・対話型チャート・30 テーマロケール（[IndieWeb・スライド・対話型チャート](../recipes/media/indieweb-slides-and-charts.ja.md)）を追加します。既存の既定値は変わりません。
- 2.6: 任意の `modootoday.build` デュアルトラックビルドエンジン（`modootoday-stubs --precompute` による `_data/build_index.json`、`baseurl` 対応 `NavCache`、`DiffCache`、ページ・投稿/コレクション文書対応 `OutputCache`、`TransformBridge` ネイティブコンポーネント変換、ファイル分割 `modootoday-check --jobs=N`）と 3 ターゲット（`linux-x86_64`、`linux-arm64`、`macos-arm64`）の Sigstore 証明付きネイティブ FFI/CLI バンドル（`baseurl`・`--flat-urls` 対応）。`modootoday.build` 未設定の既存サイトの Track A 出力は変わりません。
- 2.8: 任意の `layout: rsl`（RSL 1.0 `rsl.xml`）+ `robots.html` `license:` ディレクティブ、`layout: json-feed`（JSON Feed 1.1）、`layout: mcp-card`（`.well-known/mcp.json`）、`modootoday.page_actions.open_in`（`claude`/`chatgpt`/`perplexity`）、トラッカーなしの `modootoday.feedback.endpoint`（`https://`）+ `comment:`（`feedback.js`）、`doc` `series:`/`series_order:` + `doc_reading_time`（韓国語 400 文字/分）、25 言語純粋安全 Rust ハイライター、Tier-3 `--theme-shell` 厳格 CSP HTML シェル、`/__mt_reload` SSE ライブリロード付きループバック専用 `jekyll-modootoday serve` を追加します。既存の `2.7` 既定値は変わりません。
- 2.9: 任意の `layout: api-catalog`（RFC 9727 `/.well-known/api-catalog`）、`layout: agent-card`（A2A `/.well-known/agent-card.json`）、MCP SEP-1649 `/.well-known/mcp/server-card.json`、`pages.yml` `include-hidden-files: true` 警告ガード、`modootoday-check --llms-budget[=TOKENS]`（既定 `100000`）、デプロイ可能なエッジ Markdown ネゴシエーション（`script/edge/markdown-negotiate.mjs` + Worker/Vercel/Deno アダプター）、任意の `modootoday.link_preview`・`modootoday.backlinks_graph`、Rust ネイティブ `_config.yml` 既定値（`--title`/`--lang`/`--preset`）・完全 `--theme-shell` クローム・ループバック `/__mt_reload.js` 自動リロードを追加します。既存の `2.8` 既定値は変わりません。
- 2.10: 任意のオフラインハイブリッド検索（`modootoday.search.hybrid`、`chrome/search/hybrid.js` BM25F + 任意 `search-vec.json` コサインとバイグラムフォールバック）、任意のサンドボックス JS コンソール実行機能（`modootoday.code_run`、`src/components/content/code-run/`、Trusted Types `modootoday-code-run`、`sandbox="allow-scripts"`）、`layout: mcp-card` の `format: sep-1649`（既存のフラット JSON 互換維持）、`modootoday-check --code-lint`・`--doc-drift[=MANIFEST]`、Rust ネイティブ `--theme-root=DIR`・`--emit-feeds`・`--no-feeds`（単独 `feed.xml`/`feed.json`/`robots.txt` と増分テーマ・サイトアセットコピー）、JS アセット上限の適正化（`59` コンポーネント）を追加します。既存の `2.9` 既定値は変わりません。
- 2.11: Cloudflare `Content-Signal`（`layout: robots` の `content_signal: {ai_train, search, ai_input}`）、任意の W3C `layout: tdmrep`（`/.well-known/tdmrep.json`）、SARIF 2.1.0 監査出力（`modootoday-check --report=sarif --output=PATH` とネイティブ `--report=sarif`）、オフライン Int8 ベクトル生成（`modootoday-stubs --search-vectors`、`jekyll-modootoday --emit-vectors`）、公式テーマスキル生成（`modootoday-stubs --agent-skill`）、事前コンパイル CSS バンドル（`script/assets/css-bundle.rb`、`--css-dir`）、ネイティブ単独パリティ（`--site-url`、`--no-twins`、`--no-diff-cache`、`--llms-budget`、`--freshness`）、CI の `QA_TT=1` 強制監査、機能別 CSS シート 9 件、30 言語 JS ラベルを追加します。既存の `2.10` 既定値は変わりません。
- 2.12: `_layouts/doc.html` の `doc_reading_time` 挿入を `sections.html` 実行後（`.mt-summary` があればその直後、なければ `</h1>` の直後）へ移し、`.mt-hero-lead`・`.mt-hero-plain`・`<h1>` -> `.mt-summary` の隣接関係を保ちます（`adr:modootoday/20261226220001`）。`ThemeSkill`（`--agent-skill`）をクラシック Pages 互換の `SKILL.md.txt`（`layout: null`、`index.json` の SHA-256 と一致する生 Markdown バイト列）へ切り替え、`modootoday-check` のバイトダイジェスト検証と `script/release-prep` 自動同期を追加します。Track A `pages-pdf.yml.erb` の `_site/` 所有権ガードを含め、AAA スターターエンジン（`adr:modootoday/20261226220002`: `modootoday-check --aaa` のテキスト/JSON/SARIF スコアカード、既定は助言・`AAA_STRICT=1` で失敗する `rake starters:aaa`、`>= 2.12.0` ゲートのスターター `pwa`/`search-vectors`/`agent-skill` スタブ同期、AAA オンボーディング `README.md.erb` `<=150L`、`pages.yml.erb` の `search-vectors --check`、`csp: true` スターターの `QA_TT=1` 監査）を追加します。既存の `2.11` 既定値は変わりません。
- 2.13: ビルド時 `modootoday-stubs SRC --image-dims [--write|--check]`（AVIF `ispe` ボックス解析対応の共有 `Modootoday::ImageSize`、ソート済み `_data/image_dims.yml`、Liquid・`jekyll-modootoday-transform` 自動 `width`/`height`/`decoding="async"` 注入、`ABI_VERSION = 1`）、任意の `modootoday.css: compact` モード（`modootoday-components.css` + 条件付き `modootoday-sections.css`）、`print/paper.css` gzip 上限の引き上げ（`768 B`）（`adr:modootoday/20261227073001`）；全 13 コンテンツレイアウトファイルへの汎用 `summary:`/`sources:` 描画（`detail` は `project`、`case-study`、`job`、`event`、`episode`、`record` を含み、ほかに `directory`、`reference`、`course`、`book`、`changelog`、`glossary`、`roadmap`、`feature`、`download`、`pricing`、`legal`。`answer.rb` の `SUPPORTED` は `status` も含む）と重複防止ガード（`adr:modootoday/20261227073002`）；MCP `2026-07-28` ステートレスコア（`server/discover`、`MCP-Protocol-Version` ヘッダーネゴシエーション、`2025-03-26` 互換）、SEP-2640 `skills/list`・`skills/get` RPC、`layout: mcp-card` への追加型 `protocolVersions`、WebMCP 二重バインディング（`document.modelContext ?? navigator.modelContext` + 任意 `waitForToolsUntil`、`search.js` 遅延 import ガード拡張）（`adr:modootoday/20261227073003`）；任意の JS なし折りたたみ `c: filetree`（`collapse: true`、任意 `open: true`）、任意の `modootoday.backlinks_graph: global`（上限 120 ノード、`backlinks-global.js` 動的 import、セマンティックフォールバック一覧）、`modootoday.math.mode: static` でのインライン静的 MathML（`$...$`、`kind: "inline"`、`<span class="mt-math-inline">`）（`adr:modootoday/20261227073004`）；`parse_security_txt` の外側引用符除去、空 `url:` の `robots.txt` Sitemap 案内改善、Rust ネイティブ `c:` セクション描画（`crates/jekyll-modootoday-render/src/standalone/sections.rs`: `callout`、`cards`/`features`、`steps`、`faq`）（`adr:modootoday/20261227073005`）を追加します。既存の `2.12` 既定値は変わりません。
- 2.14: `v2.13` の残課題を完了します。`backlinks-global.test.js` を `test/js/doc/` へ移動して CI で実行し、`backlinks-global.js` の多言語 `data-label-filter-placeholder`/`data-label-filter-aria` 連携と全 30 ロケールファイル（`i18n/` 計 32 ファイル）への 7 新規キー追加、`math.html` の `<pre>`/`<code>` タグ一致・末尾タグ計数および `figures.rb` のバックスラッシュ偶奇走査（`\\$x$`）、単独 Rust パイプラインへの `_data/image_dims.yml`（シンボリックリンク安全な `standalone/image_dims.rs`）およびネイティブ `c:` セクション（`callout`、`cards`/`features`、`steps`、`faq`）連携を行います（`ABI_VERSION = 1`、`adr:modootoday/20261227203501`）。さらに `lib/modootoday/stubs/openapi/v32.rb` で OpenAPI 3.2 の `QUERY` メソッド・`itemSchema` ストリーミングメディア型（`text/event-stream`、`application/x-ndjson`、`application/jsonl`、`application/json-seq`）・循環安全な階層型 `tags` パンくず（`parent`、`kind`、`summary`）を追加し（`adr:modootoday/20261227203502`）、A2A Agent Card v1.0 対応（`protocolVersion: "1.0"`、追加型 `supportedInterfaces` と RFC 7515/8785 JWS `signatures`、既定 `"0.3.0"` 維持、`adr:modootoday/20261227203503`）、スクリプトなしのクリック読み込み `modootoday.comments` `provider: bluesky | mastodon`（`bluesky_handle`、`mastodon_host`、ページ別 `comments_url`/`bluesky_uri`/`mastodon_url`、初期スクリプト・通信ゼロ、`textContent` 専用 DOM、`adr:modootoday/20261227203504`）、決定論的 `modootoday-stubs SRC --shortlinks [--write|--check|--json|--quiet]`（`/s/<id>/` 静的リダイレクト、`_data/shortlinks.yml`、`short_id:` front matter、`page-actions` の「短縮リンクをコピー」ボタン）と週次 `maintenance.yml.erb` テンプレート（[短縮リンクとメンテナンスワークフロー](../recipes/system/maintenance-workflow.ja.md)、`adr:modootoday/20261227203505`）を追加します。既存の `2.13` 既定値は変わりません。
- 2.14.1: `c: filetree` `<details><summary>` のターゲットサイズ（`min-block-size: 1.5rem`、`line-height: 1.75`、WCAG 2.2 SC 2.5.8）を修正し、Kramdown HTML の 1 行インライン `$...$` 静的数式を線形純粋 Liquid パスで描画し、Liquid の `image-dims.html` と Rust の `transform_image_dims` の双方で `page.url` を基準に相対 `../` 画像パスを解決します。
- 2.15: Track B の `TransformBridge` が `<img ` を含む場合に `_data/image_dims.yml` で変換を起動し、`image_dims`・`baseurl`・`page_url`・`code_annotations` を転送するよう修正し、`_includes/modootoday/assets/registry.html` の上限付近の JS gzip 予算 8 件を調整します（`webmcp` 896、`backlinks-graph` 1920、`menu` 896、`chart-interactive` 2304、`search-hybrid` 3968、`push` 1792、`palette` 2944、`chips` 896、`adr:modootoday/20261228194501`）。単独 Rust エンジン（`ABI_VERSION = 1`、新規依存なし）に 5 種の追加 `c:` セクション（`filetree`、`details`、`quote`、`cta`、`timeline`）と `_data/shortlinks.yml` からの決定論的 `/s/<id>/index.html` リダイレクト（`global_digest` に含有）を追加します（`adr:modootoday/20261228194502`）。任意の `modootoday.code_annotations: true`（既定 `false`）で JS なし・構文保持の `[!code ++]`・`[!code --]`・`[!code highlight]`・`[!code focus]` 末尾コメントマーカー（Liquid/Rust パリティ）を追加し（[コード注釈](../recipes/docs/code-annotations.ja.md)、`adr:modootoday/20261228194503`）、宣言型エッジ応答ヘッダー（`script/edge/headers.mjs`: `Content-Usage`、`Content-Signal`、`Speculation-Rules`、RFC 8288 `Link`）、任意の `layout: bot-auth`（`/.well-known/http-message-signatures-directory`、RFC 9421 公開鍵専用 JWKS ディレクトリー）、および任意の MCP Apps `ui://` メタデータ（`script/mcp/lib/apps.mjs`、`/mcp-apps.json` または `/_data/mcp_apps.json`）を追加します（[Web Bot Auth と MCP Apps](../recipes/system/bot-auth-and-mcp-apps.ja.md)、`adr:modootoday/20261228194504`）。既存の `2.14` 既定値は変わりません。
- 2.16: `v2.15` の P2 課題を解消し（MCP Apps の `initialize` `capabilities.ui: {}`・`mimeType` 許可リスト・HTML `resources/read` 既定 `_meta.ui.csp`、`css-manifest.mjs` の Liquid `imports.html` パーシャルハッシュ化、`registry.html` の 150 行以内整理、AAA 探索チェックへの `http-message-signatures-directory`・`mcp-apps.json` 追加、`adr:modootoday/20261229011501`）、JS なしの Expressive Code DX（`modootoday.code_line_numbers: true`、`[!code title:...]`、`[!code word:...]`、`adr:modootoday/20261229011502`）、単独 Rust パリティ（`code_annotations`/`code_line_numbers` 設定・キャッシュ対応、`prune_shortlinks`、再帰 `%252e%252e` デコード拒否、9 ロケール短縮リンクリダイレクト、ネイティブ `pricing`/`linkcards`/`params`/`gallery` `c:` セクション、`adr:modootoday/20261229011503`）、RFC 9842 `Use-As-Dictionary`（`script/edge/dictionary.mjs`）、A2A v1.0 RFC 8785 JCS/JWS 検証（`agent_card_jcs.rb`）、`modootoday-stubs SRC --ide`（[圧縮辞書と IDE スキーマ](../recipes/system/compression-dictionaries-and-ide.ja.md)、`adr:modootoday/20261229011504`）、プログレッシブ CSS カルーセル（`@supports (scroll-marker-group: after)`）、`--csl=chicago`、安全な `ipynb` 出力（`text/markdown`、`text/latex`、サニタイズ済み静的 `image/svg+xml`、`adr:modootoday/20261229011505`）を追加します。既存の既定値は変わりません。
- 2.17: `c: tabs` + `[!code title:...]` 互換性（`tabs.js` の安全な DOM ラップ）、JS なし開始行番号 `[!code start:N]`（`1..999999`、`data-mt-ln` + CSS `attr(data-mt-ln)`）、`registry.html` 圧縮整理（`adr:modootoday/20261229104501`）、`modootoday.page_actions.open_in` の `gemini`/`grok` 拡張と任意の JS なし・トラッキングなし `modootoday.doc_feedback`（`adr:modootoday/20261229104502`）、単独 Rust `sections/` モジュール整理と残り 5 種の静的 `c:` セクション（`install`、`subscribe`、`tabs`、`accordion`、`split`）による完全パリティ（`adr:modootoday/20261229104503`）、オフライン標準ライブラリ OpenSSL A2A JWS 署名検証（`well_known/jcs/verify.rb`）および厳格な MCP エッジ `Origin`・`MCP-Protocol-Version`・`MCP-Session-Id` 検証（`script/mcp/lib/origin.mjs`、`adr:modootoday/20261229104504`）を追加します。既存の既定値は変わりません。
- 2.18: `target="_blank"` リンクで `rel="noopener noreferrer"` が重複する不具合を修正し（`_includes/modootoday/links/content.html`）、標準ライブラリの HTML5 重複属性チェッカー（`lib/modootoday/check/page/a11y/dup_attrs.rb`）、`bundle exec rake fix`・`sh script/ci/fast-gate`、`PillarUx::FEATURE_KEYS` の更新（`code_annotations`/`code_line_numbers`/`doc_feedback`）、パッケージメタデータの同期を追加します（`adr:modootoday/20261230105001`）。Liquid・Rust の両方に任意の JS なし `[!code collapse]`/`[!code collapse:<label>]`/`[!code collapse:end]`、削除行と要約文言を除いてコピーする `extractCodeText`（`code-copy.js`）、18 件の共有パリティコーパス `test/fixtures/code-dx/cases.json` を追加します（`adr:modootoday/20261230105002`）。ランタイム非依存の MCP `2026-07-28` キャッシュヒント（`ttlMs`、`cacheScope: "public"`）および `Vary: Origin, MCP-Protocol-Version` 付きの弱い `ETag`/`304`（`script/mcp/lib/cache.mjs`）、`.mt-split-start` の段階的な CSS `reading-flow: grid-rows` とセマンティックな `::target-text` スタイルを追加します（`adr:modootoday/20261230105003`）。Rust の `cli/src/{http,config_read}/` と `render/src/theme/` を分割し、単独 `--theme-shell` に `webmcp`・`doc_feedback`・`page_actions.open_in` のパリティを追加します（`adr:modootoday/20261230105004`）。既存の既定値は変わりません。

`##` 見出しより少ない `sections:` 項目を許していた 1.0 以前の草案を使っていたなら、残りの見出しごとに `notes` のような名前だけを足してください。今は数が一致する必要があり、`modootoday-check` がページと両方の数を報告します。

`name:` を書いた `resume` や `links` のページは、人の名前ではなくファイル名（`resume.md`）を表示していました。Jekyll がページの `name:` をファイル名に置き換えるためです。キーを `display_name:` に変えてください。変えるまではページのタイトルが表示され、`modootoday-check` が警告します。

### 1.x から 2.0 への移行

本文 Markdown の規則（`RULES.md` の `md-components v1`）は変わりません。`1.24` から `2.0` へ移る際は、下の破壊的変更と既定値変更を確認してください。

1. **旧 Sass パーシャルの削除**: `core/chrome/`、`core/inline/`、`section/showcase/`、`section/structure/` で上書きしていたファイルは、[カスタマイズ](customize.ja.md#旧-sass-パーシャルのパス次のメジャー向け移行対応表)の 37 件対応表に沿って `components/<ns>/_<id>.scss` へ移してください。`modootoday-check` は旧パスの上書きをエラーで報告します。
2. **入れ子 JSON-LD `strict-schema` の既定を `true` に**: 報告される入れ子オブジェクトのエラーを修正するか、移行中は `--no-strict-schema`（または `modootoday.schema.strict: false`）を指定してください。
3. **DTCG `script/tokens-json` の既定形式を `2025.10` に**: 旧形式が必要な場合は `--format=legacy` を指定してください。
4. **検索モジュール分割とハッシュ付き ESM マニフェスト**: `search.js` は `registry.html` の `deps` を通じて `chrome/search/{loader,query,fuzzy,rank,facets}.js` を読み込みます。`modootoday.asset_version: hash`（`_data/esm_manifest.json`、インライン `importmap` なし）でモジュール単位のハッシュを有効にできます。
5. **コロケーション配置の試験導入**: `src/components/content/callout/` が `script/components/components-build --write` / `--check`（`rakelib/fix.rake`、CI）で決定論的に投影されます。
6. **コード行マークとスクリプトなしタブ**: `adr:modootoday/20261216141824` の再評価により、クラシックな GitHub Pages 互換性と WAI-ARIA 操作のため ```` ```diff ```` ブロックと段階的な `tabs.js` を維持します。
7. **`md-*` CSS エイリアス**: 残存する `md-*` / `--md-*` CSS エイリアスはありません（`adr:modootoday/20261029224200`）。

### 1.5 の見た目

1.5 は既定のスタイルをフラットでニュートラルにします。ニュートラルなグレーの段階、不透明な 4rem のヘッダー、メニューと検索結果以外は影なし、枠線だけのアラート、浮き上がらないボタンとカード、ウェイト 600 の見出し、行の高さ 1.75 の本文です。見出しは小さくなり行が均等に分かれ（すべての幅で h1 2rem、h2 1.5rem、h3 1.25rem）、韓国語・日本語・中国語のページは言語ごとのフォントを使い、日本語はブラウザーが対応していれば文節で改行します。トークン名はそのままで、値だけが変わります。`modootoday.theme_color` のダークモードの既定値も新しいページ背景の `#0a0a0a` になります。1.4 の色、サイズ、影を残すには、トークンブリッジに以前の値を書いてください。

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

`modootoday.theme_color: {light: "#ffffff", dark: "#0d1117"}` もあわせて設定してください。ヘッダーのぼかし、アラートの帯と背景色、ボタンの浮き上がりはなくなり、自分の `site_css` でのみ戻せます。

ヘッダーはどの幅でも高さ 4rem の 1行のままです。64rem より狭いとリンクはメニューボタン（`.mt-nav-sheet`）の中に移り、グループのリンクを行内に並べ直していた `.mt-nav-flat` はなくなりました。`.mt-nav-flat` に書いたルールは `.mt-nav-sheet` を対象にしてください。見出しには `scroll-margin-top` がなくなり、アンカーへ移動するとページの `scroll-padding-top` によってヘッダーの下に収まります。サイト名は `.mt-site-title` の中の `span.mt-site-name` になりました。長い名前は行の中で 2行目を使い（64rem より狭いと 1 段小さい文字）、場所より長い単語はドットの後ろで（「modoo.」の次の行に「today」）、それでも収まらなければどこででも折り返します。2行目を超える部分は文字が切れる代わりに省略記号で終わります。タイトルの `white-space` や `text-overflow` に書いたルールは `.mt-site-name` を対象にしてください。

コールアウト、引用、図も同じフラットなスタイルになります。コールアウトは内側の余白 1rem の細い枠で、種類の色は 16px のアイコンと見出しだけに付きます。本文の引用は開始側に 2px の線が付き(以前は 3px)、`c: quote` セクションは背景を塗ったカードではなく、同じ線の付いた大きめの引用になります。図、SVG の図の枠、埋め込みの角は 8px(`radius`、以前は `radius-lg`)、キャプションは 14/20 で、`.mt-illustration-tag` バッジは絵に重ならず絵の上に置かれます。コールアウトのルールはコアシートを離れて `content/inline.css` に、図と埋め込みのルールは `media/figure.css` に移り、そのどれかがあるページだけがこれらのシートを読み込みます。部分ファイルは `components/core/inline/` のパスのままなので、サイトで上書きしたファイルも引き続き効きます。`modootoday.css: bundle` ではコアシートにそのまま含まれます。

ボタン、バッジ、タブ、カードも同じフラットなスタイルになります。ボタンは高さ 40px(ヒーローでは 48px)、文字は 14/20 で太さ 500 です。主要な操作(ヒーローや `c: cta` のボタンの行の最初のリンク、マーケティングページと詳細ページのレイアウトの最初のボタン)は無彩色で、前景色で塗り、文字は背景色です。アクセントカラーは既定では何も塗りません。アクセントカラーで塗ったボタンを残すには、サイトのスタイルシートで新しいフックを設定してください: `:root { --mt-button-primary-bg: var(--mt-primary); --mt-button-primary-fg: var(--mt-primary-foreground); }`。バッジは `accent` の塗りの上の 20px のチップで、状態のバッジは色を 6px の点で示し、リンクのバッジには下線が付かなくなりました。タブは 40px で、選択中のタブの下に 2px の前景色のバーがあります。機能カードとリンクカードはセクションに収まるだけ 16rem の列を並べ(`cols-<n>` はウィンドウではなくセクションの幅で数えます)、リンクカードはフォーカスリングをカード全体に描きます。パンくずリストでは、各矢印が前の項目の末尾に付きます。

ヒーロー、料金プラン、`c: cta` セクションもフラットになります。行動を促すセクションには色付きのパネルがなく、見出しとボタンはドキュメントページでは本文の列の開始側に、それ以外のページでは中央に置かれます。ヒーローの見出しの大きさは新しいフック `--mt-hero-title-size`(既定値 `clamp(2.5rem, 1.5rem + 3vw, 3.5rem)`)、太さは 600 で、ラテン文字には -0.04em の字間を付け、韓国語・日本語・中国語には付けません。リード文は 18/28 で、幅は最大 36rem です。ショーケースのヒーローは同じ幅の 2列に分かれ、文字の後ろにグラデーションではなく単色のパネルを置き、2つ目の操作をテキストリンクで示し、48rem 未満ではシーンを全幅の 16:9 の帯にします。強制カラーモードでは写真とパネルを隠します。料金プラン(`c: pricing` と `pricing` レイアウト)は細い区切り線のある 1つの枠付きグリッドになります。おすすめのプランは明るいセルで、上の角にラベルがあり(2px の枠線はなし)、どのプランのボタンもプランの幅いっぱいで一番下に並びます。44rem より狭いグリッドではプランを縦に積みます。月額/年額の切り替えは選んだ側を前景色で塗ります。

記事は `narrow` の幅(40rem)で 18/28(韓国語・日本語・中国語は 18/32)になり、タイトルは `clamp(2.5rem, 2rem + 2vw, 3rem)` です。タグのフッターはページのメタ情報の行の下に 2 本目の線を足さなくなりました。カバーと本文の画像は角が 8px で、細い枠線が付きます。記事カードは箱をなくし、16:9 のカバーに角と枠線があり、タイトルは 18/28・太さ 600 でホバー時に下線が付き、抜粋は 2行で切れ、グリッドとマガジンの一覧は 18rem の列と 2rem の間隔を使います。ブログの一覧にも記事と同じパンくずリストが表示されます。

フッターは塗りがなくなり、余白が広がりました(上 3rem、下 2rem)。テーマが `_data/nav/footer.yml` からフッターを描けるようになりました([カスタマイズ](customize.ja.md#フッター)を参照)。検索結果は一致した語を示し、エラーレイアウトはリンクだけの本文の段落をチップの行で表示します。ステータスコードは太さ 600 の前景色です(以前は太さ 800 のアクセントカラー)。

どのレイアウトも 3つの幅のどれかを使います。本文は `measure`(45rem)、グリッドは `container`(75rem)、法的なページ・リンクページ・履歴書・検索フォームは `narrow`(40rem)です。詳細ページ、ディレクトリレイアウト、マーケティングページ、ドキュメント拡張のページと `search` ページの段落と通常のリストは、コンテナいっぱいに広がらず `measure` で止まるようになりました。4列以上の表では 1列目より後のコードが折り返せるので、そうした表はスクロールせずに本文の列に収まります。

### 1.5 でページがテーマを読み込むしくみ

コアシートに残るのは、トークン、基本要素のルール、ヘッダー、ナビゲーション、テーマ切り替えボタンだけです。ほかのコンポーネントは、それを使うページだけがコアシートのすぐ後に読み込むシートに移り (コード、コールアウトとバッジ、図、ページ下部のナビゲーション、ヒーロー、バナー)、コンテキストシートは `assets/css/modootoday/<group>/<name>.css` に移りました。ルールと順序は同じなので、ページの見た目は変わりません。テーマのスクリプトは `assets/js/modootoday/<group>/<name>.js` の ES モジュール (`<script type="module">`) になり、ヘッダー検索は初めて使うときに読み込みます。

- `assets/css/modootoday.scss` を上書きしている場合は、1.5 版をコピーするか、サイトのコピーを削除してください。古いコピーでもビルドはできますが、移ったコンポーネントがコアシートにも残り、ページがそのルールを 2回読み込みます。
- テーマのシートやスクリプトを手で読み込んでいる場合 (`head-custom.html` など) は、新しいパスを使い、スクリプトには `type="module"` を付けてください。
- サイトのスタイルシートがテーマのコンポーネントを上書きする場合は、`site_css` で読み込んでください。常にすべてのテーマシートの後に来ます。
