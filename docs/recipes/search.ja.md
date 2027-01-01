---
lang: ja
permalink: /ja/recipes/search/
translation_of: true
source_rev: sha256:67c911170282
nav_order: 25
title: 検索
description: ヘッダーの検索を有効にし、インデックスに入れる内容と検索語の照合方法を決め、長いリストや表を読者が入力して絞り込めるようにする方法を説明します。
last_modified_at: 2027-01-01T09:23:50+00:00
---
# 検索

ヘッダー検索は Liquid が作る `search.json` ファイルを 1つ読み込みます。そのため、プラグインや外部サービスなしでクラシックな GitHub Pages でも動きます。検索スクリプトとこのファイルは、読者が検索欄に初めてフォーカスしたとき、または `/` か Ctrl+K を押したときに読み込みます。検索しない訪問ではどちらも読み込みません。ショートカットは入力欄で文字を入力している間を除いてどこでも使えます。48rem 以上でマウスやトラックパッドを使うと、空の検索欄に `/` のヒントが表示され、フォーカスが入るか文字を入力すると消えます。

## 有効にする

サイトのルートに `search.json` ファイルを追加します。front matter に `layout: null` と書き、本文は `modootoday/search.json` を include する 1行です。[このサイトのファイル](https://github.com/modootoday/jekyll-theme-modootoday/blob/main/docs/search.json)をコピーしてください。

すべてのページのヘッダーに検索欄が表示されます。front matter に `search: false` と書いたページと、タイトルのないページは除外されます。

多言語サイトでは、front matter に `lang: <lang>` を書いた `en/search.json`、`ko/search.json`、`ja/search.json` のような言語別シャードを追加できます。各ページは自分の言語のシャードだけを読み込み、なければ `/search.json` に戻ります。

既定で Liquid が `h2`・`h3` 見出し（`url#id`、見出し、親ページタイトル、25 語の抜粋）も索引するため、結果が該当セクションへ直接つながります。ページ単位の項目だけにするには `modootoday.search` の下に `headings: false` を設定してください。

## インデックスの内容を決める

```yaml
modootoday:
  search:
    words: 2000                 # 各ページ本文から索引する語数。0 で全文（既定は 300）
    collections: [skills]       # output: true のコレクション。投稿の後に索引します
    fields: [description, tags] # 本文と一緒に検索する front matter
    exclude: [/v1/]             # 除外する URL の接頭辞。例: 古い版のドキュメント
    headings: false             # 任意: h2/h3 見出しアンカー索引をオフ（既定 true）
```

本文を長く入れるほど多く見つかりますが、読者は初めての検索でインデックス全体をダウンロードします。ビルドした `search.json` が 1.5 MB を超えると `modootoday-check` が警告します。

## 検索語の照合方法を決める

```yaml
modootoday:
  search:
    match: terms   # すべての語を順不同で（既定の substring は入力どおり）
    compact: true  # 空白を除いた比較もします
    results: 12    # 既定は 8
```

大文字と小文字を区別せず、テキストを Unicode NFC にそろえて比較するので、2 通りの書き方のアクセントやハングルの音節も互いに見つかります。`compact: true` は韓国語のように分かち書きが揺れる言語向けの設定です。검색량조회 で 검색량 조회 が見つかり、その逆も見つかります。タイトルが一致するページが先に、ページの言語の結果がほかの言語より先に表示されます。語幹処理と初声検索はしません。

これらのキーがなければ、検索はこれまでと同じです。入力どおりに探し、結果は 8件、各ページ 300 語を索引します。

## オフラインハイブリッド検索

`modootoday.search` の下に `hybrid: true` を設定すると `data-search-hybrid="1"` が出力され、最初の検索時に `assets/js/modootoday/chrome/search/hybrid.js` を遅延読み込みします。

```yaml
modootoday:
  search:
    hybrid: true
```

順位付けは BM25F（`k1=1.2`、`b=0.75`、重み `title: 4`、`headings: 2.5`、`parent: 2`、`tags: 2`、`text: 1`）と任意の Int8 量子化 `search-vec.json`（または `search-<lang>-vec.json`）ベクトルシャードのコサイン類似度を組み合わせます。ベクトルシャードがない場合は、外部依存・`innerHTML`・インラインスタイルなしで BM25F と文字バイグラム重複へフォールバックします。決定論的な Int8 シャードは `modootoday-stubs SRC --search-vectors --write`（Ruby）または `jekyll-modootoday build --emit-vectors`（Rust ネイティブ）でオフライン生成できます。

検索は 2文字から、漢字・かな・ハングルなら 1文字（표、表）から始まります。結果のタイトルと抜粋で一致した語はすべて `mark` になり、プライマリカラーを薄く敷いた背景に下線が付きます（1行の抜粋では下線だけになり、省略記号で切れた語に色が残りません）。見た目は `.mt-search-results mark` で変えられます。Tab で検索ボックスの外に出ると結果は閉じ、Esc は検索語を消します。

Cookie なしでゼロ件検索語を記録するには、`modootoday.search.zero_endpoint` にサイト相対パス（`/_analytics/search-zero`）または認証情報のない `https://` URL を指定します。設定時は `assets/js/modootoday/chrome/search.js` が `assets/js/modootoday/chrome/search/zero.js` を遅延読み込みし、`600ms` デバウンス・重複排除（1ページ最大 32件）・`credentials: "omit"` で `{ "query": "..." }`（最大 80文字）をヘッダー検索・検索ページ・コマンドパレットから送信します。受信側の設定は [エッジ AI・MCP・ゼロ件検索アナリティクス](system/edge-ai-analytics.ja.md) を参照してください。

## リストや表を絞り込む

1ページの長いリストや表は、その `sections:` の項目に `filter:` を追加します。`sections:` のないページでは front matter に追加します。

```yaml
sections:
  - {name: tools, filter: true}
  - {name: plans, filter: {facet: 3}}
```

そのセクションの最初のリストか表の上に入力欄ができ、入力した語をすべて含む項目だけを表示して、表示中の件数を知らせます。照合方法は `compact: true` と同じです。`facet: 3` は表の 3列目の値ごとにボタンを追加します。ディレクトリページでは `filter_text: true` でカードの上に同じ入力欄を置きます。JavaScript がなければすべての項目が表示されます。`filter:` のオプションはすべて[コンポーネントのページ](../components/index.ja.md)にあり、両方の絞り込みは[マーケットプレイス用スターターの登録案内ページ](https://modootoday.github.io/jekyll-theme-modootoday-marketplace-starter/submit/)で確認できます。
