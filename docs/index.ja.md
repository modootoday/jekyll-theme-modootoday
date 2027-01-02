---
lang: ja
permalink: /ja/
translation_of: true
source_rev: sha256:13e986e009f0
toc: false
hero: {visual: showcase}
title: ホーム
description: プレーンな Markdown のまま、GitHub・GitHub Pages・AI エージェントのどこでも読みやすいドキュメントを作ります。
sections:
  - {c: features, name: why, cols: 2}
  - {c: tabs, name: quickstart}
  - journey
  - {c: cta, name: start}
last_modified_at: 2027-01-02T03:59:07+00:00
---
# ドキュメントはプレーンな Markdown のままで

標準の GitHub Flavored Markdown を軽快で整ったドキュメントサイトに変えます。同じファイルが github.com、GitHub Pages、AI エージェントのどこでも読みやすく表示されます。

[はじめる](guides/install.ja.md) [コンポーネントを見る](components/index.ja.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## modoo.today テーマを選ぶ理由

- **標準の Markdown だけ** — アラート、表、リスト、コードブロック。ページに HTML、Liquid、kramdown 独自の記法は入りません。
- **GitHub Pages で動く** — 従来の `github-pages` ビルドは Liquid だけで動き、それ以外では Jekyll 4 に対応します。
- **エージェントが読みやすい** — すべてのページで原文そのままの Markdown 版と `llms.txt`、`llms-full.txt` を公開します。
- **プリセットとスターター** — 5つの[プリセット](guides/customize.ja.md#プリセット)がキー1つで見た目を変え、14 の[スターターサイト](guides/install.ja.md#スターターサイト)をライブデモ付きで使えます。

![プレーンな Markdown ファイル1つが GitHub のドキュメント、HTML・CSS のウェブサイト、AI 向けの Markdown 版・llms.txt・SKILL.md の3つに出力される流れ。](assets/images/diagrams/one-source-pipeline.svg#light)

*1つの GFM ソースから GitHub、Web サイト、AI 向け Markdown 版を出力します。*

## クイックスタート

### remote_theme

```yaml
remote_theme: modootoday/jekyll-theme-modootoday@v2.24.0
plugins: [jekyll-remote-theme]
```

### Gemfile

```ruby
gem "jekyll-theme-modootoday", "~> 2.24"
```

### _config.yml

```yaml
theme: jekyll-theme-modootoday
permalink: pretty
```

## ドキュメントの読み進め方

1. GitHub Pages または Jekyll 4 にテーマを[インストール](guides/install.ja.md)するか、ライブデモ付きの14 の[スターターサイト](guides/install.ja.md#スターターサイト)から1つをコピーします。
2. プレーンな Markdown で[最初のページを書きます](guides/first-page.ja.md)。
3. [コンポーネント](components/index.ja.md)と[キッチンシンク](components/kitchen-sink.ja.md)から選びます。
4. [設定](guides/configuration.ja.md)で調整し、5つの[プリセット](guides/customize.ja.md#プリセット)から1つを選び、トークンと `_sass` で見た目を[カスタマイズ](guides/customize.ja.md)します。
5. Markdown 版と `llms.txt` で[エージェントが読める](guides/agents.ja.md)ようにします。

## 今すぐ始める

[テーマをインストール](guides/install.ja.md) [すべてのコンポーネントを見る](components/kitchen-sink.ja.md)
