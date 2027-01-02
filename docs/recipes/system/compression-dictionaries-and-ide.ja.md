---
lang: ja
permalink: /ja/recipes/system/compression-dictionaries-and-ide/
source_rev: sha256:861bf55b1d8b
translation_of: true
nav_order: 140
title: 圧縮辞書と IDE スキーマ
description: RFC 9842 圧縮辞書ヘッダーを設定し、A2A v1.0 の JCS 署名をオフライン検証して、VS Code の YAML スキーマを非破壊で生成する手順です。
last_modified_at: 2027-01-02T06:11:34+00:00
---
# 圧縮辞書と IDE スキーマ

`v2.16.0` では、クラシック GitHub Pages の出力を変更せずに、再訪問時のエッジ転送削減・A2A v1.0 オフライン署名検証・エディター補完向けの任意機能 3 種を追加します。

## 1. エッジの RFC 9842 `Use-As-Dictionary`

`script/edge/dictionary.mjs` は、`script/edge/headers.mjs` または各エッジアダプター経由で RFC 9842 準拠の `Use-As-Dictionary` 応答ヘッダーをシリアライズします。

```js
import { applyEdgeHeaders } from "./script/edge/headers.mjs";

const response = applyEdgeHeaders(upstreamResponse, {
  useAsDictionary: {
    match: "/docs/*",
    id: "docs-v216",
    ttl: 86400,
    type: "raw",
  },
});
```

文字列のみ（例: `useAsDictionary: "/assets/*"`）を渡すか、`script/edge/worker-markdown.mjs` で `env.USE_AS_DICTIONARY`（文字列または JSON オブジェクト）を設定できます。Deno（`script/edge/deno-markdown.mjs`）と Vercel（`script/edge/vercel-markdown.mjs`）は `options.useAsDictionary` を受け付けます。

厳格な検証により、次の入力は拒否されます。

- `/` で始まらない、または `//`、`\`、`..`、`%2e%2e`、不正な `%` エスケープ、復号後のパストラバーサル、引用符、制御文字、非 Latin-1 バイトを含む `match`
- 空文字、または引用符・バックスラッシュ・制御文字・非 Latin-1 を含む `id`
- 負数または整数以外の `ttl`
- 有効な Structured Field トークンではない `type`

未設定時は `Use-As-Dictionary` ヘッダーを出力しません。

## 2. オフライン A2A v1.0 RFC 8785 JCS/JWS 検証器

`modootoday-check` は `lib/modootoday/check/layouts/well_known/agent_card_jcs.rb` を用いて `layout: agent-card` 文書の `signatures[]` を検証します。

- 決定論的な RFC 8785 JSON 正規化（`AgentCardJCS.canonicalize`）: UTF-16BE コード単位のキー並べ替え、空白なし JSON 出力、重複キー拒否、ECMAScript 互換の浮動小数点形式。
- パディングなし base64url の `protected` ヘッダーを復号し、非対称アルゴリズム（`EdDSA`、`ES256`、`ES384`、`RS256`、`PS256`）のみを許可します。
- `alg: "none"`、対称 `HS*` アルゴリズム、欠落した `alg`、秘密鍵メンバー（`d`、`p`、`q`、`dp`、`dq`、`qi`、`oth`、`k`）、`protected`/`header` 内の PEM 秘密鍵ブロックを即座に拒否します。

## 3. VS Code スキーマ設定（`modootoday-stubs --ide`）

`.vscode/settings.json` の `yaml.schemas` マッピングを非破壊で生成または検証します。

```sh
bundle exec modootoday-stubs . --ide --write
bundle exec modootoday-stubs . --ide --check
```

`--json` と `--quiet` にも対応します。既存の VS Code 設定を保持したまま次をマージします。

- `_config.yml` -> `config.schema.json`
- `**/*.md`（`_site`、`vendor`、`node_modules` を除外） -> `frontmatter.schema.json`

URI はローカル `./schemas/*`、親ディレクトリーに `.git` がある場合の `../schemas/*`、GitHub raw スキーマ URL の順で解決し、ルートおよび `.vscode/settings.json` のシンボリックリンクを拒否します。

## 4. ビルド後の縮小と事前圧縮（`2.20.0`）

Track B 配信や静的 CDN 向けに、シンボリックリンクとパストラバーサルを拒否する依存ゼロの Node スクリプト 2 種を提供します。

```sh
node script/assets/minify-site.mjs --site _site --json
node script/assets/precompress.mjs --site _site --json
```

`minify-site.mjs` は `<pre>`・`<code>`・`<textarea>`・`<script>`・`<style>`・`<title>`・`<text>`・`<tspan>` を保護しつつ HTML・SVG・JS を縮小します。`precompress.mjs` は元ファイルより小さい場合のみ決定論的な `.br`（Brotli q11）と `.gz`（Gzip L9、mtime 0、OS=3）サイドカーを生成します。ネイティブ CLI も `build --minify-html` と `serve` の `.br`/`.gz` 配信（`Vary: Accept-Encoding`）に対応します。

## 5. ローカルスタジオ診断（`serve --studio`、`2.25.0`）

ネイティブループバックサーバーに `--studio` を指定すると、プレビューと並んでリアルタイム診断・SARIF 2.1.0 エンドポイントを利用できます。

```sh
jekyll-modootoday serve --source . --dest _site --host 127.0.0.1 --port 4000 --studio
```

エンドポイントはループバック（`127.0.0.1`・`::1`）のみにバインドし、非ループバックの `Host`・`Origin` ヘッダーを `403` で拒否し、`GET`/`HEAD` のみを許可します。`--studio` 未指定時は `/__mt_studio/*` が `404` を返します。

- `/__mt_studio/` — 厳格な CSP を適用した診断ダッシュボード（インライン JS/CSS なし）
- `/__mt_studio/diagnostics.json` — サイト監査結果と 1 始まりの行番号付き `md-components v1` ソース診断
- `/__mt_studio/diagnostics.sarif` — エディター連携用の SARIF 2.1.0 レポート
- `/__mt_studio/events` — 再ビルドごとに更新される SSE ストリーム

関連ページ: [AI エージェントガイド](../../guides/agents.ja.md)、[CLI リファレンス](../../reference/cli.ja.md)、[公開 API](../../reference/api.ja.md)。
