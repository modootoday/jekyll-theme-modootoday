---
lang: ja
permalink: /ja/components/
translation_of: true
source_rev: sha256:c3c3ca8a426e
nav_order: 0
layout: examples
zoom: true
title: コンポーネント
description: すべてのコンポーネントについて、元の Markdown と実際の表示結果を並べて紹介します。欲しい見た目を選び、そのソースをそのままコピーして使えます。
schema: {faq: auto}
examples: [badge, kbd, loading, progress, callout, callout-content, code, code-titles, filetree, quote, embed, figure, gallery, widget, chart, params, table, accordion, details, faq, steps, steps-headings, tabs, timeline, timeline-list, cards, cards-3, cards-4, buttons, contributors, install, linkcards, pricing, push, split, subscribe]
sections:
  - group-text
  - badge
  - anchor
  - kbd
  - lists
  - loading
  - progress
  - badge-legend
  - group-blocks
  - callout
  - callout-content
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
  - {c: chart, name: chart, type: bar}
  - filter
  - {c: params, name: params}
  - table
  - group-disclosure
  - {c: accordion, name: accordion}
  - {c: details, name: details}
  - {c: faq, name: faq, exclusive: true}
  - {c: steps, name: steps}
  - {c: steps, name: steps-headings}
  - {c: tabs, name: tabs}
  - {c: timeline, name: timeline}
  - {c: timeline, name: timeline-list}
  - group-sections
  - {c: cta, name: buttons}
  - {c: features, name: cards, cols: 2, badge: bottom}
  - {c: features, name: cards-3, cols: 3, reveal: true}
  - {c: features, name: cards-4, cols: 4}
  - {c: contributors, name: contributors}
  - {c: install, name: install}
  - {c: linkcards, name: linkcards}
  - {c: pricing, name: pricing, recommended: 2}
  - {c: push, name: push}
  - {c: split, name: split, visual: split-demo, decor: decor-demo, tag: "イラスト", side: start, ratio: "5:7", label: "見出し、2 行のテキスト、ボタンがある画面"}
  - {c: subscribe, name: subscribe, bleed: true}
  - group-chrome
  - breadcrumb-toc
  - icons
  - language-switcher
  - nav
  - posts
  - pagination
  - search
  - theme-toggle
last_modified_at: 2026-12-27T09:26:18+00:00
---
# コンポーネント

どのコンポーネントも普通の Markdown です。各例では Markdown のソースと、同じソースからテーマが描いた実際の表示結果を続けて示します。表示結果はいまお使いのライト／ダークモードのままです。ソースをコピーして貼り付ければ同じ結果になります。github.com では素の要素として表示されます。

コンポーネントはテキストとインラインからサイト共通要素まで用途ごとにまとめ、まとまりの中では英語のタイトルの A-Z 順に並べます。どの言語でも英語のページと順序は同じです。ボタンとカードは[ページセクション](#ページセクション)のまとまりにあります。

[キッチンシンクを開く](kitchen-sink.ja.md) [設定](../guides/configuration.ja.md)

## テキストとインライン

本文のテキストと、段落の中の短い要素に使うスタイルです。

## バッジ

`status:available` 決まった接頭辞のコードスパンがバッジになります。status（available、partial、planned）と tag があります。ステータスバッジは名前の前に色の点を表示します。点は CSS で描くので、スクリーンリーダーは名前だけを読み上げ、強制カラーモードでも見えます。

`status:available` `status:partial` `status:planned`

`tag:beta`

## 見出しアンカー

`status:available` `modootoday.heading_anchors: true` のとき、ドキュメントと投稿の `##` と `###` の見出しの末尾に、その見出し自身へのリンクが付き、読む人がセクションごとのアドレスをコピーできます。見出しにポインターを重ねるか、リンクにキーボードのフォーカスがあると表示され、タッチ画面では常に表示されます。このページの見出しにポインターを重ねて確かめてください。コンポーネントセクションの見出しはもとの動作のままで、スクリプトは使いません。

```yaml
modootoday:
  heading_anchors: true
```

## キーボードキー

`status:available` kbd とコロンで始まるコードスパンがキーボードキーになります。キーは空白なしの `+` でつなぎます。

`kbd:Ctrl+K` か `kbd:/` で検索を開きます。

## リスト

`status:available` `_config.yml` に `modootoday.lists` を書くと、通常のセクションとページに 2つのリストスタイルが適用されます。`link_chips: true` は、すべての項目がリンク 1つだけのリストをチップの行にし、`titled_items: true` は太字のタイトルとコロンで始まる項目にタイトルと区切りを付けます。`hero: {checks: true}` は、上のようにヒーローの最初のリストをチェックマークの行にします。コンポーネントのセクションのリストは元のスタイルのままです。

- [インストール](../guides/install.ja.md)
- [設定](../guides/configuration.ja.md)
- [アクセシビリティ](../guides/accessibility.ja.md)

タイトル付きの項目:

- **チップ**: リンクだけのリスト
- **タイトル付き項目**: 太字のタイトル、コロン、続いてテキスト

## 読み込み表示とスケルトン

`status:available` loading または skeleton とコロンで始まるコードスパンは、スピナー、細い上部バー、プレースホルダー（text、card、image、avatar、row）になります。それぞれ `role="status"` とスクリーンリーダー向けの読み込みラベルが付き、利用者が視差効果を減らす設定にしていると動きません。スタイルは別のスタイルシートにあり、使うページだけが読み込みます。

`loading:spinner`

`skeleton:avatar`
`skeleton:text`
`skeleton:card`

## 進捗

`status:available` progress とコロンのあとに 0 から 100 の整数が続くコードスパンは、値をテキストでも示すラベル付きの進捗バーになります。

翻訳 `progress:60`

## ステータスの凡例

| バッジ | 意味 |
|---|---|
| `status:available` | 提供中で安定 |
| `status:partial` | 既知の制限あり |
| `status:planned` | ロードマップにある |

## ブロック

段落と段落の間に単独で置くブロックです。

## アラート

`status:available` GitHub のアラートが、言語に合った見出し付きのコールアウトになります。種類は note、tip、important、warning、caution の 5つです。スクリーンリーダーはノート（`role="note"`）として読み上げます。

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

## 内容のあるアラート

アラートにはリストやコードも入れられます。マーカーの行にはほかの文字を書かないでください。

> [!TIP]
> 公開する前に:
>
> - `modootoday-check` を実行する
> - `bundle exec jekyll serve` でプレビューする

## コードブロック

`status:available` フェンスのコードブロックは構文が色分けされ、ブロックの上端（`file:` のタイトルがある場合はタイトルの行）にアイコンのコピーボタンが付きます。コードがクリップボードにコピーされると、スクリーンリーダーに「コピーしました」と伝えます。長い行はスクロールし、キーボードでもブロックに移動できます。

```ruby
Jekyll::Hooks.register :site, :post_write do |site|
  puts "Built #{site.pages.size} pages"
end
```

## コードのタイトルと diff

`status:available` フェンスのコードブロックの直前に、file とコロンで始まるコードスパンだけの行を置くと、ブロックのタイトルバーになります。`diff` ブロックは追加行と削除行に色を付け、プラスとマイナスの記号を残します。

`file:_config.yml`

```yaml
theme: jekyll-theme-modootoday
```

```diff
- remote_theme: old/theme
+ theme: jekyll-theme-modootoday
```

## ファイルツリー

`status:available` `c: filetree` セクションでは、入れ子のリストがフォルダーツリーとして描かれます。入れ子のリストがある項目はフォルダーです。`sections:` に `collapse: true` を指定するとネイティブの `<details><summary>` でフォルダーを折りたためます（JS なし、厳格 CSP 安全）。`open: true` を添えると初期状態で開きます。

- docs
  - _config.yml
  - index.md
  - ko
    - index.md

## 引用

`status:available` `c: quote` セクションでは、最終行がダッシュ（—）で始まる引用の、その行が出典になります。

> ドキュメントが github.com でもサイトでも読みやすい。
>
> — テーマの利用者

## メディア

画像、図、ダイアグラム、埋め込みフレーム、ウィジェットです。

## 埋め込み

`status:available` embed とコロン、https の URL、任意のタイトルからなるコードスパンだけの段落は、遅延読み込みされる 16:9 のフレームになり、読み込み中も領域を確保します。サイト設定で `embed_consent: true` にすると、代わりに相手のサイト名を示すリンクが表示され、フレームは読者が選択したときだけ読み込みます（[設定](../guides/configuration.ja.md) を参照）。

`embed:https://modootoday.github.io/jekyll-theme-modootoday/assets/images/sample.svg サンプルページの図`

## 図

`status:available` 画像だけの段落のあとに*強調*だけの段落が続くと、キャプション付きの図になります。代替テキストは必須です。

![左の Markdown ソースが右のスタイル付きページになる](../assets/images/sample.svg)

*左が Markdown、右が表示結果です。*

front matterに `zoom: true` を書くか、サイト全体で `modootoday.zoom: true` にすると、段落に単独で置いた写真やスクリーンショットを選んだときにポップオーバーで大きく開きます（代替テキストが空の画像は装飾とみなし、そのままにします）。Esc、閉じるボタン、外側のクリックで閉じます。スクリプトは不要で、ポップオーバーに対応しないブラウザーでは普通の画像のままです。

![植物とアームチェアのある日当たりのよい部屋](../assets/images/gallery/room.webp)

*写真を選ぶと大きく表示されます。*

## ギャラリー

`status:available` `c: gallery` セクションでは、画像のリストがサムネイルのグリッドになります。各サムネイルは JavaScript なしで原寸表示を開きます。すべての画像に代替テキストが必要です。

- ![植物とアームチェアのある日当たりのよい部屋](../assets/images/gallery/room.webp)
- ![低い太陽の下のピンク色の砂丘](../assets/images/gallery/dunes.webp)
- ![静かな池を囲む熱帯の葉](../assets/images/gallery/leaves.webp)
- ![山の湖に延びる木の桟橋](../assets/images/news/travel-sm.webp)
- ![緑の丘に並ぶ風力発電機と太陽光パネル](../assets/images/news/energy-sm.webp)
- ![クリーム、紫、コーラルの色見本を扇形に広げた様子](../assets/images/projects/brand.webp)

## ウィジェット

`status:available` `c: widget` セクションでは、`widget:` が指す custom element（`modootoday.scripts` に `element:` で登録）が見出しの後に置かれ、`props` は `data-props` に JSON として入ります。セクションのテキストは要素が動くまで表示される代替テキストで、サイトのモジュールはその要素があるページでだけ読み込まれます。

3 から数えるカウンターです。JavaScript がない場合は、代わりにこの文が表示されます。

## データ

表とグラフ、そしてそれらを読みやすくする機能です。

## グラフ

`status:available` `c: chart` セクションで、または `modootoday.chart.enabled` を有効にしたときに `chart:bar` だけの行の後で、表はグラフの figure になります。表はグラフのテキストとして残ります。`modootoday.chart.src` があればサイトの Chart.js がグラフを描いて表はその下に畳まれ、なければ読者には表が表示されます。表の後の強調だけの行はキャプションになります。

| 四半期 | ドキュメント | ブログ |
|---|---|---|
| 第1四半期 | 4,160 | 2,030 |
| 第2四半期 | 5,270 | 2,770 |
| 第3四半期 | 5,910 | 3,120 |

*四半期ごとの訪問数*

## 絞り込み

`status:available` `sections:` の項目に `filter: true` と書くと、そのセクションの最初のリストか表の上に検索欄ができます。入力した語をすべて含む項目だけが残り、表示中の件数を知らせます。`filter: {facet: 2}` は、すべての行を表示する「すべて」ボタンに続けて、表の 2列目の値ごとにボタンも追加します。`sections:` のないページでは front matter に `filter:` を、ディレクトリページでは `filter_text: true` を書きます。JavaScript がなければすべての項目が表示されます。[マーケットプレイス用スターターの登録案内ページ](https://modootoday.github.io/jekyll-theme-modootoday-marketplace-starter/submit/)と[検索のレシピ](../recipes/search.ja.md)を参照してください。

## パラメーター表

`status:available` `c: params` セクションでは、表が名前、型、既定値、説明でオプションを並べます。`required` だけのセルは必須バッジになります。

| 名前 | 型 | 既定値 | 説明 |
|---|---|---|---|
| `title` | 文字列 | `required` | ページタイトル |
| `cols` | 数値 | 2 | カードの列数 |

## 表

`status:available` すべての表は、テーマがページを描画するときに付けるスクロール枠（`div.mt-table`）に入ります。2〜3列の表はセル内で折り返しますが、各列は 5rem（最後の列は 9rem）より狭くならず、それを超える分は枠がスクロールします。列より長い単語やコードだけが途中で折り返されます。4列以上の表は 1列あたり約 9rem まで広がってからスクロールし、最初の列は画面に残ります。最初の列のコードと右揃え・中央揃えのセルは折り返さず、端の影と、スクロール連動アニメーションに対応したブラウザーではその側の内容が薄くなる表示で、まだスクロールできることがわかります。

40rem より狭い画面では、`c: params` の表は行ごとのブロックになり、各セルに列名のラベルが付きます。ほかの表も形に応じて同じように積み重なるので、どの言語でも同じ表が積み重なります。3列以上の表はすべて、2列の表は単語やコードのせいで枠がスクロールするときです。そのため、ページに狭い画面向けの記述は要りません。

3つのクラスは、サイトがページ本文の外、自分で書くレイアウトや include に置く表のためのフックです。

```text
table.mt-table--stack  40rem 未満で行がラベル付きのブロックになる
table.mt-table--dl     2 列の表：40rem 未満でキーの下に値
table.mt-table--fixed  同じ幅の列、どこでも折り返す（比較表向け）
```

ページ本文では付けられません。kramdown の属性リスト（`{: .mt-table--stack}`）は kramdown 専用で、GitHub はそのまま文字として表示し、`modootoday-check` が報告します。積み重ねる表示には JavaScript が必要で、ない場合は表がスクロールします。`mt-table--fixed` を付けた表は積み重なりません。

| キー | 既定値 | 説明 |
|---|---|---|
| `color_scheme` | `auto` | OS に合わせるか、ライトかダークに固定する |
| `badges` | `true` | ステータスのコードスパンをバッジに変換する |

## 開閉と順序

必要なときに開く内容と、順に読む内容です。

## アコーディオン

`status:available` `c: accordion` セクションでは、`###` 見出しが下の内容を開閉するボタン（`aria-expanded`）になります。Enter か Space で切り替えます。`exclusive: true` でそのセクション内のパネルを一つだけに制限し、`exclusive: <group>` でページ内の複数のアコーディオンセクション間で排他グループを共有します（`data-accordion-exclusive`）。JavaScript がなければすべての答えが表示されます。

### JavaScript なしでも動きますか?

はい。すべての答えが質問の下に表示されたままになります。

### 答えにコードを入れられますか?

```sh
bundle exec jekyll serve
```

## 詳細

`status:available` `c: details` セクションでは、各 `###` 見出しがブラウザー標準の開閉要素になります。JavaScript なしで開閉します。セクションに `exclusive: true` を指定すると項目が同じ名前を共有し、一つを開くと開いていた項目が閉じます。下のよくある質問がこの設定を使っています。グループ名（`exclusive: <group>`）を指定すると、複数の `c: details` や `c: faq` セクションで同じ `name="mt-x-<group>"` を共有できます。自動の高さへアニメーションできるブラウザーでは項目が滑らかに開き、視差効果を減らす設定の読者にはすぐに開きます。

### 何が必要ですか？

ブラウザーだけです。

## よくある質問

`status:available` `c: faq` セクションは詳細と同じように動きます。このページのように `schema: {faq: auto}` を設定すると、質問と回答がページの FAQPage 構造化データにもなります（[構造化データ](../guides/structured-data.ja.md) を参照）。

### テーマは無料ですか？

はい、MIT ライセンスです。

### GitHub Pages で動きますか？

はい、github-pages gem で動きます。

## ステップ

`status:available` `c: steps` セクションでは、番号付きリストが番号付きのステップになります。

1. `_config.yml` にテーマを追加します。
2. プレーンな Markdown で `index.md` を書きます。
3. `bundle exec jekyll build` を実行します。

## 見出しで書くステップ

1つのステップに複数行が必要なら、リストの代わりに `###` 見出しを使います。

### テーマの追加

`remote_theme` とプラグインを追加します。

### 公開

`main` にプッシュして GitHub Pages を有効にします。

## タブ

`status:available` `c: tabs` セクションでは、`###` 見出しと直後のコードブロックが 1つのタブになります。2つ以上書いてください。矢印キーでタブを移動し、Home と End で先頭と末尾に移ります。JavaScript がなければすべてのブロックが見出しの下に表示されます。 タブのまとまりに `{c: tabs, name: install, group: os}` のように `group:` で同じキーを付けると、1つのまとまりでタブを選んだときに、同じページの他のまとまりでも同じ名前のタブが選ばれます。`modootoday.tabs_sync: page` ならキーがなくてもタブ名が同じまとまりが一緒に切り替わり、`true` なら読者が選んだタブを次のページでも覚えます（サイトのパスごとに、ブラウザーのローカルストレージにタブ名だけを残します）。覚えたタブはページのスクリプトが動いてから戻すので、一瞬だけ最初のタブが表示されることがあります。

### macOS

```sh
brew install ruby
```

### Linux

```sh
sudo apt install ruby-full
```

## タイムライン

`status:available` `c: timeline` セクションでは、`###` 見出しが線上の点になります。

### ビルド

アラート、セクション、カード、タブ。

### 確認

テーマ切り替え、パンくずリスト、目次。

## リストで書くタイムライン

番号付きリストでも書けます。

1. インストール: アラート、セクション、カード。
2. 執筆: デザイントークン、ナビゲーション。
3. 確認: テーマ切り替え、ステップ。

## ページセクション

`sections:` の項目とヒーローでランディングページを組み立てる帯です。

## ボタン

`status:available` リンクだけの段落がボタンになり、最初のリンクが主ボタンです。ヒーロー（最初の `##` の前）と `c: cta` セクションで使えます。30rem より狭い画面では、ヒーローのボタンを開始側に1行に1つずつ並べ、ヒーローの見出しの長い単語はページの言語の規則でハイフンを入れて改行します。

[はじめる](../guides/install.ja.md) [設定を読む](../guides/configuration.ja.md)

## カード

`status:available` `c: features` セクションでは、**太字**で始まるリスト項目がカードになります。太字がカードのタイトルになり、直後の区切り 1つ（` — `、`: `、全角の `：`）は表示しません。本文の後ろにあるコロンはそのまま残ります。`cols: 2`、`cols: 3`、`cols: 4` で列数を決めます。基準は画面ではなくセクションの幅です。どのカードも 16rem 以上の幅を保てるときだけ列が増えます。33rem 未満では 1列、33rem から 2列、`cols: 3` は 50rem から 3列、`cols: 4` は 67rem から 4列です。2列のとき、`cols: 3` の奇数枚目の最後のカードは 1行を使います。そのため、このページのような本文の列では `cols: 3` は 2 枚と 1行分の 1 枚、`cols: 4` は 2×2 になり、広い画面のドキュメントのホームのような広いセクションでは `cols: 3` が 3列になります。

- **プレーンな Markdown** — github.com でも読みやすいページになります。
- **バッジ付き** — カードにステータスを付けられます。 `status:available`

`badge: bottom` を付けると、項目の末尾にあるステータスバッジがカードの下端に置かれ、同じ行のバッジがそろいます。

## 3列のカード

同じリストを `cols: 3` で書いた例です。`reveal: true` を付けると、セクションが画面に入るときにゆっくり表示されます。スクロール連動アニメーションに対応したブラウザーで、読者が動きを許可している場合にだけ動作し、それ以外の環境ではそのまま表示されます。スクリプトは使いません。

- **アラート** — 5種類のアラート。
- **タブ** — アクセシブルなコードタブ。
- **検索** — クライアントサイド検索。

## 4列のカード

`cols: 4` を使った例です。この本文の列では 2×2、幅が 67rem 以上のセクションでは 4列になります。

- **アラート** — 5種類のアラート。
- **タブ** — アクセシブルなコードタブ。
- **検索** — クライアント側の検索。
- **カード** — 2列から 4列のグリッド。

## コントリビューター

`status:available` `c: contributors` セクションは `_data/contributors.yml`（または `.json`、`data:` で指定したファイル）や `site.github` メタデータから、ビルド時のリポジトリ数値とコントリビューター一覧を出力します。クライアント JavaScript や実行時のネットワーク通信は使いません。任意キーは `figures: false`、`limit:`、`cols: 2|3|4` です。URL は `http://`、`https://`、単一スラッシュのサイトパスのみ許可され、`modootoday-check` が必須項目とスキームを検証します。

直近のビルド時点の数値とコントリビューターです。

## インストール

`status:available` `c: install` セクションは本文、インストールボタン、案内文を出力します。ボタンはブラウザーがサイトのインストールを提案するまで隠れており、クリックしたときだけブラウザー自身のダイアログを開きます。案内文はメニューや共有メニューからインストールするブラウザー向けです。インストールしたアプリの中ではセクションが隠れます。`modootoday.pwa.enabled: true` が必要で、このサイトではオンになっています。Chrome と Edge ではここにボタンが表示され、ほかのブラウザーでは案内文が表示されます。[インストールできるサイト](../recipes/pwa.ja.md#インストールする)を参照してください。

このドキュメントをホーム画面に置き、オフラインでも読めます。

## リンクカード

`status:available` `c: linkcards` セクションでは、リンクで始まるリスト項目がカードになります。カード全体がリンク先です。

- [インストール](../guides/install.ja.md) — サイトにテーマを追加します。
- [設定](../guides/configuration.ja.md) — すべての設定を一か所で確認します。

## 料金プラン

`status:available` `c: pricing` セクションでは、各 `###` 見出しが価格、機能リスト、リンクからなるプランカードになります。`recommended` パラメーターは一つのプランにおすすめラベルを付けます。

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

`status:available` `c: push` セクションは本文、任意の通知切り替えボタン、ステータスメッセージ、非対応ブラウザー向けの案内文を出力します。ボタンはブラウザーが `PushManager` に対応し、`modootoday.pwa.enabled: true` とともに `modootoday.pwa.push`（`vapid_public_key` と `subscribe_url`）が設定されるまで隠れたままです。権限は読者がボタンをクリックしたときだけ要求し、読み込み時には通信しません。[インストールできるサイト](../recipes/pwa.ja.md#web-プッシュ)を参照してください。

ブラウザーでリリース通知を受け取ります。

## 分割

`status:available` `c: split` セクションは、セクション自体の幅が 56rem 以上あるとテキストと画像を上端をそろえて横に並べ、それより狭い列（サイドバーや目次の横にある本文の列を含む）では縦に積みます。分割ヒーローのタイトルはセクションの幅に合わせて大きさが変わります。画像は `visual:` の include です。`side: start` は画像を開始側に移し、`ratio: "5:7"` は画像に広い列を割り当てます。ここの `label:` のように、項目のほかのキーは include で `include.section.label` として受け取れます。この画像はイラストです。`class="mt-illustration"`、`role="img"`、`aria-label` がある `figure` で、`.mt-illustration-tag` バッジの文字もラベルに含めます。`decor: decor-demo` は上の角の点を `aria-hidden` の装飾として加えます。ヒーローも同じ形にできます。`hero: {c: split, visual: <名前>, side: start, ratio: "5:7"}` は、タイトル、リード文、チェック行、ボタンをテキストの列に置き、include をその横に置きます。キッチンシンクのヒーローがこの形です。

`c: split` セクションや分割ヒーローの `visual: code` には include が不要です。そのセクションの最初のコードブロック（`file:` のタイトルがある場合はタイトルも）が画像の列に移り、コードのスタイルとコピーボタンはそのまま使えます。`chrome: terminal`（使うページだけに読み込まれる小さなシート）は枠線と装飾用のバーを加え、スクリーンリーダーはこのバーを読み飛ばします。ほかの場所の `visual: code` は、これまでどおりサイトの `_includes/` 配下の `sections/code.html` を指します。

片側にテキスト、もう片側に画像が来ます。

## 購読

`status:available` `c: subscribe` セクションは、テキストと `modootoday.subscribe.action` のアドレスに送信するメールフォームを表示します。この設定がない場合はテキストだけを表示します。ここでは項目に `bleed: true` もあります。どのセクション項目と `hero:` にも指定でき、内容は読みやすい幅のまま、`--mt-bleed-bg`（既定は muted のサーフェス色）の背景帯が画面の全幅に広がります。`bleed: wide` は内容の幅もコンテナ幅まで広げます。サイドバーや目次があるページでは、帯は本文の列の中に収まります。

リリースのたびにメールを 1 通受け取れます。

## サイト共通要素

すべてのページに共通する部分で、ページに Markdown を書かなくてもレイアウトが追加します。

## パンくずリストと目次

`status:available` ドキュメントページには、URL から作るパンくずリストと、`##`・`###` 見出しから作る目次が付きます。目次は広い画面では横に、狭い画面では折りたたみの箱に表示されます。レイアウトが付けるので、書くソースはありません。無効にするには `components` から `breadcrumb` か `toc` を外すか、1ページだけなら `toc: false` を書きます。サイドバーのあるページでは、80rem 以上で本文の列が目次の列の場所まで広がります。ホームページがその例です。JavaScript があれば、スクロールに合わせて目次が読んでいるセクションに印を付けます。なければ普通のリンクのリストです。この印だけを無効にする設定はありません。印は目次と一緒に付くので、`components` から `toc` を外すか `toc: false` を書くと、印のための小さなスクリプトも読み込まれません。このページの上部と横がその表示結果です。

```yaml
modootoday:
  components: [callout, badge, hero, cta, card, tabs, code-copy, nav, pagination, theme-toggle]
```

## アイコンとロゴ

`status:available` テーマのアイコン(地球儀、太陽と月、検索、アラートの種類、コピー、編集、前後、外部リンク、パンくずの矢印)は `currentColor` のインライン SVG なので、ライト・ダークに追従し、追加のリクエストもありません。アイコンはスクリーンリーダーから隠し、アイコンだけのボタンには個別の名前を付けます。向きのある矢印は右から左へ書くページで反転します。`logo` を設定するとサイト名の前に modootoday マーク(または独自の画像)が表示され、`favicon` を設定すると同じ形のブラウザーアイコンが付きます。このページのヘッダーとフッターがその結果です。

```yaml
modootoday:
  logo: brand        # brand | /assets/img/logo.svg
  favicon: brand     # brand | /favicon.ico
```

## 言語切り替え

`status:available` `languages:` と `language_switcher: header` を設定すると、ヘッダーに言語一覧を開く地球儀ボタンが出ます。言語が増えても幅は変わりません。言語名はそれぞれの言語で書かれ、現在の言語には `aria-current` が付きます。一覧は Esc で閉じます。このページのヘッダーの地球儀がその表示結果です。

```yaml
modootoday:
  languages: [en, ko, ja]
  language_switcher: header
```

## ナビゲーション

`status:available` ヘッダーのメニューは `_data/nav/main.yml` から作られます。`items:` がある項目は広い画面でドロップダウンのグループになり、狭い画面ではメニューボタンが出ます。開いたメニューは Esc で閉じます。このページのヘッダーがその表示結果です。

```yaml
- {title: Install, url: /install/}
- {title: Components, url: /components/}
- title: More
  items:
    - {title: Public API, url: /api/}
```

## 投稿とアーカイブ

`status:available` `layout: post` は日付、著者、タグを表示します（`p.mt-post-meta`）。

```yaml
---
layout: post
title: Hello
date: 2026-10-30
author: Won
tags: [release]
---
```

## 前後のページ

`status:available` ナビゲーションにあるページには、ナビゲーションの順に前後のページへのリンクが付きます。隠すには front matter に `pagination: false` と書きます。30rem より狭い画面では2つのリンクを縦に重ね、長いタイトルが狭い半分の幅で途中から折り返さないようにします。このページの下部がその表示結果です。

```yaml
---
title: Components
pagination: false
---
```

## 検索

`status:available` `search.json` ファイルを使うクライアント検索がヘッダーに入ります（`<search>` ランドマーク）。`kbd:Ctrl+K` か `kbd:/` で検索欄に移動します。サイトのルートに `search.json` を置くと有効になります。[このサイトのファイル](https://github.com/modootoday/jekyll-theme-modootoday/blob/main/docs/search.json)をコピーしてください。このページのヘッダーの検索欄がその表示結果です。

## テーマ切り替え

`status:available` ヘッダーのボタンでライトとダークを切り替え、選んだ設定を記憶します。どちらかに固定するには `color_scheme` を使います。このページのヘッダーのボタンがその表示結果です。

```yaml
modootoday:
  color_scheme: auto   # auto | light | dark
```
