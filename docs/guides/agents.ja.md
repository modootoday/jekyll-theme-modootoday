---
lang: ja
permalink: /ja/guides/agents/
translation_of: true
source_rev: sha256:c18da065026e
nav_order: 60
title: AI エージェント
description: ページごとの Markdown 版、URL エイリアス、llms.txt、llms-full.txt を公開し、AI エージェントがサイトを書いたとおりに読めるようにします。
sections:
  - twins
  - aliases
  - llms
  - marketplace
  - edge
last_modified_at: 2026-12-30T22:24:03+00:00
---
# AI エージェント

すべてのページは 2 回公開されます。人のための HTML と、エージェントのための元の Markdown です。

## Markdown 版

`guide.md` ページは `/guide/index.md` でも本文とバイト単位で同一のまま配信されます。

- `[Setup](setup.md)` や `[Limits](../limits/)` のような相対リンクは、リンク先の Markdown 版 URL（なければページ・ファイル URL）に書き換えられます。
- `_data/charts/` を使う `c: chart` セクションはデータ表を Markdown として末尾に添えます。
- `summary:` と `sources:` は引用の 1 行目と出典リストを加え、`translation_of` は翻訳注記の `> [!NOTE]` アラートを入れます。

Markdown 版を公開する方法を 3 つから選んでください。切り替えても本文は変わりません。

- **スタブファイル** (既定、クラシックな GitHub Pages): ページごとに小さな `<page>.md.txt` を一つ。下で説明します。
- **プラグイン** (Jekyll 4 または GitHub Actions): `plugins: [jekyll-theme-modootoday]` がスタブなしで Markdown 版と `llms.txt` を作ります。
- **ソースモード** (クラシックな GitHub Pages、スタブなし): front matter のないページで `modootoday.twins: source` を使います。クラシックな GitHub Pages は生のコピーをソースと同一のまま `text/markdown; charset=utf-8` として配信します。制限は [Markdown ルール](../reference/rules.ja.md)の 5a 節にあります。

Jekyll 4 ではテーマのプラグインが Markdown 版を自動で作ります。

```yaml
plugins: [jekyll-theme-modootoday]
```

クラシックな GitHub Pages ビルドはプラグインを実行できないので、代わりに各ページの隣にスタブを置きます。

```yaml
# guide.md.txt
---
layout: twin
twin_of: guide.md
permalink: /guide/index.md
---
```

`twin_of` はスタブファイルからの相対パスです（`include_relative` で読み込みます）。スタブはページと同じフォルダーに置くか、`../` のパスを使ってください。サイトのソースの外や `_` フォルダーは指せません。

```yaml
# guides/install.md の隣のスタブ guides/install.md.txt
twin_of: install.md          # 正しい: スタブからの相対パス
twin_of: guides/install.md   # 誤り: サイトのルートからのパスは "Could not locate the included file" のエラーになります
```

各 HTML ページは `rel="alternate" type="text/markdown"` で Markdown 版にリンクします。

スタブは `modootoday-stubs` が書きます。`--write` を付けなければ、作成、更新、削除するファイルを表示するだけです。CI では、スタブがない、内容が古い、ページを消した後に残っている、のいずれかで `--check` が失敗します。

```sh
modootoday-stubs . --twins           # list missing, stale and orphan stubs
modootoday-stubs . --twins --write   # write them
modootoday-stubs . --twins --check   # CI: exit 1 when anything would change
```

### AI で開くリンク

`modootoday.page_actions: {open_in: [claude, chatgpt, perplexity, gemini, grok]}` を設定すると、ページ操作メニューに各ページの絶対 Markdown 版 URL を指す静的・JS なしのリンク（`rel="noopener noreferrer" target="_blank"`）が追加されます。既定値はオフです（**2.17** で `gemini`・`grok` を追加）。

## URL エイリアス

エージェントによっては `/guide/` ではなく `/guide.md` や `/guide.html` を求めます。使うエイリアスを `_config.yml` で宣言します。

```yaml
modootoday:
  aliases: {md: true, html: true}
```

次に `modootoday-stubs . --aliases --write` が、URL がディレクトリのページごとに最大 2 つのスタブを作ります（ホームページにはありません）。

- `guide.flat.md.txt` は同じ Markdown 版を `/guide.md` でも同じバイトで配信します。
- `guide.html.md.txt` は `redirect` レイアウトを使います。`/guide.html` は meta refresh で `/guide/` に移動させ、`/guide/` を canonical とし、`noindex` なので検索エンジンに残る URL は 1 つです。プラグインもスクリプトも不要なので、クラシックな GitHub Pages や厳格な CSP でも動きます。

`modootoday-check . _site --aliases` は、すべてのエイリアスがビルドにあり、そのページを指しているかを確認します。2 つのページが同じエイリアスを使う場合や、エイリアスが別のファイルのパスと重なる場合はエラーです。front matter のないページがすでに `/guide.md` で配信される `twins: source` とは、`.md` エイリアスを併用できません。

## llms.txt

`/llms.txt` は [llmstxt.org](https://llmstxt.org) に従ってある言語のすべてのページを一覧にし、ビルドに Markdown 版があればその URL を、なければ HTML の URL をリンクします。`/llms-full.txt` はサイトのタイトルと概要から始まり、`Source:` 区切りとともに各ページ本文、書き換えたリンク、グラフのデータ表をつなげます。プラグインが両方を追加します。従来の GitHub Pages では、サイトのルートに front matter だけを書いた 2 つのファイル `llms.txt` と `llms-full.txt` から作ります。

記事と `output: true` のコレクション文書も同じ言語・フォルダー条件でページの後に並び、`collections_dir` も反映されます。プラグインを使えばこれらにも Markdown 版が作られ、従来の GitHub Pages では HTML ページにリンクします。

```yaml
# llms.txt（llms-full.txt は layout: llms-full にして同じように）
---
layout: llms
---
```

ページのあるほかの言語ごとに、その言語のフォルダーに同じ 2 つのファイルを置き、`lang:` を書きます。たとえば `ko/llms.txt` には `layout: llms` と `lang: ko` を書きます。`modootoday-check --twins` は足りないファイルを知らせ、`llms.txt` 内のサイト内リンクが実在するかも確認します。

メニューファイルに沿って `llms.txt` をグループ化し、`llms-full.txt` の順序もそろえ、機械可読な追加リンクを `## Optional` に置くには `modootoday.llms` を設定します。

```yaml
modootoday:
  llms:
    group_by: nav
    shards:
      - title: Guides (Markdown)
        url: /llms-guides.txt
        description: Setup, configuration, and agent guides.
    optional:
      - title: Full site Markdown
        url: /llms-full.txt
        description: Every page in one file.
```

コーディングエージェントの単一 fetch 制限内に収めるには、`section: /guides/` と `permalink: /llms-guides.txt` を持った `layout: llms-full` のスタブを追加します。`/llms.txt` がこれを `## Sections` に自動で並べます。

HTML ページは `/llms.txt` を `rel="describedby"` で、Markdown 版を `rel="alternate" type="text/markdown"` でリンクします。`llms.txt` は検索ランキング要因ではなくエージェント向けの規約であり、`/.well-known/llms.txt` は作成しません（RFC 8615 / SAM 5.1）。

このサイトで試せます: [llms.txt](../generated/ja/llms.txt) と [llms-full.txt](../generated/ja/llms-full.txt)。自分のサイトでの確かめ方は[インストール > ビルドを確認する](install.ja.md)にあります。

## Static Agent Marketplace

`modootoday-marketplace` は、静的な Jekyll サイトから [static-agent-marketplace.org](https://static-agent-marketplace.org/spec/draft/) `0.1.0-draft` 準拠の AI エージェント用プラグインとスキルを配信します。Jekyll の前に実行するため、従来の GitHub Pages と GitHub Actions でバイト単位で同じ出力になります。

```yaml
# _config.yml
include: [.well-known, .claude-plugin, .agent-marketplace]
modootoday:
  marketplace:
    source: skills           # または marketplace
    input: _marketplace      # SKILL.md を Jekyll の処理から外す
    version: "1.0.0"
    license: MIT
    marketplace:
      name: example-skills
      owner: {name: Example Publisher}
```

Jekyll が `SKILL.md` の front matter を処理しないよう、元の `skills/` やプラグインは `_marketplace` の下に置くか `exclude:` に追加し、`.nojekyll` は置かないでください。

GitHub Actions では `actions/upload-pages-artifact` に `include-hidden-files: true` を設定します。固定のエントリーポイントはルートドメイン（`baseurl: ""`）が必要で、`base` の既定値は `/.agent-marketplace/` です。

```sh
bundle exec modootoday-marketplace . --write
bundle exec jekyll build
bundle exec modootoday-check . _site --byte-exact=.well-known,.claude-plugin,.agent-marketplace
```

生成されたファイルと `agent-marketplace.lock.json`（不変パスのダイジェスト固定）を一緒にコミットします。

`_data/agent_marketplace.json` は `<link rel="alternate">` 発見リンク、`llms.txt` の `## Agent marketplace`、`SoftwareApplication` JSON-LD で使われます。

`modootoday.records` で `data: agent_marketplace` を指定するとプラグイン・スキルページを生成できます（[生成ページ](../recipes/generated-pages.ja.md)）。CI では `modootoday-marketplace . --check` で差分を検出してください。レガシーなフォールバック（`/.well-known/skills/`、`/.well-known/agent.json`、`/.well-known/mcp*`、`/.well-known/llms.txt`）は出しません。

## エッジのコンテンツネゴシエーション

従来の GitHub Pages はカスタム応答ヘッダーなしで静的ファイルを配信します。Cloudflare Workers などのリバースプロキシやエッジ関数を前段に置くと、`Accept: text/markdown` ネゴシエーションと RFC 8288 の `Link`・`Speculation-Rules` ヘッダーを付与できます。

```js
export default {
  async fetch(request) {
    const url = new URL(request.url);
    const accept = request.headers.get("Accept") || "";
    const wantsMd = accept.includes("text/markdown") && url.pathname.endsWith("/");
    const target = wantsMd ? new URL(`${url.pathname}index.md`, url) : url;
    const res = await fetch(target, request);
    const headers = new Headers(res.headers);
    headers.append("Vary", "Accept");
    if (wantsMd && res.ok) {
      headers.set("Content-Type", "text/markdown; charset=utf-8");
    } else if ((headers.get("Content-Type") || "").includes("text/html")) {
      headers.append("Link", `<${url.pathname}index.md>; rel="alternate"; type="text/markdown"`);
      headers.append("Link", '</llms.txt>; rel="describedby"; type="text/plain"');
      headers.set("Speculation-Rules", '"/speculation-rules.json"');
    }
    return new Response(res.body, { status: res.status, headers });
  },
};
```

RFC 9116 の脆弱性報告メタデータは、`include: [.well-known]` のうえで `.well-known/security.txt` スタブ（`layout: security-txt`、`contact: https://example.com/security-contact`、ISO 8601 の `expires:`）を追加してください。W3C TDMRep（`/.well-known/tdmrep.json`）は `layout: tdmrep` スタブ（`include: [.well-known]`）で公開できます。

### Well-known 発見文書

すべての `.well-known/` スタブは `_config.yml` に `include: [.well-known]` が必要です。`actions/upload-pages-artifact@` に `include-hidden-files: true` がない場合、`modootoday-check` が警告します。

| レイアウト | 出力先 | 用途 |
| --- | --- | --- |
| `rsl` | `rsl.xml` | RSL 1.0 ライセンス（`permits:`/`prohibits:`、`payment:`、`copyright:`、`terms:`）。`layout: robots` が自動検出 |
| `mcp-card` | `.well-known/mcp.json` / `mcp/server-card.json` | MCP 発見文書。既定はフラット JSON、`format: sep-1649` で入れ子 SEP-1649 v1 |
| `api-catalog` | `/.well-known/api-catalog` | `anchor:` と `apis:` による RFC 9727 `application/linkset+json` カタログ |
| `agent-card` | `/.well-known/agent-card.json` | A2A エージェントカード（`agent_name:`、`url:`、`protocolVersion:`、`supportedInterfaces`、JWS `signatures`） |
| `bot-auth` | `/.well-known/http-message-signatures-directory` | RFC 9421 公開鍵専用 JWKS（`OKP`/`EC`/`RSA`）。秘密鍵メンバーを即座に拒否 |
| `security-txt` | `/.well-known/security.txt` | RFC 9116 脆弱性報告連絡先と ISO 8601 `expires:` |
| `tdmrep` | `/.well-known/tdmrep.json` | W3C TDMRep 権利留保メタデータ |

### MCP サーバーカードと A2A 検証

`layout: mcp-card` で `format: sep-1649` を指定すると、入れ子型の SEP-1649 v1 形式（`$schema`、`name`、`description`、`version`、`transport: {type, endpoint}`、任意 `authentication`、真偽値 `capabilities`、`documentationUrl`）を出力します。

`modootoday-check` は両形式を検証し（認証情報・制御文字なしの `https://` または `/...` URL）、`sep-1649` では `$schema`・`name`・`transport.endpoint` が必須です。

`layout: agent-card` では Jekyll が `page.name` を上書きするため `agent_name:`（または `title:`）を使います。任意の `supportedInterfaces` と RFC 7515/8785 JWS `signatures` は `jsonify` で安全に直列化されます。

- **JCS/JWS 検証（2.16）**: UTF-16BE 正規化、base64url 保護ヘッダー、非対称アルゴリズム（`EdDSA`、`ES256`、`ES384`、`RS256`、`PS256`）を強制し、`none`・`HS*`・秘密 JWK フィールド・PEM 秘密鍵を拒否します。
- **オフライン OpenSSL 検証（2.17）**: `EdDSA`・`ES256`・`ES384`・`RS256`・`PS256` 署名を `protected["jwk"]` または `kid` 一致の同一サイト `bot-auth` JWKS で検証します。

### エッジヘッダーと圧縮辞書

- **Content-Signal とスキルスタブ**: `layout: robots` は `content_signal: {ai_train, search, ai_input}`（`yes`/`no`）に対応します。`modootoday-stubs SRC --agent-skill --write` は `sha256:` ダイジェストを検証する `.well-known/agent-skills/index.json` と `SKILL.md` スタブを生成します。
- **トークン予算**: `modootoday-check --llms-budget[=TOKENS]`（既定 `100000`）でビルド済み `llms*.txt` の UTF-8 トークン見積もりを確認できます。
- **宣言型ヘッダー（`script/edge/headers.mjs`）**: Cloudflare・Deno・Vercel アダプターに `Content-Usage`、`Content-Signal`、`Speculation-Rules`、`Use-As-Dictionary`、RFC 8288 `Link` を付与し、CRLF・制御文字・安全でない href を拒否します。
- **RFC 9842 圧縮辞書（2.16）**: 任意の `useAsDictionary` 文字列または `{ match, id, ttl, type }` で `match`・`id`・`ttl`・`type` を厳格に検証します（[圧縮辞書と IDE スキーマ](../recipes/system/compression-dictionaries-and-ide.ja.md)）。

### MCP Apps・Origin 検証・HTTP キャッシュ

`/mcp-apps.json` または `/_data/mcp_apps.json` の静的マニフェスト（最大 100 件）から、`script/mcp/lib/apps.mjs` が検証済み `ui://` リソースと `_meta.ui.resourceUri` ツールリンクを公開します。

| レイヤー | バージョン | 動作 |
| --- | --- | --- |
| `apps.mjs` | **2.16** | `mimeType` 許可リスト（`text/html`、`text/plain`、`application/json`、`image/svg+xml`）を適用。HTML リソースに読み取り専用 `_meta.ui.csp` を付与 |
| `origin.mjs` | **2.17** | 厳格な DNS リバインディング `Origin` 検証（ワイルドカード・ユーザー情報拒否）。未対応 `MCP-Protocol-Version`（`400`）拒否。`MCP-Session-Id` 検証 |
| `cache.mjs` | **2.18** | `protocolVersion >= "2026-07-28"` のキャッシュ可能応答に `_meta: {ttlMs: 300000, cacheScope: "public"}` を付与（`2025-03-26` は変更なし） |
| `http.mjs` | **2.18** | 弱い `ETag`、`Cache-Control: public, max-age=300`、`Vary: Origin, MCP-Protocol-Version`、`If-None-Match` 一致時の空 `304 Not Modified` |

詳しくは [Web Bot Auth と MCP Apps](../recipes/system/bot-auth-and-mcp-apps.ja.md) を参照してください。
