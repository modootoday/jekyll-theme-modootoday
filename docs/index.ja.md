---
lang: ja
permalink: /ja/
translation_of: true
source_rev: sha256:ab8d5a714bf0
toc: false
hero: {visual: showcase}
title: ホーム
description: プレーンな Markdown のまま、GitHub・GitHub Pages・AI エージェントのどこでも読みやすいドキュメントを作ります。
sections:
  - {c: features, name: why, cols: 2}
  - {c: tabs, name: quickstart}
  - journey
  - {c: cta, name: start}
last_modified_at: 2026-12-26T08:41:38+00:00
---
# ドキュメントはプレーンな Markdown のままで

jekyll-theme-modootoday は標準の GitHub Flavored Markdown をすっきりしたドキュメントサイトに変えます。同じファイルが github.com でも、GitHub Pages でも、AI エージェント向けの Markdown 版としても読みやすく表示されます。

[はじめる](guides/install.ja.md) [コンポーネントを見る](components/index.ja.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## modoo.today テーマを選ぶ理由

- **標準の Markdown だけ** — アラート、表、リスト、コードブロック。ページに HTML、Liquid、kramdown 独自の記法は入りません。
- **GitHub Pages で動く** — クラシックな `github-pages` ビルド向けの Liquid だけのテーマで、それ以外では Jekyll 4 に対応します。
- **エージェントが読みやすい** — すべてのページに原文そのままの Markdown 版と `llms.txt`、`llms-full.txt` があります。
- **プリセットとスターター** — 5つの[プリセット](guides/customize.ja.md#プリセット)がキー1つでサイトの見た目を変え、14 の[スターターサイト](guides/install.ja.md#スターターサイト)がライブデモ付きのテンプレートリポジトリとして動いています。

## クイックスタート

### remote_theme

```yaml
remote_theme: modootoday/jekyll-theme-modootoday@v2.10.0
plugins: [jekyll-remote-theme]
```

### Gemfile

```ruby
gem "jekyll-theme-modootoday", "~> 2.10"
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
