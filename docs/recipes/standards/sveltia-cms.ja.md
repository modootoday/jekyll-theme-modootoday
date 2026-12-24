---
lang: ja
permalink: /ja/recipes/standards/sveltia-cms/
source_rev: sha256:1db09c217325
translation_of: true
nav_order: 40
title: Sveltia CMS セットアップ
description: Jekyll のコレクション、言語、front matter 契約から決定論的な Sveltia CMS 静的設定と HTML 入口ページを生成します。
last_modified_at: 2026-12-24T13:55:26+00:00
---
# Sveltia CMS セットアップ

サーバーや必須 Ruby プラグインなしで、非技術者の編集者が使える静的ブラウザー編集 UI を構成できます。`modootoday-stubs` が `_config.yml` を読み、`admin/`（または `--out=DIR`）以下に決定論的な Sveltia CMS 設定を生成します。

## 1. 管理画面ファイルの生成

まずプレビューで確認し、書き込みや CI での差分チェックを行います。

```sh
modootoday-stubs . --cms=sveltia
modootoday-stubs . --cms=sveltia --write
modootoday-stubs . --cms=sveltia --check
```

`--out=DIR` で安全な相対パスへ出力先を変更できます（既定 `admin`）。null バイト、バックスラッシュ、先頭 `/`、`..` を含むパスは拒否します。

## 2. 生成内容

- `<out>/config.yml`: `site.github` メタデータがない場合に `repo: OWNER/REPO` と `branch: main` のプレースホルダーを使う `backend`、メディアフォルダー、`modootoday.languages` に応じた多言語 `i18n` 設定、`collections:` と `modootoday.records:` に合わせた `md-components v1` 安全なウィジェット定義を決定論的 YAML で出力します。
- `<out>/index.html`: バージョン固定の Sveltia CMS スクリプトを参照する最小の静的入口ページです。シークレット、OAuth クライアントシークレット、個人メール、内部リポジトリパスは出力しません。

## 3. ローカル編集バックエンドと `serve.rb`

GitHub へプッシュする前に、作業ツリー上で直接コンテンツを編集できます。

1. File System Access API に対応したブラウザーで `/<out>/` を開き、リポジトリーのルートフォルダーを選んで Sveltia のローカルバックエンドからコレクションを編集します。
2. 標準ライブラリ専用のローカル開発ラッパー（`script/dev/serve.rb`）で Jekyll 4 の差分ビルドと任意のマニフェスト・スタブ検査を実行します（既定はループバック `127.0.0.1`）。

```sh
ruby script/dev/serve.rb --dry-run
ruby script/dev/serve.rb --check-only
ruby script/dev/serve.rb --watch-checks
```

3. コミット前に `modootoday-check . _site` で編集内容を検証します。

## 4. サイトマップ、SRI、CSP の注意点

1. 編集ルートがインデックスされないよう、`<out>/` を `layout: sitemap` と `search.json` から除外してください。
2. 利用する CDN が固定ハッシュを提供する場合は、`integrity` と `crossorigin="anonymous"` を付与してください。
3. サードパーティの CMS スクリプトはテーマ既定の厳格な CSP より広い `script-src` / `connect-src` を要するため、緩和した CSP はサイト全体ではなく `/<out>/` のみに適用してください。

詳細は [CSP](../csp.ja.md)と [CLI リファレンス](../../reference/cli.ja.md) を参照してください。
