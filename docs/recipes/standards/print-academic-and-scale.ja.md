---
lang: ja
permalink: /ja/recipes/standards/print-academic-and-scale/
source_rev: sha256:c2815b3ce12a
translation_of: true
nav_order: 110
title: 印刷・学術変換・規模ベンチマーク
description: 製本余白と 2 段組み論文、標準ライブラリ SVG QR コード、Marimo ノートブック、APA/IEEE 引用、1,000 ページ規模計測の手順です。
last_modified_at: 2026-12-26T08:41:38+00:00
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
| Tier 1 (Track A) | 1–500 ページ | 純粋 Liquid + Kramdown + Ruby Sass 3.7（`modootoday-stubs --precompute` で `_data/build_index.json` を任意利用） |
| Tier 2 (Track B ハイブリッド) | 500–5,000 ページ | `JekyllThemeModootoday::Build::*`（`IndexGenerator`、`baseurl` 対応 `NavCache`、`DiffCache`、全 `page.output` `OutputCache`、`MarkdownBridge`、ファイル分割 `modootoday-check --jobs=N`） |
| Tier 3 (ネイティブストリーミング) | 5,000–100,000+ ページ | `jekyll-modootoday build [--flat-urls]` CLI または `jekyll_modootoday_build_site`（`Fiddle` `.so`）、`SafeRoot` ディレクトリーキャッシュ + 直接 `write_all`、`rayon::join` 2,048 ページチャンク、並列 `scan.rs`、`global_digest` スキップ、分割 `sitemapindex`（`<= 50,000` URL/ファイル）、`fallback_paths` ハイブリッド退避 |

任意の 8 クレート 4 層非循環 Rust ワークスペース（`crates/Cargo.toml`、`publish = false`、gem 除外）:

- **L0**: `jekyll-modootoday-core`（`u32` 文字列インターナー、JSON エンベロープ、`SafeRoot` ディレクトリーキャッシュ・パス隔離、SHA-256）。
- **L1**: `jekyll-modootoday-markdown`（`pulldown-cmark` GFM + Kramdown 互換）、`jekyll-modootoday-index`（`u32` アリーナ、並列 `scan.rs`、`_data/build_index.json` v1）、`jekyll-modootoday-audit`（`--baseurl=PREFIX` 対応ストリーミング並列監査）、Wave-2 `jekyll-modootoday-transform`（`#![forbid(unsafe_code)]`、`_includes/modootoday/markdown/components.html` のアラート・バッジ・kbd・図変換）。
- **L2**: `jekyll-modootoday-render`（直接 `write_all` + `rayon::join` ストリーミング HTML・Markdown 版出力、`global_digest` スキップ対応差分キャッシュ、任意 `flat_urls`、分割 `sitemapindex`/`llms-<section>.txt`）。
- **L3**: `jekyll-modootoday-ffi`（`libjekyll_modootoday.{so,dylib}`、`ABI_VERSION = 1`、`jekyll_modootoday_transform_html` を含む 9 個の C-ABI シンボル、`unsafe` は `src/abi.rs` のみ）および `jekyll-modootoday-cli`（`jekyll-modootoday` バイナリ）。

トランスポート選択（`transport: auto | ffi | cli`）はインプロセス `Fiddle` FFI を優先し、CLI、純粋 Ruby の順にフォールバックします（`strict: true` を除く）。環境変数上書き: `JEKYLL_MODOOTODAY_LIB`、`JEKYLL_MODOOTODAY_BIN`、`JEKYLL_MODOOTODAY_TRANSPORT`、`JEKYLL_MODOOTODAY_REQUIRE_NATIVE`。

ページ単位の差分キャッシュ（`.jekyll-cache/jekyll-theme-modootoday/v1/`）と Track B の全 `page.output` `OutputCache`（`.jekyll-cache/jekyll-theme-modootoday/v1/pages/`）は `mtime+size` 高速判定と SHA-256 検証を使い、全体集計レイアウト（`llms`、`llms-full`、`sitemap`、`search`、`search-chunks`、`feed`、`podcast-feed`、`changelog-feed`、`schemamap`、`schema-feed`、`directory`、`blog`、`news`）は常にスキップします。ベンチマーク（`150p`、`1,000p`、`5,000p`、実 `docs/` `405p`、`10k`/`50k`/`100k`）は `script/bench/scale.rb`（任意 `--flat-urls`、`--audit`）でコールド・ウォーム時間と最大 RSS を計測します。Wave-2 の `100,000p` Tier-3（`Fiddle .so`）実測値は、pretty URL でコールド `112.599s`・5 ページウォーム `3.041s`・最大 RSS `442.5 MiB`、`--flat-urls` でコールド `31.226s`（`3,202.4 p/s`）・ウォーム `2.778s`・最大 RSS `443.9 MiB` です（`10k --flat-urls` はコールド `0.955s`、`audit` `0.224s`、エラー・警告 0）。実 `docs/`（`405p`）では 3 ページ編集時に `OutputCache` が `321/324`（`99.1%`）ヒットし `27.079s`（基準 `66.473s`）、`build-ruby` は `51.000s`、`modootoday-check --jobs=4` は `6.331s`（`1.52x`）、ネイティブ `audit --baseurl` は `0.438s`（エラー 0・警告 0）でした。単一の `docs/` にフラットファイル `200,000` 個を置くと ext4 ディレクトリー走査で `audit` が `105.62s` かかるため、超大規模フラット構成ではサブディレクトリー分割を推奨します。Wave-3 では `TransformBridge`（`MarkdownBridge` からの `jekyll_modootoday_transform_html` 呼び出しと厳密 SHA フォールバック、`docs/` `405` ページで `modootoday-check --twins` 通過）、投稿・コレクション `Jekyll::Document` 対応 `OutputCache`（ガイド 2 件 + 投稿 1 件編集時に `331/334` ヒット、`25.080s`、HTML/JSON diff 0 件）、Rust `BuildConfig.baseurl`（`10k --flat-urls --baseurl=/sub` ビルド `1.745s`、監査 `0.504s`、エラー・警告 0）、3 ターゲット（`linux-x86_64`、`linux-arm64`、`macos-arm64`）の Sigstore 証明付きリリースアーカイブを完了しました。`2.7.0` では純粋安全 Rouge 互換構文ハイライター（`crates/jekyll-modootoday-markdown/src/highlight/`）、ext4 単一ディレクトリーのボトルネックを解消する任意フラット URL 分割（`--shard-depth=1|2`、`sha256_hex(rel_path)` 接頭辞）、言語別 Search v2 シャード出力（`search.json` / `search-<lang>.json`、`--no-search`）、依存ゼロの `jekyll-modootoday watch`、`jekyll-modootoday-native`（`install`/`doctor`/`path`）、`script/dev/serve.rb --native`、並列 `push` テスト付き 4 ターゲットリリースマトリクス（`+ windows-x86_64`、証明済み資産 11 件）を追加します。`2.8.0` ではハイライターが 25 言語（`langs_extra.rs`: C、C++、Java、Kotlin、Swift、C#、PHP、TOML、GraphQL、Dockerfile、HCL/Terraform、Liquid、INI）へ拡張され、`build`/`watch`/`serve` に任意の `--theme-shell`（インラインスクリプト・スタイルなしの厳格 CSP HTML シェル、`modootoday.css`、`content/code.css`、ヘッダー・検索フック、`data-theme="light"`）が加わり、`jekyll-modootoday serve` が `/__mt_reload` SSE ライブリロード付きのループバック専用（`127.0.0.1`）HTTP プレビューサーバーを提供します。`2.10.0` では `build`/`watch`/`serve` に `--theme-root=DIR`・`--emit-feeds`・`--no-feeds` が加わり、Jekyll なしでの単独実行に対応しました（`theme_root/assets/` → `src_root/assets/` の増分コピー（サイト優先、シンボリックリンク・未変更ファイルをスキップ）、`--no-feeds` を指定しない `--theme-shell` 実行時の単独 `feed.xml`（Atom 1.0）・`feed.json`（JSON Feed 1.1）・`robots.txt`（`Sitemap:`、上限 50 件、ウォーム実行時 `global_digest` スキップ）自動出力）。`2.11.0` では事前コンパイル CSS バンドル（`script/assets/css-bundle.rb`、`--css-dir=DIR`）、`--site-url`、`--no-twins`、`--no-diff-cache`、`--emit-vectors`、ネイティブ `audit` の `--llms-budget`・`--freshness`・`--report=sarif` を追加しました。

詳細は [学術出版とノートブック](../media/academic-publishing.ja.md)と [印刷と PDF の移行](../print-migration.ja.md) を参照してください。
