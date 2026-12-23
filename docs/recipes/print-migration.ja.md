---
lang: ja
permalink: /ja/recipes/print-migration/
source_rev: sha256:34d8460848e9
translation_of: true
nav_order: 35
title: 印刷と PDF の移行
description: 複数ページの技術ガイドや教材をページ分割印刷モード、表キャプション、ヘッダー・フッター、決定論的な 2パス PDF ビルドへ移すための自己完結チェックリストです。
last_modified_at: 2026-12-23T21:05:01+00:00
---
# 印刷と PDF の移行

このチェックリストに従うと、Jekyll プラグインやインラインスクリプトなしで複数ページのガイドや教材をページ分割印刷拡張と決定論的 2パス PDF ビルドへ移行できます。合成リファレンスフィクスチャは `test/fixtures/sites/print-guide/` にあります。

## 1. `_config.yml` でページ分割印刷を有効化する

`modootoday:` の `print: true` をマップに置き換えます（既存の `print: true` サイトの出力は変わりません）。

```yaml
modootoday:
  print:
    size: A4                    # A4（既定）または Letter
    header: "ガイド版"          # 任意の 1行ヘッダー（表紙では非表示）
    footer: "発行ガイド"        # 任意の 1行フッター（表紙では非表示）
    pdf: true                   # >= 1.23.0 スターターワークフローの PDF ビルドを有効化
```

`header` と `footer` は制御文字・改行・`#{` を含まない 1行文字列にします。`modootoday-check` が値を検証し、CSS 出力用にエスケープします。

## 2. ページの front matter を移行する

印刷するガイドページに `print: workbook`（または `paper`）を指定します。

```yaml
print: workbook
edition: "第2版"                # 任意の 1行ワークブック表紙メタデータ
date: 2026-12-23                # 任意の表紙日付
authors:                        # 任意の著者メタデータ
  - "Example Author"
tables:                         # 任意のセマンティック表キャプション（本文の表順、1始まり）
  - {index: 1, caption: "設定オプション一覧"}
```

- `tables:` は本文 Markdown（`md-components v1`）を変えません。kramdown IAL や HTML ラッパーは不要です。各 `index` は描画される表の順番に一致する一意の正整数、`caption` は 1行文字列にします。
- 画面と印刷の両方で、23言語カタログの `print.table` ラベルと `mt-t` カウンターを使って `表 1.`、`表 2.` のように採番します。
- `edition`、`date`、`author`/`authors` は `print: workbook` ページの `.mt-hero` 表紙ブロック内のみに表示されます。

## 3. セクションと改ページの制御

本文の文章を変えずに、`sections:` メタデータと水平線で構成を制御します。

- スタイル指定（`workbook` / `paper`）ページでは `---` が強制改ページになります。
- `print: false` は印刷時にセクションを隠します（画面のみ）。
- `print: only` は印刷時のみセクションを表示します（HTML と Markdown 版に残るため機密情報は入れないでください）。
- `print: {break: none}` はセクション前の強制改ページを防ぎ、まとまりを保ちます。
- `print: {page: landscape}` は幅の広い参照表を横向きページに配置します。
- スタイル指定の印刷ページでは、`details`、アコーディオン、FAQ の回答が自動で展開されて印刷されます。

## 4. 2パス PDF ビルドの設定

サイトビルド後に依存ゼロのヘッドレス Chromium ジェネレーターを実行します。

```sh
node script/pdf/build-pdf.mjs \
  --site _site \
  --page /guide/ \
  --out dist/guide.pdf \
  --toc-json dist/guide-toc.json \
  --strict-csp \
  --check
```

- **パス 1**: `outline: true` でビルド済み HTML を印刷し、PDF しおりのページ番号を抽出します（`script/pdf/outline.mjs`）。
- **パス 2**: `textContent` のみを使って `[data-mt-pdf-toc]` 項目（`[data-mt-toc-target="<id>"] .mt-toc-page`）を埋め（厳格な CSP 安全、インラインスクリプト・Jekyll 再ビルドなし）、PDF を再生成します。
- **不一致ガード**: パス 1 とパス 2 の間でしおりのページ番号が 1件でもずれると終了コード `1` で停止し、古い目次番号の出力を防ぎます。
- **CJK フォント**: Actions ワークフローでは、`modootoday.languages`（またはページの `lang:`）に `ko`、`ja`、`zh-CN`、`zh-TW` が含まれる場合のみ `fonts-noto-cjk` をインストールします。
- テーマバージョン `>= 1.23.0` 向けのスターターワークフローは `modootoday.print.pdf: true` の場合のみ PDF ステップを含めます。

## 5. 検証チェックリスト

1. `modootoday-check SRC _site --twins` で `print`、`header`、`footer`、`edition`、`tables`、`sections[].print` のエラーが 0件であることを確認します。
2. 表紙メタデータが 1ページ目に表示され、ヘッダー・フッター・ページ番号が表紙に漏れないことを確認します。
3. 連番の表キャプションが表ヘッダーと同じページに残り、`landscape` ページでも動作することを確認します。
4. 厳格な CSP ヘッダー（`--strict-csp`）で違反が 0件であることを確認します。
5. `build-pdf.mjs --check` が終了コード `0` で終了し、パス 1 とパス 2 のしおりページが一致することを確認します。
6. 実際のガイドページへ適用する前に `test/fixtures/sites/print-guide/` フィクスチャで検証します。

## 対象外

カスタム `@page` 余白、塗り足し、トンボ、CMYK カラー出力、2段組 `paper` レイアウト、商業印刷ワークフロー、外部 PDF エンジン（`wkhtmltopdf`、`weasyprint`、LaTeX/Typst）は対象外です。サポートするキーとクラスの一覧は[設定](../guides/configuration.ja.md)と[公開 API](../reference/api.ja.md)を参照してください。
