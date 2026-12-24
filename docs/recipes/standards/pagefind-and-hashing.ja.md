---
lang: ja
permalink: /ja/recipes/standards/pagefind-and-hashing/
source_rev: sha256:ec4193d352d6
translation_of: true
nav_order: 50
title: Pagefind とアセットハッシュ
description: 大規模な Track B サイトで任意の Pagefind 検索を有効にし、コロケーション配置のコンポーネントと CSS ハッシュを運用する手順です。
last_modified_at: 2026-12-24T09:42:18+00:00
---
# Pagefind とアセットハッシュ

組み込みの Search v2 はプラグインなしでクラシックな GitHub Pages（Track A）と GitHub Pages Actions（Track B）の両方で動作します。Track B Actions でビルドする大規模サイトでは、既定を変えずに Pagefind インデックスを選べます。

## 1. Track B で Pagefind を有効化する

`_config.yml` の `modootoday.search` に `engine: pagefind` を指定します。

```yaml
modootoday:
  search:
    engine: pagefind   # 既定: builtin
```

- **Track B（`actions`、テーマ `>= 2.2.0`）**: スターターワークフローが `_site` のビルド後に Pagefind インデックス作成ステップを自動追加します。
- **Track A（`remote_theme`）**: Actions ビルドなしで `engine: pagefind` を指定すると `modootoday-check` が警告します。クラシックな GitHub Pages では `builtin` を使ってください。
- 遅延アダプター（`assets/js/modootoday/chrome/search/pagefind.js`、`data-engine="pagefind"` と任意の `data-pagefind-path` で有効）は `builtin` 時に 0 バイト・通信ゼロで、厳格な CSP と Trusted Types（`textContent` のみ）を守ります。

## 2. ES モジュールと CSS のハッシュ化

ES モジュールと配布 CSS スタイルシートの両方にファイルごとの SHA-256 12桁ハッシュを付けます。

```yaml
modootoday:
  asset_version: hash
```

両方のマニフェストを生成・検証します。

```sh
node script/assets/esm-manifest.mjs --write
node script/assets/esm-manifest.mjs --check
node script/assets/css-manifest.mjs --write
node script/assets/css-manifest.mjs --check
```

`css-manifest.mjs` は `_data/css_manifest.json` と gem に同梱される純粋 Liquid 参照ファイル `_includes/modootoday/assets/css-hashes.html` を出力し、`url.html` が Track A・B の両方で読み込みます。

## 3. 第 2 波コロケーションコンポーネント

追加の純粋コンテンツコンポーネントは `src/components/content/` 以下に置かれ、実行時の `_sass/modootoday/components/content/` と `_includes/modootoday/components/content/` へ決定論的に投影されます。

```sh
ruby script/components/components-build --write
ruby script/components/components-build --check
```

詳細は [検索](../search.ja.md)と [パフォーマンス](../../guides/performance.ja.md) を参照してください。
