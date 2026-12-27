---
lang: ja
permalink: /ja/guides/performance/
translation_of: true
source_rev: sha256:2fd9790d8297
nav_order: 75
title: パフォーマンス
description: ページごとに読み込むファイル、CDN で長くキャッシュするためのバージョン付きアセット URL、CI が守るサイズ予算を説明し、サイトを軽く保つ方法を示します。
last_modified_at: 2026-12-27T09:26:18+00:00
---
# パフォーマンス

テーマは、そのページが使う CSS と JavaScript だけをページに送ります。テーマのファイルにはすべてバージョン付きの URL を使うため、サイトの前段にある CDN でファイルを長くキャッシュできます。

## ページが読み込むファイル

| アセット | 読み込むページ |
|---|---|
| `assets/css/modootoday.scss`（`modootoday.css` にコンパイルされるコアシート: トークン、基本要素、ヘッダー、ナビゲーション、テーマ切り替えボタン） | すべてのページ |
| コンポーネントシート (`content/code`、`chrome/doc-nav`、`content/inline`、`marketing/hero`、`content/extras`、`media/figure`、`chrome/banner`、`chrome/footer`)。コアシートのすぐ後に読み込む | 本文かページ下部がそのシートを使うページ |
| コンテキストシート (`docs/doc`、`chrome/search`、`content/loading`、`content/lists`、`content/anchor`、`structure/bleed`、`chrome/terminal`、`media/visual`、`media/zoom`、`data/filter`、`data/table`、`data/table-stack`) | レイアウトか本文がそのシートを使うページ |
| セクションシート (`tabs`、`faq`、`pricing` など) | `sections:` でそのコンポーネントを使うページ |
| `chrome/menu.js`、`chrome/theme-toggle.js`、`chrome/search-keys.js` | ヘッダー、テーマ切り替えボタン、検索インデックスがあるページ |
| `chrome/search.js`（`text/normalize.js` を含む）と `search.json` | 読者が初めて検索ボックスにフォーカスしたとき、または `/` か Ctrl+K を押したとき |
| `content/code-copy.js` | コードブロックがあるページと、ページ操作メニューがあるページ |
| `content/scroll-region.js` | コードブロックか表があるページ |
| `data/table-stack.js` | 本文に表があるページ |
| `structure/tabs.js`、`structure/accordion.js`、`blog/share.js` | タブ、アコーディオン、ブログのレイアウトを使うページ |
| `data/filter.js`（`data/filter-chips.js`、`text/normalize.js`、`dom/config.js` を先読み） | `filter:` か `filter_text:` を使うページ |
| `data/chart.js`（`data/chart-table.js`、`theme/current.js` を先読み）、サイトの Chart.js の後 | `modootoday.chart` がサイトの Chart.js（`src`）を指すとき、グラフのあるページ |
| Mermaid と KaTeX | 有効にしたとき、図か数式のブロックがあるページ |
| `pwa/register.js`(オフラインページでは `pwa/offline.js` も) | `modootoday.pwa.enabled: true` のとき、すべてのページ |
| `pwa/update-toast.js` と `chrome/toast` | サービスワーカーが新しいテーマのファイルを受け取って待っているページ、またはネットワークが切れたページ(どちらもオフライン用に保存) |
| サイトの `site_css` のシートと `preload` のヒント | すべてのページと、front matter で追加したページ |
| サイトの `scripts` のモジュール（そのシートと、モジュールが読み込むテーマのヘルパーを含む） | ヒーローかセクションが `script:` で名前を指定したページ |

`data/table-stack.js` は、`c: params` の表、`mt-table--stack` か `mt-table--dl` クラスの付いた表、そして 40rem より狭いときに 3列以上の表とスクロールが必要になる 2列の表を積み重ねます。

`chrome/footer` は、`_data/nav/footer.yml`(またはページの言語の `footer-<lang>.yml`)に列があるときに読み込みます。

テーマのスクリプトは ES モジュール (`<script type="module">`) です。`defer` と同じく、ページを読み終えた後に順番に実行されるため、最初の描画を妨げません。モジュールが読み込むファイルには `<link rel="modulepreload">` が付き、1つずつ順に取得せず一緒に取得します。クラシックスクリプトは、`csp: strict` のときにファイルから読み込む小さなペイント前テーマスクリプト (`chrome/theme-init.js`) だけです。最初の描画より前に実行する必要があるためです。`modootoday.css: bundle` にすると、すべてのシートがコアシート 1 枚にまとまります（PWA の通知だけは、表示するときに専用のシートを読み込みます）。`modootoday.css: compact` はコアシートを小さく保ったままコンポーネントシートを `modootoday-components.css` にまとめ、セクションシートを使うページだけ `modootoday-sections.css` を読み込みます（[設定](configuration.ja.md)を参照）。`print/paper.css` の gzip 上限は `768 B` です。バンドルは、シートごとのサイズ上限と引き換えにリクエストを 1 つにします。バンドル自体に上限はなく、サイズはサイトが有効にしたコンポーネントの合計です。このページの上限とサイズは、圧縮した CSS (`sass: {style: compressed}`) を前提にしています([最小限の設定](install.ja.md#最小限の設定)を参照)。`modootoday.pwa` をオンにすると、サービスワーカーが `pwa/worker.js` を 1 度読み込んでテーマのファイルと一緒に保存します。ページはこのファイルを読み込みません([インストールできるサイト](../recipes/pwa.ja.md#オフラインで読む)を参照)。

スタイルシートがすでにキャッシュにあり、ページ自体の到着が遅いと、ブラウザーはヘッダーを読み終える前に描画することがあります。すべてのページには `<link rel="expect" href="#mt-main" blocking="render">` があり、Chromium は `main` が始まるまで(その時点でヘッダーは完成しています)最初の描画を待ちます。ほかのブラウザーはこの行を無視します。サイドバーのあるドキュメントページは、幅も下にあるマークアップではなく `body` のクラスで決まります。

## 長いページ

`modootoday.content_visibility: true` にすると、長いページのうち画面外の部分は、読者がその近くまでスクロールするまでブラウザーが描画を省くので（`content-visibility: auto`）、長いページの最初の表示が速くなります。対象はドキュメントページの通常の `sections:`、年別アーカイブの各年、変更履歴ページの各リリースです。コンポーネントセクション（`c:`）と `bleed:`、`decor:` のセクション、アドレスのリンク先を含むセクションはこれまでどおり描画します。省いた部分もページ内検索、ページ内リンク、スクリーンリーダーからはそのまま使え、印刷ではすべてを配置します。一度描画されるまでは高さを 20rem（広い画面とスマートフォンでの通常セクションの高さの中央値の間）として数えるため、最初に下へ進むときはスクロールバーと[読み進み表示](accessibility.ja.md#読み進み表示)のバーの動きが不均一になることがあります。

## バージョン付きアセット URL

テーマのスタイルシートとスクリプトの URL には、末尾に `?v=` とテーマのバージョンが付きます (例: `modootoday.css?v=X.Y.Z`)。GitHub Pages はこのクエリを無視して同じファイルを返します。CDN はクエリもキャッシュキーに含めるため、ファイルを 1年キャッシュしても、新しいテーマのリリースはすぐ訪問者に届きます。

| `modootoday.asset_version` | クエリ | 使う場面 |
|---|---|---|
| `theme` （既定） | `?v=X.Y.Z` | テーマのファイルがテーマのバージョンと一緒にしか変わらないとき |
| `build` | `?v=X.Y.Z-a1b2c3d` | サイトでテーマのファイル (Sass パーシャル、スクリプト) も上書きするとき |
| `false` | なし | アセットのバージョンを自分で管理するとき |

`build` は、GitHub Pages では `site.github.build_revision` のコミットを、それ以外ではビルド時刻を使います。

クエリが付くのはテーマ自身の CSS と JavaScript、`site_css` に登録したシート、そして `modootoday.scripts` の項目の `src` と `css` のファイル（ヒーローのモジュールとウィジェット）です。`theme` では自作のファイルを直しても URL が変わらないので、テーマのリリースの間にファイルが変わるなら `build` を使ってください。それ以外のスタイルシート、画像、フォントの URL は変わらず、`preload` のヒントも同じです。ヒントはページやスタイルシートが要求する URL と一致する必要があり、違うとブラウザーがファイルを二度ダウンロードします。

## CDN で長くキャッシュする

GitHub Pages は `Cache-Control: max-age=600` を返します。前段に CDN を置くなら、テーマのファイルはもっと長くキャッシュしてください。Cloudflare のキャッシュルールの例は次のとおりです。

| 項目 | 値 |
|---|---|
| 条件 | URI パスが `/assets/css/modootoday` か `/assets/js/modootoday` で始まり、クエリ文字列に `v=` がある |
| Edge TTL | 1年、オリジンのキャッシュヘッダーを無視 |
| Browser TTL | 1年 |
| キャッシュキー | クエリ文字列を含める （既定） |

HTML の TTL は短くしておくと、デプロイ後に新しい `?v=` がすぐ行き渡ります。

`?v=` が付くのは、ページが読み込むファイルだけです。そのファイルがインポートするモジュール (`text/normalize.js` など) と `modulepreload` のヒントには付けません。URL を一致させるためです。そのため、このルールではオリジンの 10分のキャッシュのままになります。デプロイ後の 10分間は、新しいモジュールがキャッシュされた古いモジュールを読み込むことがありますが、テーマはマイナーリリースの中では共有モジュールがエクスポートする名前を変えないので、そのままでも動きます。

## サイズ予算

テーマの CI は、ページを予算より重くする変更を失敗にします。

- テーマのスタイルシートとスクリプトを 1つずつ、それぞれの上限と比べます (gzip バイト数)。上限は 4 種類のビルド (github-pages と Jekyll 4、それぞれ `css_layers` のオフとオンの圧縮ビルド) で測った最大の gzip サイズに 10% を足した値で、テーマのアセット表のそのファイルの行に書いてあります。機能が大きくなっても、変わるのはその上限だけです。
- ページの種類 (ドキュメント、ランディング、ブログ、コンポーネントのページ、モジュールスクリプトのビジュアルがあるページ、リストのフィルターがあるページ、レコードのページ、グラフのページ) ごとに、1ページが読み込む CSS と JavaScript (インポートするモジュールを含む) のうちテーマの分を、それらのファイルの上限の合計と比べます。1ページあたり CSS 8 KiB、JavaScript 6 KiB、テーマのスタイルシート 6 枚という目標は警告として知らせるだけです (すべてのコンポーネントをわざと読み込むコンポーネントのページと、gzip で約 70 KB の Chart.js を載せるグラフのページは除きます)。
- サンプルページに[厳格な Content Security Policy](../recipes/csp.ja.md) をかけたときの違反 0件 ([デモ](https://modootoday.github.io/jekyll-theme-modootoday-docs-starter/ "new-window"))

## ビルドと CI のパフォーマンス

- **Track A（`remote_theme:`）の CLI 検証**: `1.18.0` 以上に固定したスターターは、`gem install jekyll-theme-modootoday` の代わりに決定論的・依存なしの `modootoday-cli-vX.Y.Z.tar.gz` リリースアセットを取得します。展開前に `SHA256SUMS` と添付のオフライン Sigstore バンドルを検証するため、スターターの権限は `contents: read` のままです。`nokogiri` は任意で、`--links` を指定する場合のみ必要です。
- **Track B（GitHub Actions）のビルドキャッシュ**: スターターのワークフローは `Gemfile.lock`、`_config.yml`、`_config.demo.yml` のハッシュによる厳密なキーで `.jekyll-cache` をキャッシュします。ページ横断の出力（`nav`、`sitemap`、`llms*.txt`、`search.json`、`hreflang`）が古くならないよう、全体の `--incremental` ビルドは無効のままにします。
- **並列ドキュメントサイト QA**: CI はドキュメントサイトの検査をビルド、シャーディングした Chromium 監査（`QA_SHARD`）、WebKit オフラインスモークの各ジョブに分割しつつ、集約チェック名 `docs site QA` を維持します。`QA_SHARD` 未設定時は、ローカルの `npm run qa` が全件を実行します。
- **ヒーローの優先度と読み進み表示**: 主なヒーロー・カバー画像は `loading="lazy"` なしで `fetchpriority="high"` を出し、同一ページでの重複を避けます。`reading_progress` は `@supports (animation-timeline: scroll())` の JS なし CSS バーを維持します。`content_visibility: true` との併用は[長いページ](#長いページ)を参照してください。
