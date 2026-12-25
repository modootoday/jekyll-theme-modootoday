---
lang: ja
permalink: /ja/recipes/standards/print-academic-and-scale/
source_rev: sha256:000000000000
translation_of: true
nav_order: 110
title: 印刷・学術変換・規模ベンチマーク
description: 製本余白と 2 段組み論文、標準ライブラリ SVG QR コード、Marimo ノートブック、APA/IEEE 引用、1,000 ページ規模計測の手順です。
last_modified_at: 2026-12-25T03:15:00+00:00
---
# 印刷・学術変換・規模ベンチマーク

実行時 JavaScript や必須 Ruby プラグインなしで、製本向け印刷スタイル、標準ライブラリの学術変換ツール、再現可能な大規模ベンチマークを利用できます。

## 1. 製本余白と 2 段組み論文

- **製本余白**: `modootoday.print.binding: true` を設定すると、製本用の `@page :left`・`:right` 交互余白が適用されます。
- **2 段組み論文**: 既存の `print: true` や 1 段 `print: paper` の出力を変えずに `print: {style: paper, columns: 2}` を利用できます。Ruby Sass 3.7 互換（`@supports selector(...)` 不使用）です。
- **ビルド時 SVG QR コード**: `lib/modootoday/stubs/print/qr.rb` が標準ライブラリ Ruby のみで安全な SVG QR コードを生成します（実行時 JS なし）。

## 2. Marimo ノートブックと CSL 引用プリセット

Python を実行せずに静的ノートブックを変換し、参考文献の書式を整えます。

```sh
modootoday-stubs . --academic=marimo:notebook.py --out=docs/notebooks --write
modootoday-stubs . --academic=bib:refs.bib --csl=apa --out=docs/papers --write
modootoday-stubs . --academic=bib:refs.bib --csl=ieee --out=docs/papers --write
```

- `lib/modootoday/stubs/academic/marimo.rb` は Marimo `.py` セルを静的に解析し、Python コードを実行しません。
- `--csl=apa|ieee` で `_data/publications.yml` の引用を APA・IEEE 形式で出力できます。
- `script/figures/` のインライン `$...$` 静的 MathML ヘルパーと組み合わせると JS なしで数式を表示できます。

## 3. 大規模ベンチマーク

リポジトリーにファイルを残さず、合成大規模サイトのビルド時間と RSS メモリを計測します。

```sh
ruby script/bench/scale.rb --pages=100
ruby script/bench/scale.rb --pages=1000
```

`_includes/modootoday/` の線形 `O(N)` Liquid 処理により、1,000 ページ規模の Track A・B ビルドも GitHub Pages の時間制限内に収まります。

詳細は [学術出版とノートブック](../media/academic-publishing.ja.md)と [印刷と PDF の移行](../print-migration.ja.md) を参照してください。
