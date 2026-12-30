---
lang: ja
permalink: /ja/recipes/standards/print-academic-and-scale/
source_rev: sha256:fb83f82a0c16
translation_of: true
nav_order: 110
title: 印刷・学術変換・規模ベンチマーク
description: 製本余白と 2 段組み論文、標準ライブラリ SVG QR コード、Marimo ノートブック、APA/IEEE 引用、1,000 ページ規模計測の手順です。
last_modified_at: 2026-12-30T22:24:03+00:00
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
- `--csl=apa|ieee|chicago` で `_data/publications.yml` の引用を APA・IEEE・Chicago 形式で出力できます。
- `script/figures/` のインライン `$...$` 静的 MathML ヘルパーと組み合わせると JS なしで数式を表示できます。

## 3. 大規模ベンチマーク

リポジトリーにファイルを残さず、合成大規模サイトのビルド時間と RSS メモリを計測します。

```sh
ruby script/bench/scale.rb --pages=100
ruby script/bench/scale.rb --pages=1000
```

`_includes/modootoday/` の線形 `O(N)` Liquid 処理により、1,000 ページ規模の Track A・B ビルドも GitHub Pages の時間制限内に収まります。

## 4. デュアルトラックビルドエンジンとネイティブワークスペース

既定 `false` の `modootoday.build` を有効化すると、Track A のクラシックな GitHub Pages と純粋 Ruby gem を維持したまま 3 階層でスケールできます。

| 階層 | 対象規模 | 実行パス |
| --- | --- | --- |
| Tier 1 (Track A) | 1–500 ページ | 純粋 Liquid + Kramdown + Ruby Sass 3.7（`--precompute` で `_data/build_index.json` を任意利用） |
| Tier 2 (Track B ハイブリッド) | 500–5,000 ページ | Ruby `IndexGenerator`、`NavCache`、`DiffCache`、`OutputCache`、`modootoday-check --jobs=N` |
| Tier 3 (ネイティブストリーミング) | 5,000–100,000+ ページ | `jekyll-modootoday build` CLI または FFI `.so`（並列チャンク、差分キャッシュ、分割 `sitemapindex`） |

任意の 8 クレート 4 層非循環 Rust ワークスペース（`crates/Cargo.toml`、`publish = false`、gem 除外）:

- **L0**: `core`（`u32` 文字列インターナー、JSON エンベロープ、`SafeRoot` パス隔離、SHA-256）。
- **L1**: `markdown`（GFM + Kramdown 互換 + 25 言語ハイライター）、`index`（並列 `scan.rs`）、`audit`、`transform`（`unsafe` なしのアラート・バッジ・kbd・図変換）。
- **L2**: `render`（ストリーミング HTML・Markdown 版出力、差分キャッシュ、任意 `flat_urls` および分割 `sitemapindex`/`llms-<section>.txt`）。
- **L3**: `ffi`（`ABI_VERSION = 1`、C-ABI シンボル 9 個）および `cli`（`jekyll-modootoday` バイナリ）。

トランスポート選択（`transport: auto | ffi | cli`）はインプロセス `Fiddle` FFI を優先し、CLI、純粋 Ruby の順にフォールバックします（`strict: true` を除く）。

環境変数上書き: `JEKYLL_MODOOTODAY_LIB`、`JEKYLL_MODOOTODAY_BIN`、`JEKYLL_MODOOTODAY_TRANSPORT`、`JEKYLL_MODOOTODAY_REQUIRE_NATIVE`。

### キャッシュとベンチマーク

ページ単位の差分キャッシュ（`.jekyll-cache/jekyll-theme-modootoday/v1/`）と Track B の `OutputCache` は `mtime+size` 高速判定と SHA-256 検証を使います。

全体集計レイアウト（`llms`、`llms-full`、`sitemap`、`search`、`search-chunks`、`feed`、`podcast-feed`、`changelog-feed`、`schemamap`、`schema-feed`、`directory`、`blog`、`news`）は常に再生成します。

`script/bench/scale.rb`（任意 `--flat-urls`、`--audit`）でコールド時間、ウォーム編集時間、最大 RSS を計測します。

| シナリオ | モード | コールド | ウォーム | 最大 RSS / 備考 |
| --- | --- | --- | --- | --- |
| `100,000p` Tier 3 | Pretty URL | `112.599s` | `3.041s` | `442.5 MiB` RSS |
| `100,000p` Tier 3 | `--flat-urls` | `31.226s` | `2.778s` | `443.9 MiB` RSS (`3,202.4 p/s`) |
| `10,000p` Tier 3 | `--flat-urls` | `0.955s` | — | `audit` `0.224s` (0/0) |
| `10,000p` Tier 3 | `--flat-urls --baseurl=/sub` | `1.745s` | — | `audit` `0.504s` (0/0) |
| 実 `docs/` (`405p`) | `OutputCache`（3 ページ編集） | `66.473s` 基準 | `27.079s` | `321/324` (`99.1%`) ヒット |
| 実 `docs/` (`405p`) | 記事・ガイド編集 | — | `25.080s` | `331/334` ヒット、diff 0 件 |
| 実 `docs/` (`405p`) | `check --jobs=4` / `audit` | `6.331s` (`1.52x`) | — | `audit --baseurl` `0.438s` (0/0) |

単一ディレクトリーにフラットファイル `200,000` 個を置くと ext4 の `audit` 走査が遅くなります（`105.62s`）。超大規模フラット構成では `--shard-depth=1|2` を使ってください。

### リリース別のネイティブ CLI 機能

- **2.6**: `TransformBridge` ネイティブ HTML 変換（`docs/` `405` ページで `--twins` 通過）、記事・コレクション `OutputCache`、`BuildConfig.baseurl`、3 ターゲット Sigstore 証明アーカイブ。
- **2.7**: 純粋安全 Rouge 互換ハイライター、フラット URL 16 進分割（`--shard-depth=1|2`）、言語別 Search v2 シャード（`--no-search`）、`watch`、`jekyll-modootoday-native`、`serve.rb --native`、4 ターゲットリリース（`+ windows-x86_64`）。
- **2.8**: 25 言語ハイライト、インラインスクリプト・スタイルなしの厳格 CSP `--theme-shell`、`/__mt_reload` SSE ライブリロード付きループバック専用（`127.0.0.1`）`serve`。
- **2.10**: `--theme-root=DIR` による Jekyll なし単独ビルド、増分アセットコピー（サイト優先）、`feed.xml`/`feed.json`/`robots.txt` 自動出力（`--emit-feeds` / `--no-feeds`、上限 50 件）。
- **2.11**: 事前コンパイル CSS バンドル（`--css-dir=DIR`）、`--site-url`、`--no-twins`、`--no-diff-cache`、`--emit-vectors`、ネイティブ `audit` の `--llms-budget`・`--freshness`・`--report=sarif`。

詳細は [学術出版とノートブック](../media/academic-publishing.ja.md)と [印刷と PDF の移行](../print-migration.ja.md) を参照してください。
