---
lang: ja
permalink: /ja/recipes/standards/c2pa/
source_rev: sha256:e495c9231012
translation_of: true
nav_order: 20
title: C2PA コンテンツ資格情報
description: Ruby の依存関係を増やさず、外部 GitHub Actions ワークフローで静的メディアの C2PA コンテンツ資格情報を署名・検証する手順です。
last_modified_at: 2026-12-23T22:27:27+00:00
---
# C2PA コンテンツ資格情報

`jekyll-theme-modootoday` はクラシックな GitHub Pages サイトをプラグインなし・決定論的に保つため、バイナリの C2PA 署名や暗号検証を純粋な Liquid・Ruby 標準ライブラリビルドに含めません。画像や配布メディアは GitHub Actions の外部ステップで署名し、静的アセットとして配信してください。

## 1. 責務の境界

- **テーマの範囲**: 静的アセットパスの維持、コミット済みメディアの無改変配信、任意のサイドカーマニフェスト検証（`modootoday.marketplace.c2pa: {verify, manifest_dir}`、`*.c2pa` / `*.c2pa.json`）、front matter やキャプションでの来歴メタデータ記述。
- **テーマ外の範囲**: Jekyll ビルドへの秘密鍵の埋め込み、gem へのネイティブ C2PA バイナリ同梱、Liquid 内での画像変換。

## 2. 外部 Actions での署名ステップ

GitHub Actions のシークレットに保存した証明書・鍵を使い、任意の C2PA CLI（例: `c2patool`）を別ステップで実行します。

```yaml
- name: Sign release images with C2PA
  env:
    C2PA_CERT: ${{ secrets.C2PA_CERT_PEM }}
    C2PA_KEY: ${{ secrets.C2PA_PRIVATE_KEY }}
  run: |
    # Sign built copies inside _site/assets/images/ before deploy.
    # Never commit private keys or unsigned secrets into the repository.
    c2patool _site/assets/images/hero.jpg -m manifest.json -o _site/assets/images/hero.signed.jpg
    mv _site/assets/images/hero.signed.jpg _site/assets/images/hero.jpg
```

## 3. 検証とキャッシュ

1. 公開前に CLI で署名済みファイルを検証します（`c2patool _site/assets/images/hero.jpg`）。
2. CDN キャッシュで署名済みと未署名が混ざらないよう、ファイル名を決定論的に保つか `asset_version: build` を設定します。
3. レスポンシブ画像生成の後に署名し、生成された AVIF/WebP の各バリアントにもマニフェストを保持します。

詳細は [レスポンシブ画像と OG カード](../media/media-og.ja.md)と [設定](../../guides/configuration.ja.md) を参照してください。
