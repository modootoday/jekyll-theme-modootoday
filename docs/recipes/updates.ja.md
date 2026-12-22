---
lang: ja
permalink: /ja/recipes/updates/
translation_of: true
source_rev: sha256:c7843d387e8f
nav_order: 28
title: 読者に更新を知らせる
description: フィード、GitHub のリリース通知、メールフォーム、インストールしたアプリの案内で読者がサイトの変更を追えるようにし、リリースを公開したらサイトを再ビルドする方法を説明します。
last_modified_at: 2026-12-22T23:34:15+00:00
---
# 読者に更新を知らせる

静的サイトは自分から読者に連絡できません。そこでテーマは、読者が好きなときにお知らせを受け取る方法を用意しています。読者に合うチャネルを選んでください。どのチャネルもほかのチャネルなしで動きます。

| チャネル | 向いている読者 | 用意するもの |
|---|---|---|
| Atom フィード | フィードリーダーを使う読者と、サイトを監視するツール | 言語ごとに `feed.xml` ページを一つ |
| GitHub のリリース通知 | GitHub でプロジェクトを使う人 | GitHub にリリースを公開すること以外はありません |
| メールフォーム | 新しい版が出たらメールを受け取りたい読者 | `c: subscribe` セクションとメールサービス |
| 更新の案内 | インストールしたアプリの読者 | `modootoday.pwa` |
| リリースのバー | すべての訪問者、すべてのページ | `banner: {release: latest}` |

## フィード

サイトのルートと言語フォルダーごとに `layout: feed` の `feed.xml` ページを追加します。フィードはテーマが自分で書くので、プラグインは要りません。`modootoday.feed: true` にすると、すべてのページの head がその言語のフィードにリンクするので、フィードリーダーはどのページのアドレスからでもフィードを見つけます。ブログ、著者、アーカイブのページは、自分のフィードへの購読リンクも表示します(front matter の `feed:`)。[著者とフィード](../layouts/blog-news/index.ja.md#著者とフィード)を参照してください。フィードはサイトにあるファイルなので、だれも登録せず、だれが読んでいるかもわかりません。

変更履歴のページにも、リリースごとに一つの項目がある専用のフィードを作れます。`layout: feed` と `feed_source:` を書いた `changelog.xml` を作り、変更履歴のページから `feed:` でリンクします。二つのファイルはドキュメント拡張の[変更履歴](../layouts/docs-extra/index.ja.md#変更履歴)を参照してください。

GitHub にリリースを公開すると、GitHub は `https://github.com/OWNER/REPO/releases.atom` にリリースのフィードを置きます。リリースだけを受け取りたい読者のために、変更履歴やダウンロードのページの front matter に `releases_feed: true` を書くと、このフィードにリンクします。

## GitHub のリリース通知

GitHub のアカウントがある読者は、リポジトリで Watch、Custom の順に選び、Releases にチェックを入れられます。すると GitHub は、リリースを公開するたびに、読者が[通知設定](https://docs.github.com/ja/subscriptions-and-notifications/get-started/configuring-notifications)で決めたとおり GitHub かメールで知らせます。インストールや変更履歴のページにこの方法を書いておいてください。

## メールフォーム

`c: subscribe` セクションは本文と、メールサービス(`modootoday.subscribe.action`)に送るメールフォームを出力します。アドレスを保管してメールを送るのはサービスで、テーマはフォームを描くだけです。[購読](../components/index.ja.md#購読)を参照してください。

## インストールしたアプリ

`modootoday.pwa` をオンにすると、開いているアプリはデプロイでテーマのファイルが変わったときに短い案内を表示し、ページは常にネットワークから先に取得します。インストールできるサイトのレシピの[更新](pwa.ja.md#更新)を参照してください。案内はサイトを開いている読者にだけ表示され、通知ではありません。

## リリースのバー

`modootoday.banner: {release: latest}` は、すべてのページに「X.Y.Z を公開しました。」（X.Y.Z はリリースのバージョン）とそのリリースへの「新機能」リンクを表示します。値はサイトのビルド時に `site.github` から読み、プレリリースは除かれます。読むフィールドは `site.github.latest_release`(その `tag_name` と `html_url`)です。タグの先頭の `v` は除くので、`vX.Y.Z` も X.Y.Z と表示されます。リポジトリーにまだ公開したリリースがない、またはビルドに GitHub のメタデータがないために最新リリースを読めないときはバーが表示されず、`modootoday-check` がビルドしたホームページにリリースのバーがないと警告します。サイトを再ビルドしないと変わらないので、リリースごとの再ビルド（下記）と組み合わせてください。GitHub Pages の外では、`_config.yml` に `latest_release` がある `github:` マップを置いて `site.github` の代わりにする([head と SEO の例](../guides/configuration.ja.md#head-と-seo)を参照)か、代わりに `release: {version, url}` を書きます。

## プッシュ通知（任意）

テーマ自体にはプッシュサーバーがないため、上のチャネルはバックエンド不要で、既定ではオフです。独自の Web プッシュエンドポイントを運用する場合は、`modootoday.pwa.push` と `c: push` セクションで有効にできます（[インストールできるサイト](pwa.ja.md#web-プッシュ)を参照）。権限は読者がボタンをクリックしたときだけ要求し、設定がなければプッシュコードは実行されません。

## リリースを公開したら再ビルドする

GitHub Pages はプッシュしたときにサイトをビルドします。そのため、ビルドが GitHub から読むデータ(`site.github` のリリースやリポジトリの情報など)は最後のプッシュのときのままです。リリースを公開してもサイトは再ビルドされません。

スターターの Pages ワークフロー(`.github/workflows/pages.yml`)は、リリースが公開されるとデフォルトブランチを再ビルドします。`schedule` のコメントを外すとオンになる週ごとのビルドも入っています。自分の [Pages ワークフロー](https://docs.github.com/ja/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages)には同じトリガーを追加してください。

```yaml
on:
  push:
    branches: [main]
  release:
    types: [published]
  schedule:
    - cron: "17 3 * * 1"   # 毎週月曜日 03:17 UTC
```

- リリースで始まった実行はリリースのタグで動き、`github-pages` 環境は通常デフォルトブランチだけにデプロイを許します。そのためスターターのワークフローは、タグをビルドせず、デフォルトブランチで自分をもう一度起動します(`gh workflow run pages.yml --ref main`。`permissions: actions: write` が必要です)。
- 公開リポジトリで 60日間活動がないと、GitHub は予定されたワークフローを止めます。Actions タブでもう一度オンにしてください。
- GitHub がブランチからビルドするサイト(Settings、Pages、Deploy from a branch)には、トリガーを追加するワークフローがありません。リリースのあとにコミットをプッシュするか、Pages のソースを GitHub Actions に切り替えてください。
