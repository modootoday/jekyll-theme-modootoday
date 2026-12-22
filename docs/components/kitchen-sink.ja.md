---
lang: ja
permalink: /ja/components/kitchen-sink/
translation_of: true
source_rev: sha256:79eb95c4c4d9
nav_order: 10
title: キッチンシンク
description: 実装済みのすべてのコンポーネントとバリエーションを 1 ページに集め、ライトとダーク、画面の幅ごとに見た目が崩れていないかを目で確認します。
hero: {checks: true, c: split, visual: split-demo, ratio: "5:7", label: "見出し、2 行のテキスト、ボタンがある画面"}
diagrams:
  - {name: recipes/flow-ja, alt: "Markdown のページが Jekyll のビルドを経て HTML のページになり、modootoday-check がそれを検査します", caption: "静的な図：コミットした明るい SVG と暗い SVG の組。", width: 904, height: 63}
sections:
  - group-text
  - badge
  - anchor
  - kbd
  - lists
  - loading
  - progress
  - {name: typography, visual: flat-list}
  - group-blocks
  - callout
  - code
  - code-titles
  - {c: filetree, name: filetree}
  - {c: quote, name: quote}
  - group-media
  - embed
  - figure
  - {c: gallery, name: gallery}
  - {c: widget, name: widget, widget: x-counter, props: {start: 3, label: 数える}}
  - group-data
  - chart
  - {c: chart, name: chart-data, type: line, data: traffic-ja}
  - {c: params, name: params}
  - table
  - group-disclosure
  - {c: accordion, name: accordion}
  - {c: details, name: details}
  - {c: faq, name: faq}
  - {c: steps, name: steps-list}
  - {c: steps, name: steps-headings}
  - {c: tabs, name: tabs-many}
  - {c: tabs, name: tabs-2}
  - {c: timeline, name: timeline}
  - {c: timeline, name: timeline-list}
  - group-sections
  - {c: cta, name: cta}
  - {c: features, name: cards-2, cols: 2}
  - {c: features, name: cards-3, cols: 3, reveal: true}
  - {c: features, name: cards-4, cols: 4, badge: bottom}
  - {c: contributors, name: contributors}
  - {c: install, name: install}
  - {c: linkcards, name: linkcards}
  - {c: pricing, name: pricing, recommended: 2}
  - {c: push, name: push}
  - {c: split, name: split, visual: split-demo, decor: decor-demo, tag: "イラスト", side: start, ratio: "5:7", label: "見出し、2 行のテキスト、ボタンがある画面"}
  - {c: split, name: split-code, visual: code, chrome: terminal}
  - {c: subscribe, name: subscribe, bleed: true}
last_modified_at: 2026-12-21T01:18:13+00:00
---
# キッチンシンク

テーマが提供するすべてのコンポーネントを、すべてのバリエーションで表示します。同じファイルを github.com で開くとフォールバックの表示を確認できます。コンポーネントは[コンポーネント](index.ja.md)のページと同じく、用途ごとにまとめてから A-Z 順に並べます。各コンポーネントの役割と書き方はそのページにあり、このページは表示だけを示します。

- 普通の Markdown
- github.com でも読める
- WCAG 2.2 AA

[主なアクション](#) [二番目](#) [三番目のリンク](#)

## テキストとインライン

本文のテキストと、段落の中の短い要素に使うスタイルです。

## バッジ

インラインのバッジ: `status:available` `status:partial` `status:planned`

タグのバッジ: `tag:beta` `tag:experimental`

| 機能 | ステータス |
|---|---|
| アラート | `status:available` |
| タブ | `status:partial` |
| 検索 | `status:planned` |

## 見出しアンカー

このページの見出しの末尾には、その見出し自身へのリンクが付きます。見出しにポインターを重ねるか、リンクが表示されるまで Tab を押してください。

### 一段下の見出し

`###` の見出しにもリンクが付きます。

## キーボードのキー

`kbd:Ctrl+K` か、`kbd:/` だけで検索を開きます。`kbd:Cmd+C` でコピーします。

## リスト

2つのリストスタイル: リンクのチップと見出し付きの項目。

- [インストール](../guides/install.ja.md)
- [設定](../guides/configuration.ja.md)
- [アクセシビリティ](../guides/accessibility.ja.md)

タイトル付きの項目:

- **チップ**: リンクだけのリスト
- **タイトル付き項目**: 太字のタイトル、コロン、続いてテキスト

## 読み込み表示とスケルトン

スピナー、上部のバー、プレースホルダー。

`loading:spinner`

`skeleton:avatar`
`skeleton:text`
`skeleton:card`

## 進捗

値も文字で示す進捗バー。

翻訳 `progress:60`

## タイポグラフィ

**太字**、*斜体*、~~取り消し線~~、`code`、[コンポーネント一覧](index.ja.md)へのリンクを含む段落です。脚注も使えます。[^1]

### 見出しレベル 3

#### 見出しレベル 4

1. 番号付きの項目
2. 番号付きの項目
   - 入れ子の箇条書き
   - 入れ子の箇条書き

- [x] 完了したタスク
- [ ] 未完了のタスク

> アラートではない普通の引用です。

---

区切り線の後のテキストです。

下の番号付きの箱は、通常の Markdown リストをグリッドに並べたものです。コンテナーの `mt-flat-list` が項目間の余白をなくします。

[^1]: 脚注です。

## ブロック

段落と段落の間に単独で置くブロックです。

## アラート

> [!NOTE]
> 流し読みでも知っておくべき有用な情報です。

> [!TIP]
> より良く、より簡単に進めるための助言です。

> [!IMPORTANT]
> 目的を達成するために知っておくべき重要な情報です。

> [!WARNING]
> 問題を避けるためにすぐ注意が必要な緊急の情報です。

> [!CAUTION]
> 特定の操作のリスクや悪い結果について注意を促します。

> [!NOTE]
> 内容の多いアラート:
>
> - `inline code` を含むリスト項目
> - [コンポーネント一覧](index.ja.md)へのリンクを含む二つ目の項目
>
> ```sh
> echo "code inside an alert"
> ```

## コードブロック

インラインの `code`、フェンスブロック、スクロールする長い行:

```ruby
# frozen_string_literal: true
Jekyll::Hooks.register :site, :post_write do |site|
  puts "Built #{site.pages.size} pages into #{site.dest} with a deliberately long line to test horizontal scrolling"
end
```

```diff
- theme: minima
+ theme: jekyll-theme-modootoday
```

## コードのタイトルと diff

タイトル付きのコードブロックと diff。

`file:_config.yml`

```yaml
theme: jekyll-theme-modootoday
```

```diff
- remote_theme: old/theme
+ theme: jekyll-theme-modootoday
```

## ファイルツリー

小さなプロジェクトのツリー。

- docs
  - _config.yml
  - index.md
  - ko
    - index.md

## 引用

出典付きの引用。

> ドキュメントが github.com でもサイトでも読みやすい。
>
> — テーマの利用者

## メディア

画像、図、ダイアグラム、埋め込みフレーム、ウィジェットです。

## 埋め込み

遅延読み込みの埋め込み。

`embed:https://modootoday.github.io/jekyll-theme-modootoday/assets/images/sample.svg サンプルページの図`

## 図

![左の Markdown ソースが右のスタイル付きページになる](../assets/images/sample.svg)

*画像だけの段落の後に強調だけの段落が続くと、キャプション付きの図になります。*

front matter の `diagrams:` に並べた ```` ```mermaid ```` フェンスは静的な図になり、ソースはその下の開閉要素に入ります。

```mermaid
flowchart LR
  md[Markdown のページ] --> build[Jekyll のビルド]
  build --> html[HTML のページ]
  html --> check[modootoday-check]
```

## ギャラリー

6つのサムネイル。

- ![植物とアームチェアのある日当たりのよい部屋](../assets/images/gallery/room.webp)
- ![低い太陽の下のピンク色の砂丘](../assets/images/gallery/dunes.webp)
- ![静かな池を囲む熱帯の葉](../assets/images/gallery/leaves.webp)
- ![山の湖に延びる木の桟橋](../assets/images/news/travel-sm.webp)
- ![緑の丘に並ぶ風力発電機と太陽光パネル](../assets/images/news/energy-sm.webp)
- ![クリーム、紫、コーラルの色見本を扇形に広げた様子](../assets/images/projects/brand.webp)

## ウィジェット

代替テキスト付きのデモのカウンター要素。

## データ

表とグラフ、そしてそれらを読みやすくする機能です。

## グラフ

下の表から描いた棒グラフ。

`chart:bar stacked`

| 四半期 | ドキュメント | ブログ |
|---|---|---|
| 第1四半期 | 4,160 | 2,030 |
| 第2四半期 | 5,270 | 2,770 |
| 第3四半期 | 5,910 | 3,120 |
| 第4四半期 | 6,480 | 3,550 |

*四半期ごとの訪問数（積み上げ）*

## データファイルのグラフ

データファイルから描いた折れ線グラフ。

*1 月から 6 月までの月別訪問数*

## パラメーター表

カードのグリッドのオプション。

| 名前 | 型 | 既定値 | 説明 |
|---|---|---|---|
| `title` | 文字列 | `required` | ページタイトル |
| `cols` | 数値 | 2 | カードの列数 |

## 表

| キー | 型 | 既定値 | 説明 |
|---|---|---|---|
| `badges` | boolean | `true` | ステータスのコードスパンをバッジに変換する |
| `color_scheme` | string | `auto` | OS に合わせるか、配色を固定する |
| `components` | list | すべてのコアコンポーネント | ブラウザーに配信する CSS と JavaScript を絞る |
| `tokens` | map | テーマの既定値 | 主色、角丸、フォントスタックなどのデザイントークンを上書きする |

| 左 | 中央 | 右 |
|:---|:---:|---:|
| a | b | 1 |
| 長めのセル | 中央揃え | 1,000 |

## 開閉と順序

必要なときに開く内容と、順に読む内容です。

## アコーディオン

### キッチンシンクは何のためにありますか?

すべてのコンポーネントを 1 か所で見せるので、見た目の回帰に気づきやすくなります。

### JavaScript なしでも動きますか?

はい。JavaScript がなければ、すべての答えが質問の下に表示されたままになります。

### 答えにコードを入れられますか?

```sh
bundle exec jekyll serve
```

## 詳細

2つの開閉要素。

### 何が必要ですか？

ブラウザーだけです。

## よくある質問

2つの質問。

### テーマは無料ですか？

はい、MIT ライセンスです。

### GitHub Pages で動きますか？

はい、github-pages gem で動きます。

## ステップ

1. `_config.yml` にテーマを追加します。
2. プレーンな Markdown で `index.md` を書きます。
3. `bundle exec jekyll build` を実行します。
4. `modootoday-check` で結果を確認します。

## 見出しで書くステップ

### テーマの追加

`remote_theme` とプラグインを追加します。

### 執筆

front matter 付きのページを作ります。

### 公開

`main` にプッシュして GitHub Pages を有効にします。

## パネルが多いタブ

### Ruby

```ruby
puts "Hello"
```

### JavaScript

```js
console.log("Hello");
```

### Python

```python
print("Hello")
```

### Shell

```sh
echo Hello
```

### 名前がずっと長いタブ

```yaml
greeting: Hello
```

## パネルが二つのタブ

### macOS

```sh
brew install ruby
gem install jekyll bundler
```

### Linux

```sh
sudo apt install ruby-full
gem install jekyll bundler
```

## タイムライン

### ビルド

アラート、セクション、カード、タブ、ステータスバッジ、チェッカー。

### 書く

デザイントークン、`modootoday:` ブロック、ナビゲーション、コードのコピー。

### 確認

テーマ切り替え、パンくずリスト、目次、アコーディオン、ステップ、図。

### 公開

タイムライン、キーボードのキー、クライアント検索、`post` レイアウト。

## リスト形式のタイムライン

1. インストール: アラート、セクション、カード、タブ。
2. 書く: デザイントークン、ナビゲーション。
3. 確認: テーマ切り替え、目次、ステップ。

## ページセクション

`sections:` の項目とヒーローでランディングページを組み立てる帯です。

## ボタン

[はじめる](../guides/install.ja.md) [ルールを読む](https://github.com/modootoday/jekyll-theme-modootoday/blob/main/RULES.md)

## カード

- **短い** — 1行。
- **長めのカード** — 説明が長く数行に折り返すカードで、グリッド全体の余白、行の高さ、揃えを確認します。
- **バッジ付き** — カードにステータスを付けられます。 `status:available`
- **リンク付き** — [インストールガイド](../guides/install.ja.md)を読んでください。

## 3列のカード

- **アラート** — 5種類の GitHub アラート。 `status:available`
- **タブ** — アクセシブルなインストールタブ。 `status:partial`
- **検索** — 予定項目の例。 `status:planned`
- **トークン** — 色、角丸、フォント。 `status:available`
- **Sass** — コンポーネントごとに一つのパーシャル。 `status:available`
- **Markdown 版** — エージェント向けの Markdown。 `status:available`

## 4列のカード

- **アラート** — 5種類の GitHub アラート。 `status:available`
- **タブ** — アクセシブルなインストールタブ。 `status:partial`
- **検索** — 予定項目の例。 `status:planned`
- **トークン** — 色、角丸、フォント。 `status:available`
- **Sass** — コンポーネントごとに一つのパーシャル。 `status:available`
- **Markdown 版** — エージェント向けの Markdown。 `status:available`
- **グリッド** — 幅が 67rem 以上のセクションでは 4列、本文の列では 2×2。
- **行** — 8 枚のカードがどの行も埋めます。

## コントリビューター

直近のビルド時点の数値とコントリビューターです。

## インストール

このドキュメントをホーム画面に置き、オフラインでも読めます。

## リンクカード

2 枚のリンクカード。

- [インストール](../guides/install.ja.md) — サイトにテーマを追加します。
- [設定](../guides/configuration.ja.md) — すべての設定を一か所で確認します。

## 料金プラン

2つのプラン。2つ目がおすすめです。

### 無料

**$0**

- サイト 1つ

[始める](#)

### チーム

**$12**

- サイト 10個
- サポート

[チームを選ぶ](#)

## プッシュ通知

ブラウザーでリリース通知を受け取ります。

## 分割

片側にテキスト、もう片側に画像が来ます。

## コード付きの分割

キットをインストールし、ビルドのたびに検査ツールを実行します。

`file:terminal`

```sh
bundle add jekyll-theme-modootoday
bundle exec modootoday-check . _site
```

## 購読

リリースのたびにメールを 1 通受け取れます。
