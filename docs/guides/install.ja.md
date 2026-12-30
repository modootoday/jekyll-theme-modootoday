---
lang: ja
permalink: /ja/guides/install/
translation_of: true
source_rev: sha256:9762eff5e480
nav_order: 10
title: インストール
description: 従来の GitHub Pages のサイトや Jekyll 4 のサイトにテーマを追加し、スターターのテンプレートから始め、テーマのチェッカーでビルドを確認します。
summary: "従来の GitHub Pages では remote_theme、Jekyll 4 では gem を設定し、modootoday-check でビルド結果を確認します。"
sources:
  - {title: "GitHub Pages dependency versions", url: "https://pages.github.com/versions/"}
  - {title: "Jekyll installation docs", url: "https://jekyllrb.com/docs/installation/"}
sections:
  - requirements
  - {c: tabs, name: methods}
  - minimal
  - check
  - starters
  - next
last_modified_at: 2026-12-30T12:57:56+00:00
---
# インストール

いま使っているビルド方法を選んでください。三つとも同じ Markdown を読みます。

## 動作要件

- `remote_theme` を使う GitHub Pages: 従来のビルド (`github-pages` 232、Jekyll 3.10)。
- テーマの gem を使う Jekyll 4.4、Ruby 3.3 または 3.4。
- テストしている最も古い Jekyll は 3.9 です。

![remote_theme を使う従来の GitHub Pages のトラック A と、テーマ gem を使う Jekyll 4・Actions のトラック B の比較。](../assets/images/diagrams/install-tracks.svg#light)

*従来の GitHub Pages はトラック A、Jekyll 4 や Actions はトラック B を選んでください。*

## 方法を選ぶ

### GitHub Pages

```yaml
# _config.yml（ローカルでのビルドは github-pages gem のタブを参照）
remote_theme: modootoday/jekyll-theme-modootoday@v2.18.0
plugins: [jekyll-remote-theme]
```

### Jekyll 4

```ruby
# Gemfile
source "https://rubygems.org"
gem "jekyll", "~> 4.4"
gem "jekyll-theme-modootoday", "~> 2.18"
gem "jekyll-relative-links", group: :jekyll_plugins   # GitHub Pages と同じく .md へのリンクをページの URL にする
```

### github-pages gem

```ruby
# Gemfile (reproduce GitHub Pages locally)
source "https://rubygems.org"
gem "github-pages", "~> 232", group: :jekyll_plugins
```

## 最小限の設定

pretty パーマリンクを使い、すべてのページに `doc` レイアウトを適用します。

```yaml
theme: jekyll-theme-modootoday
lang: en
permalink: pretty
markdown: kramdown
kramdown: {input: GFM}
sass: {style: compressed, silence_deprecations: [import, global-builtin]}   # 圧縮した CSS。Jekyll 4: @import の通知を抑える
relative_links: {collections: true}                      # 投稿の中の .md へのリンクも URL にする
defaults:
  - {scope: {path: ""}, values: {layout: doc}}
```

> [!TIP]
> `remote_theme` を使う場合は、`theme:` の行を GitHub Pages タブにある `remote_theme` の 2行に置き換えてください。
>
> このサイトを手元の github-pages gem でビルドするには、`repository: <owner>/<name>`（GitHub のリポジトリ）も追加するか、環境変数 `PAGES_REPO_NWO=<owner>/<name>` を設定します。どちらもなく、GitHub の `origin` リモートがあるクローンの外でビルドすると、「No repo name found. Specify using PAGES_REPO_NWO environment variables, 'repository' in your configuration, or set up an 'origin' git remote pointing to your github.com repository.」というエラーで止まります。GitHub Pages ではこの値が自動で設定されます。

`sass:` の行は圧縮した CSS を書き出します。テーマのサイズ上限と [パフォーマンス](performance.ja.md) のページの重さは、この設定を前提にしています。この行がないと、Jekyll 4 のビルドは展開形式の CSS を、ローカルの Jekyll 3 のビルドは compact 形式の CSS を書き出し、どちらも大きくなります。GitHub Pages は自動で圧縮します。また、Jekyll 4 のビルドで `@import` に関する Dart Sass の通知が何千行も出力されないようにします。

`upgrade.md` のように Markdown ファイルを指すリンクは github.com で開け、ビルドでは jekyll-relative-links プラグインがページの URL に変えます。GitHub Pages はこのプラグインを自動で実行しますが、Jekyll 4 は実行しないため、Jekyll 4 タブの Gemfile に追加しています。プラグインがないと、そうしたリンクは HTML に `.md` のまま残ってどのページにも届かず、`modootoday-check --links` がそれを報告します。

## ビルドを確認する

`--twins` は、テーマが AI エージェント向けに公開するファイルも確認します（[AI エージェント](agents.ja.md)）。ページごとの Markdown 版と、`llms.txt`、`llms-full.txt` です。Jekyll 4 では `plugins: [jekyll-theme-modootoday]` を追加すると、ビルドが作ります。従来の GitHub Pages では、`modootoday-stubs . --twins --write` を一度実行して各ページの横に Markdown 版のスタブを追加し、サイトのルートに front matter だけを書いた 2つのファイルを置きます。`layout: llms` の `llms.txt` と `layout: llms-full` の `llms-full.txt` です。エラーページ（`404.md` などの `layout: error`）には Markdown 版を作りません。ほかに Markdown 版が要らないページには `twin: false` を付けます。Markdown だけを確認するには `--twins` を外します。

```sh
bundle exec jekyll build
bundle exec modootoday-check . _site --twins
```

チェッカーは、github.com で同じように表示されない記法をすべて報告します。

`--links` を加えると、ビルドしたサイトのリンクも検査します。存在しないページへのサイト内リンクと、存在しないアンカーへの `#` リンクを報告します。このオプションには nokogiri gem が必要です。`github-pages` のバンドルにはすでに含まれています。それ以外では Gemfile に `gem "nokogiri"` を加えて `bundle install` を実行してください。`gem install` で入れたチェッカーのように Bundler を使わずに実行するチェッカーでは、代わりに `gem install nokogiri` でインストールします。nokogiri がなければ、`--links` は `gem "nokogiri"` を加えるよう求めるエラーで失敗します。

`remote_theme` のサイトは Gemfile にテーマがないため、`bundle exec modootoday-check` は使えません。テーマのタグと同じマイナーバージョンで gem を一度インストールし、ビルドしたサイトにチェッカーを実行します。

```sh
gem install jekyll-theme-modootoday -v '~> 2.18'
modootoday-check . _site --twins
```

シェルが `modootoday-check` を見つけられない場合は、gem の bin ディレクトリーが `PATH` にありません。`ruby -S modootoday-check . _site --twins` で実行します。`can't find gem jekyll-theme-modootoday (Gem::GemNotFoundException)` で止まる場合は、`PATH` 上のスクリプトが別の gem の場所（別の Ruby、またはバージョン管理ツールが設定した `GEM_HOME`/`GEM_PATH`）のものです。`gem install` が使った場所を Ruby に伝えます。

```sh
GEM_PATH="$(gem env gemdir)" ruby -S modootoday-check . _site --twins
```

gem をインストールしない場合は、リリースのソースからチェッカーを実行します。必要なのは Ruby だけです。

```sh
curl -sL https://github.com/modootoday/jekyll-theme-modootoday/archive/refs/tags/v2.18.0.tar.gz | tar xz -C /tmp
ruby /tmp/jekyll-theme-modootoday-2.18.0/exe/modootoday-check . _site --twins
```

`remote_theme` の行に書いたタグを使います。

GitHub Actions では、ビルドの次のステップに同じ 2行を入れます。例: `run: gem install jekyll-theme-modootoday -v '~> 2.18' && modootoday-check docs docs/_site --twins`。

`github-pages` gem が出す次の 2つの警告は問題ありません。`To use retry middleware with Faraday v2.0+, install faraday-retry gem` が出てもリモートテーマは正しく取得されます。`@import` に関する Sass の通知は、GitHub Pages の Sass が `sass: silence_deprecations` の設定を読まない古い版のため、`_config.yml` で設定しても表示されます。どちらの場合もビルド結果は正しいです。

## スターターサイト

テーマには14 のスターターサイトがあります。どれもライブデモ付きの GitHub のテンプレートリポジトリで、多くは[プリセット](customize.ja.md#プリセット)を1つ使います。

| スターター | 内容 | プリセット | ライブデモ |
| --- | --- | --- | --- |
| [docs](https://github.com/modootoday/jekyll-theme-modootoday-docs-starter) | ガイド、データから作るページ、`ko/` と `ja/` の韓国語と日本語 | `terminal` | [デモ](https://modootoday.github.io/jekyll-theme-modootoday-docs-starter/ "new-window") |
| [blog](https://github.com/modootoday/jekyll-theme-modootoday-blog-starter) | 投稿、著者ページ、アーカイブ、フィード | `editorial` | [デモ](https://modootoday.github.io/jekyll-theme-modootoday-blog-starter/ "new-window") |
| [landing](https://github.com/modootoday/jekyll-theme-modootoday-landing-starter) | ヒーロー、料金、法的ページ | `product` | [デモ](https://modootoday.github.io/jekyll-theme-modootoday-landing-starter/ "new-window") |
| [saas](https://github.com/modootoday/jekyll-theme-modootoday-saas-starter) | 機能、料金、顧客事例、変更履歴、ロードマップ | `product` | [デモ](https://modootoday.github.io/jekyll-theme-modootoday-saas-starter/ "new-window") |
| [help-center](https://github.com/modootoday/jekyll-theme-modootoday-help-center-starter) | トピックのハブ、記事、よくある質問、英語・韓国語・日本語の用語集 | なし（基本の見た目） | [デモ](https://modootoday.github.io/jekyll-theme-modootoday-help-center-starter/ "new-window") |
| [portfolio](https://github.com/modootoday/jekyll-theme-modootoday-portfolio-starter) | プロジェクトページのある作品一覧、履歴書、リンクページ、問い合わせフォーム | `studio` | [デモ](https://modootoday.github.io/jekyll-theme-modootoday-portfolio-starter/ "new-window") |
| [company](https://github.com/modootoday/jekyll-theme-modootoday-company-starter) | チームページ、求人 | `studio` | [デモ](https://modootoday.github.io/jekyll-theme-modootoday-company-starter/ "new-window") |
| [oss](https://github.com/modootoday/jekyll-theme-modootoday-oss-starter) | インストール手順、リリース、スポンサー | `terminal` | [デモ](https://modootoday.github.io/jekyll-theme-modootoday-oss-starter/ "new-window") |
| [course](https://github.com/modootoday/jekyll-theme-modootoday-course-starter) | シラバス、レッスン、ハンドブック | なし（基本の見た目） | [デモ](https://modootoday.github.io/jekyll-theme-modootoday-course-starter/ "new-window") |
| [newsroom](https://github.com/modootoday/jekyll-theme-modootoday-newsroom-starter) | トップページ、セクション、記事 | `editorial` | [デモ](https://modootoday.github.io/jekyll-theme-modootoday-newsroom-starter/ "new-window") |
| [conference](https://github.com/modootoday/jekyll-theme-modootoday-conference-starter) | スケジュール、セッションページ、会場 | `stage` | [デモ](https://modootoday.github.io/jekyll-theme-modootoday-conference-starter/ "new-window") |
| [podcast](https://github.com/modootoday/jekyll-theme-modootoday-podcast-starter) | 音声と番組ノートのあるエピソード、購読ページ | `stage` | [デモ](https://modootoday.github.io/jekyll-theme-modootoday-podcast-starter/ "new-window") |
| [marketplace](https://github.com/modootoday/jekyll-theme-modootoday-marketplace-starter) | 絞り込みのあるプラグインとスキル、公開者、ポリシー | `product` | [デモ](https://modootoday.github.io/jekyll-theme-modootoday-marketplace-starter/ "new-window") |
| [print](https://github.com/modootoday/jekyll-theme-modootoday-print-starter) | Web で読み、A4 または Letter で印刷するワークブックと論文 | なし（基本の見た目） | [デモ](https://modootoday.github.io/jekyll-theme-modootoday-print-starter/ "new-window") |

どれかから始めるには、そのリポジトリで **Use this template** を選び、GitHub Pages のソースを GitHub Actions にします。コピーは `remote_theme` でテーマを読み込み、`Gemfile`、`README.md`、スタブ、そしてサイトをビルドし `modootoday-check` を実行してからデプロイする Pages ワークフローが入っています。`_config.demo.yml` も入っていますが、これはそのスターター自身のライブデモの設定（[ショーケース](../reference/showcase.ja.md)のバーまたはピルと `noindex`）です。ワークフローはスターター自身のリポジトリでだけこの設定をビルドに重ねるので、コピーはこの設定なしでビルドされます。ファイルは削除してもかまいません。テーマの gem を使う Jekyll 4 で始めるには、テーマのリポジトリを `--recurse-submodules` 付きでクローンした場所で `bundle exec rake starters:render` を実行し、`pkg/starters/jekyll4/<name>/` をコピーします。

## 次のリリースを試す

これは任意です。main ブランチに入ったがまだリリースされていない変更を試すには、リリースの代わりに `main` を指定します。この行はテーマの既存の行に加えるのではなく、その行と置き換えます。同じ gem が 2回書かれた Gemfile は Bundler が受け付けません。

```ruby
# Gemfile
gem "jekyll-theme-modootoday", git: "https://github.com/modootoday/jekyll-theme-modootoday", branch: "main"
```

```yaml
# _config.yml、remote_theme を使う場合
remote_theme: modootoday/jekyll-theme-modootoday@main
```

`bundle install` を実行し、後で最新のコミットに移るには `bundle update jekyll-theme-modootoday` を実行します。入っているバージョンと短いコミットは `bundle info jekyll-theme-modootoday` で確認でき、完全なコミットは `Gemfile.lock` の `GIT` の下の `revision:` 行にあります。Gemfile の行を使うと、`bundle exec modootoday-check` も同じコミットのチェッカーを実行します。main ブランチはいつでも変わりうるので、サイトを公開する前にはリリースに固定し直してください。
