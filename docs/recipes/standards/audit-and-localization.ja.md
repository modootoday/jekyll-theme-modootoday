---
lang: ja
permalink: /ja/recipes/standards/audit-and-localization/
source_rev: sha256:c367663c1a80
translation_of: true
nav_order: 80
title: 監査レポートと翻訳ラグ追跡
description: 決定論的な AEO 監査レポート生成、SSRF 保護付きの任意の外部 HTTP リンク検査、BYOK・Sveltia 連携の翻訳ラグ出力手順です。
last_modified_at: 2026-12-24T14:52:46+00:00
---
# 監査レポートと翻訳ラグ追跡

`modootoday-check` と `modootoday-stubs` は、外部依存ゼロ・既定で外部通信ゼロのまま機械可読な監査レポートと翻訳ラグ追跡を提供します。

## 1. 統合 AEO 監査レポート

Schema.org、`llms.txt` と Markdown 版、Static Agent Marketplace（`0.1.0`/`0.2.0`）、Trusted Types/CSP 対応状況、リンク検査結果、エラー・警告件数を決定論的に要約します。

```sh
modootoday-check . _site --report=json
modootoday-check . _site --report=md
```

タイムスタンプやホスト固有パスを含めないため、CI で再現可能です。`--report` を省略すると既定のテキスト出力と終了コード（`--strict` を含む）はそのまま維持されます。

## 2. 任意の外部 HTTP リンク検査

`--links` は既定で完全にオフラインで動作します。外部の `http://`・`https://` リンクを検証するときだけ `--external` を明示してください。

```sh
modootoday-check . _site --links --external
```

`lib/modootoday/check/report/links.rb` の安全機能:

- 標準ライブラリ `Net::HTTP`（`HEAD` リクエスト、`405`/`501` 時は制限付き `GET` フォールバック）、`5秒` 接続・読み取りタイムアウト、URL 重複排除（上限 `100` 件）、リダイレクト最大ホップ数（`3`）制限。
- 初回リクエストおよび全リダイレクト先で DNS を解決し、ループバック、リンクローカル、RFC 1918 プライベート IPv4、IPv6 ループバック・リンクローカル・ユニークローカル、マルチキャスト、クラウドメタデータ（`169.254.169.254`）を遮断する必須 SSRF ガード。
- `http://`/`https://` 以外のスキーム（`file://`、`javascript:`、`data:`）、埋め込み認証情報、制御文字を拒否します。

## 3. BYOK・Sveltia 連携の翻訳ラグ CLI

設定済み言語ごとに欠落翻訳、`source_rev` 未設定、古い `source_rev` 項目を出力します。

```sh
modootoday-stubs . --translation-lag
modootoday-stubs . --translation-lag --json
```

JSON 出力を独自の BYOK 翻訳スクリプトや Sveltia CMS 編集キューへ渡すことで、テーマコアに有料 LLM キーやサービスを同梱せずに古い翻訳を運用できます。

詳細は [CLI リファレンス](../../reference/cli.ja.md)、[Sveltia CMS セットアップ](sveltia-cms.ja.md)、[サイトを翻訳する](../../guides/translate-site.ja.md) を参照してください。
