---
lang: ja
permalink: /ja/recipes/system/maintenance-workflow/
source_rev: sha256:317351b944e1
translation_of: true
nav_order: 120
title: 短縮リンクとメンテナンスワークフロー
description: --shortlinks で決定論的な /s/<id>/ 静的リダイレクトスタブを生成し、画像寸法・更新日時・AAA 品質の差分を週次ワークフローで検査します。
last_modified_at: 2026-12-27T20:50:31+00:00
---
# 短縮リンクとメンテナンスワークフロー

`v2.14.0` では、恒久的な共有 URL 向けの決定論的 `/s/<id>/` 静的リダイレクトと、実行時サービスなしで静的サイトの差分を検出する任意の週次 GitHub Actions ワークフローテンプレートを追加します。

## 1. 決定論的な短縮リンク（`--shortlinks`）

Jekyll ビルド前に `modootoday-stubs` を実行すると、`s/<id>/index.html`（`layout: redirect`、`sitemap: false`、`search: false`、`twin: false`）スタブと `_data/shortlinks.yml` 参照テーブルを生成します。

```sh
modootoday-stubs . --shortlinks           # 作成・更新予定のプレビュー
modootoday-stubs . --shortlinks --write   # s/<id>/index.html と _data/shortlinks.yml を書き出す
modootoday-stubs . --shortlinks --check   # CI: スタブまたは _data/shortlinks.yml の差分で終了コード 1
```

- `--json` で機械可読な計画（`mode`、`kinds`、`changes`）を出力し、`--quiet` で `--check` の差分とエラーのみを表示できます。
- 公開される各 Markdown ページには、front matter の `short_id:`（`/^[a-z0-9][a-z0-9-]{1,31}$/`）または `SHA256(canonical_url)` の先頭 8 桁の 16 進数が割り当てられます。
- 重複・衝突した ID は終了コード `2`（`ConfigError`）、シンボリックリンクは終了コード `3`（`DataError`）で終了します。
- `published: false`、`sitemap: false`、`layout: redirect`・`error`・`twin` のページ、および `.well-known`・`_site`・`vendor`・`node_modules`・`.git` ディレクトリーはスキップされます。

`_data/shortlinks.yml` に `page.url` の項目があり、ページ操作メニューが有効な場合、「短縮リンクをコピー」ボタン（`page_actions.copy_short`）が表示されます。

```yaml
---
title: アップグレードガイド
short_id: upgrade
---
```

## 2. 週次メンテナンスワークフロー

`script/starters/templates/maintenance.yml.erb` を `.github/workflows/maintenance.yml` にコピー（Track A `remote_theme` または Track B gem ビルド向けにレンダリング）すると、毎週月曜日と手動 `workflow_dispatch` で読み取り専用の検査を実行します。

1. `modootoday-stubs . --image-dims --check` — 不足または古い `_data/image_dims.yml` 項目を検出します。
2. `modootoday-stubs . --last-modified --source-revs --check` — 古い `last_modified_at:` スタンプや `_data/source_revs.yml` ハッシュを検出します（`fetch-depth: 0` が必要）。
3. `modootoday-check . _site --aaa` — ビルド済みサイトを 6 柱の AAA スタータースコアカードで評価します。

Track A（`remote_theme`）では、`permissions: contents: read` のもとで一致する `modootoday-cli` リリースアーカイブを `SHA256SUMS` と `gh attestation verify` で検証して取得します。Track B（Bundler gem）では、`bundle exec jekyll build` のあとで同じ検査を実行します。

関連ページ: [CLI リファレンス](../../reference/cli.ja.md)、[設定ガイド](../../guides/configuration.ja.md)。
