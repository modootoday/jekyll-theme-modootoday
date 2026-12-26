---
lang: ja
permalink: /ja/recipes/site-types/
translation_of: true
source_rev: sha256:860a92c6e84d
nav_order: 30
title: サイトの種類
description: 製品、会社、ドキュメント、ブログとニュース、個人、コミュニティのサイトをどのレイアウトで作るか、そしてどのサイトにも必要なシステムページを 1 ページにまとめます。
last_modified_at: 2026-12-26T08:41:38+00:00
---
# サイトの種類

各節では、1種類のサイトを作るレイアウトとその組み合わせ方を説明します。節ごとにリンクしたレイアウトのグループに、すべての front matter のキーとレイアウトごとのライブデモがあります。動くサイトから始めるなら、14 の[スターターサイト](../guides/install.ja.md#スターターサイト)から1つをコピーしてください。どのスターターも下の種類の1つを組み合わせてあり、それぞれにライブデモがあります。

## 製品サイト

`/` を `feature` ページにし、`actions:` で `/pricing/` と `/download/` にリンクします。料金プランは 1つの `pricing` ページにまとめ、`download` の `version` と `date` はリリースに合わせて設定し、フッターから `brand` ページにリンクします。4ページは `modootoday-marketing.css` を共有するので、訪問者が読み込むのは 1回だけです。

レイアウト: `feature`, `pricing`, `download`, `brand`。[マーケティングページ](../layouts/marketing/index.ja.md)にあります。

## 会社のページ

人は `team`、採用は `jobs` と募集ごとの `job` ページ、連絡方法は `contact`、規約とプライバシーは `effective` の日付を付けた `legal` で作ります。サイトの `publisher` を 1 度設定すれば、すべてのページの構造化データが同じ Organization を指します。

レイアウト: `team` と `jobs` は[ディレクトリレイアウト](../layouts/directory/index.ja.md)、`job` は[詳細ページ](../layouts/detail/index.ja.md)、`contact` は[マーケティングページ](../layouts/marketing/index.ja.md)、`legal` は[文書](../layouts/documents/index.ja.md)にあります。

## ドキュメントサイト

ドキュメントのホームはセクションごとにカードを 1 枚置いた `hub` にします。`reference` の members は CLI や API から生成し、リリースごとに `changelog` に追記し、共通の言葉は 1つの `glossary` にまとめてガイドから `/glossary/#term` でリンクします。これらのページは `modootoday-docs-extra.css` を読み込み、ガイドのページは基本のシートだけを使います。

レイアウト: `hub`, `reference`, `changelog`, `glossary`。[ドキュメント拡張](../layouts/docs-extra/index.ja.md)にあります。

## ブログやニュースのサイト

ホームを `blog` ページにし、`_posts` に記事を書いて `author:` に `_data/authors.yml` の id を指定し、`archive` ページと `layout: feed` の `feed.xml` を加えて読者が購読できるようにします。ニュースルームはトップページに `news`、記事ごとに `news-article` を使い、ポッドキャストは `episode` ページと `podcast-feed` を加えます。blog、newsroom、podcast のスターターで、それぞれが動く様子を見られます。

レイアウト: `blog`、`post`、`archive`、`author`、`feed`、`news`、`news-article` は[ブログとニュース](../layouts/blog-news/index.ja.md)、`episode` は[詳細ページ](../layouts/detail/index.ja.md)にあります。

## 個人サイト

`/` に `links` ページ、`/cv/` に `resume`、作品は `portfolio` と `project` ページに置きます。リンクページと履歴書で同じ `display_name` を使えば、2つの ProfilePage が 1 人の Person を表します。履歴書はブラウザーから印刷するときれいな PDF になります。

レイアウト: `links` は[マーケティングページ](../layouts/marketing/index.ja.md)、`resume` は[文書](../layouts/documents/index.ja.md)、`portfolio` は[ディレクトリレイアウト](../layouts/directory/index.ja.md)、`project` は[詳細ページ](../layouts/detail/index.ja.md)にあります。

## コミュニティサイト

集まりは `events` とイベントごとの `event` ページで並べ、計画は `now`、`next`、`later` に分けた `roadmap` で共有し、支援者には `sponsors` で感謝を伝えます。ロードマップの項目を Issue にリンクすると、読者が進み具合を追えます。

レイアウト: `events` と `sponsors` は[ディレクトリレイアウト](../layouts/directory/index.ja.md)、`event` は[詳細ページ](../layouts/detail/index.ja.md)、`roadmap` は[ドキュメント拡張](../layouts/docs-extra/index.ja.md)にあります。

## システムページ

`layout: error` で `404.md` を追加し、移動したページには `redirect` を使い、検索には `layout: search` の専用ページを置きます。これらのページは小さな `pages` 任意シートを使います。エラーページには `sitemap: false` を付けてサイトマップから外してください。エラーページには Markdown 版がなく `llms.txt` にも載らないため、`modootoday-check --twins` はスタブなしで通ります。

レイアウト: `error`, `redirect`, `search`。[ページシェル](../layouts/shells.ja.md)にあります。
