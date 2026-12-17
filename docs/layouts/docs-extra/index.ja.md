---
lang: ja
permalink: /ja/layouts/docs-extra/
translation_of: true
source_rev: sha256:d13433960d79
nav_order: 60
title: ドキュメント拡張
description: リファレンス、変更履歴、ロードマップ、用語集、ハブ、コース、書籍のページを共通の任意スタイルシート 1 つで作るレイアウトと、それぞれの front matter を説明します。
last_modified_at: 2026-12-17T12:31:26+00:00
---
# ドキュメント拡張

マニュアルの周辺ページを作るレイアウトです。自分のページでだけ `modootoday-docs-extra.css` を読み込み、JavaScript は追加しません。どのレイアウトもタイトルとリード文の `description:` を読み、本文は生成部分の後に置かれます。

| レイアウト | front matter のキー | 構造化データ | デモ |
|---|---|---|---|
| `reference` | `members: [{name, signature, text, since, id}]` | TechArticle | [リファレンス](reference.ja.md) |
| `changelog` | `releases: [{version, date, url, added, changed, fixed, removed, security}]` | WebPage | [変更履歴](changelog.ja.md) |
| `roadmap` | `items: [{title, status, text, url}]`、status は `now`、`next`、`later` | WebPage | [ロードマップ](roadmap.ja.md) |
| `glossary` | `terms: [{term, text, id, url}]` | DefinedTermSet | [用語集](glossary.ja.md) |
| `hub` | `cards: [{title, text, url}]` | CollectionPage | [ハブ](hub.ja.md) |
| `course` | `level`、`modules: [{title, lessons: [{title, url, minutes}]}]`、`start` | Course | [コース](course.ja.md) |
| `book` | `image`、`author`、`isbn`、`pages`、`chapters: [{title, url}]` | Book | [書籍](book.ja.md) |
| `reference` に `sidebar: true`、`packages:` | メンバーの `group`、`packages: [{name, version, text, url, links: [{label, url}]}]`、`packages_title`、`packages_compact`、`packages_position` | TechArticle | [API リファレンス](api.ja.md) |

## 変更履歴

各リリースの変更を 5つの分類見出しの下に決まった順で示し、見出しはページの言語で表示されます。項目は Markdown です。`modootoday-check` はそれ以外のキーを報告するので、`fix:` のような打ち間違いが黙って消えることはありません。

kramdown は項目を本文と同じように描画するので、そのまま書いた `--` は en ダッシュに、`---` は em ダッシュになります(GitHub はどちらもそのままです)。項目に `--json` と書いたフラグは「–json」と表示されます。フラグやオプションは `` `--json` `` のようにコードで書いてください。`reference` と `glossary` レイアウトの Markdown のフィールドも同じです。GitHub との違いは [Markdown ルール](../../reference/rules.ja.md)にあります。

フィード: 変更履歴は、プラグインなしで、リリースごとに一つの項目がある Atom フィードにもできます。front matter だけの二つ目のファイル `changelog.xml` を作って `feed_source:` に変更履歴のページを書くと、変更履歴のページの `feed:` がそのフィードを head とタイトルの下の購読リンクでリンクします。`releases_feed: true` は、サイトのリポジトリーの GitHub のリリースのフィード(`site.github` から読みます)を二つ目のリンクとして加えます。`site.github` が使えない環境では、その URL を直接書いてください。

```yaml
# changelog.md
---
layout: changelog
title: Changelog
feed: /changelog.xml
releases_feed: true
releases:
  - {version: 1.1.0, date: 2026-11-01, added: ["Dark mode"], fixed: ["Search on phones"]}
---
```

```yaml
# changelog.xml
---
layout: feed
feed_source: /changelog/
feed_title: My project releases
---
```

各項目はリリースの `url` に、なければ `home:`(既定は `feed_source` のページ)にあるそのバージョンの見出しにリンクします。項目の id はサイトのホスト、リリースの日付、バージョンから作るので、フィードリーダーに同じリリースが二度出ることはありません。

`feed_source: data` はページの代わりに `_data/releases.yml` を読みます。テーマはこのファイルを書きません。手で書くか自分のスクリプトで作り、`home:` にはリリースを並べるページを書いてください。このファイルは新しい順のリストで、各項目に `version`、`date`、省略できる `url`、そして `sections`(それぞれ `name` とその `items`)か `changelog` レイアウトの五つのキーのどちらかを置きます。

```yaml
# _data/releases.yml
- version: 1.1.0
  date: 2026-11-01
  url: https://github.com/OWNER/REPO/releases/tag/v1.1.0
  sections:
    - name: Added
      items: ["Dark mode"]
    - name: Fixed
      items: ["Search on phones"]
```

`name` は書いたとおりに表示され、項目は Markdown です。

## 用語集

用語は自動で並べ替えられ、最初の文字でまとめられます。文字バーは使われている文字にだけリンクします。各用語にアンカー（`id:` または用語のスラッグ）が付き、ページデータでは DefinedTerm として並びます。

## コース

レッスンの `minutes` の合計が、タイトル下の合計時間と `timeRequired` になります。コースの提供者はサイトの発行者で、`description:` は必須です。

合計時間と本文のあいだに、ページの主要な行動として開始ボタンが置かれます。`url` のある最初のレッスンにリンクし、ページの言語で「コースを始める」と表示します。`start: {label, url}` で両方を指定でき、`start: false` なら表示しません。

## API サイドバーとパッケージ表

どちらも `reference` レイアウトで必要なときだけ有効にするもので、使わないページの表示は変わりません。`sidebar: true` にするとメンバー一覧が横の列に移り、広い画面（64rem 以上）ではスクロールしても表示されたままになります。`group:` が同じメンバーはその名前の下にまとまり、グループは最初に現れた順に並びます。狭い画面では同じ一覧が本文の上に置かれます。`packages:` は本文の前に、パッケージごとに 1行で名前・バージョン・リンクを示す表を加え、`text` は名前の下に表示されます。小さな画面では行ごとに小さなカードのように積み重なります。`packages:` があるリファレンスページでは `members:` を省略できます。どちらも CSS だけで動きます。

本文ですでに各パッケージを説明している場合は、`packages_compact: true` で名前の下の `text` を省き、`packages_position: after` で表を本文の後ろに移せます（既定は `before`）。Markdown ページでは表を front matter でだけ指定します。GitHub では Liquid がそのまま文字として表示されるため、`modootoday-check` は本文中の Liquid をエラーにします。独自のレイアウトや HTML ページでは、表を置きたい位置で `modootoday/docs-extra/packages.html` を include します（`items=page.packages`、必要に応じて `caption=` と `compact=true`）。リファレンスページの本文にある GitHub アラート（`> [!TIP]` など）は、`doc` レイアウトと同じくコールアウトに変換されます。ページの Markdown 版と `llms-full.txt` にも、パッケージ表が同じ位置に Markdown の表として入ります。

## 検査

`modootoday-check` は、各レイアウトの基になるリスト、正しい `status`、用語ごとの `text`、重複のない用語、ハブカードごとの `url`、整数の `minutes` と `pages`、10 桁または 13 桁の `isbn` を求めます。
