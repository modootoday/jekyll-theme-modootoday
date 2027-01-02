---
lang: ja
permalink: /ja/recipes/media/academic-publishing/
source_rev: sha256:e9d92b5ae2cf
translation_of: true
nav_order: 30
title: 学術出版とノートブック
description: BibTeX・CSL-JSON の参考文献と Jupyter ノートブックを print paper モードや静的 MathML 互換の静的ページへ変換する手順です。
last_modified_at: 2027-01-02T03:19:45+00:00
---
# 学術出版とノートブック

`modootoday-stubs` は BibTeX/CSL-JSON の参考文献と Jupyter `.ipynb` ノートブックを、`print: paper` および静的 MathML 互換で再現可能なプラグイン不要の `md-components v1` ファイルへ変換します。

## 1. BibTeX と CSL-JSON の引用

まずプレビューで確認し、書き込みや CI での差分チェックを行います。

```sh
modootoday-stubs . --academic=bib:references.bib --out=docs/papers
modootoday-stubs . --academic=bib:references.bib --out=docs/papers --write
modootoday-stubs . --academic=bib:references.json --out=docs/papers --check
```

対応する BibTeX エントリー種別は `article`、`inproceedings`、`book`、`misc`、`techreport`、`phdthesis` で、CSL-JSON の配列・オブジェクトも扱えます。出力ファイル:

- `_data/publications.yml`: 決定論的にソートされたレコード（`id`、`type`、`title`、`authors`、`year`、`venue`、`doi`、`url`）。
- `<out>/index.md`（既定 `out`: `publications`）: 生 HTML なしの `layout: doc`・`print: paper` 静的引用ページ（`https://`/`http://` URL 許可リストおよび DOI 検証）。

## 2. Jupyter `.ipynb` ノートブック

任意のノートブック HTML やスクリプトを実行せずに nbformat v4 ノートブックを変換します。

```sh
modootoday-stubs . --academic=ipynb:notebooks/demo.ipynb --out=docs/notebooks --write
```

- Markdown セルは `$`・`$$` 数式ブロックを保ち、静的 MathML 互換のまま出力されます。
- コードセルはサニタイズ済みカーネル言語識別子（`[a-z0-9_+-]+`）付きのコードブロックになります。
- `stream` と `text/plain` 出力は ANSI エスケープを除去し、バイト上限をかけた `text` コードブロックになります。
- 生の `text/html`、`application/javascript`、`<script>` 出力は完全に除去されます。
- 埋め込みの `image/png`・`image/jpeg` 出力は、サイズ上限と `--out` パス制限を満たす場合のみローカルファイルに保存されます。

## 3. JSONResume 変換

標準 JSONResume v1.0.0 ファイルを、サニタイズ済みの `layout: resume` Markdown ページへ変換します（外部 gem 不要、シンボリックリンク拒否、2 MiB 上限）。

```sh
modootoday-stubs . --resume=resume.json
modootoday-stubs . --resume=resume.json --out=cv --write
modootoday-stubs . --academic=resume:resume.json --check
```

`basics`・`work`・`education`・`skills` は `resume` の front matter（`display_name`、`experience`、`education`、`skills`、`links`）へ対応付けられ、`projects`・`publications`・`awards`・`certificates`・`volunteer`・`languages`・`interests`・`references` は生 HTML・制御文字・Liquid 区切りを除去した安全な Markdown として出力されます。

詳細は [数式と図](../figures/math-diagrams.ja.md)と [印刷と PDF の移行](../print-migration.ja.md) を参照してください。
