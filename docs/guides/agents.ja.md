---
lang: ja
permalink: /ja/guides/agents/
translation_of: true
source_rev: sha256:badb897cc64e
nav_order: 60
title: AI エージェント
description: ページごとの Markdown 版、URL エイリアス、llms.txt、llms-full.txt を公開し、AI エージェントがサイトを書いたとおりに読めるようにします。
sections:
  - twins
  - aliases
  - llms
  - marketplace
  - edge
last_modified_at: 2026-12-30T11:02:57+00:00
---
# AI エージェント

すべてのページは 2 回公開されます。人のための HTML と、エージェントのための元の Markdown です。

## Markdown 版

`guide.md` というページは `/guide/index.md` でも配信され、本文とバイト単位で同一です。ただし `[Setup](setup.md)` や `[Limits](../limits/)` のようにソースファイルやディレクトリ URL を指す相対リンクは、リンク先の Markdown 版のサイト URL（ない場合はページかファイルの URL）に書き換えられ、`_data/charts/` を使う `c: chart` セクションはデータ表を Markdown として末尾に添えます。本文の前後に付くものもあと二つあります。front matter の `summary:` と `sources:` は引用の 1 行目と末尾の出典リストを加え、`translation_of` を指定したページはその行の後に翻訳の注記を `> [!NOTE]` のアラートとして入れます。Markdown 版を公開する方法を三つから一つ選んでください。切り替えてもページ本文は変わりません。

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

記事と `output: true` のコレクションのドキュメントも、同じ言語とフォルダーの条件でページの後に一覧にし(ルートの `_posts` にある `lang: ko` の記事は `/ko/llms.txt` に入ります)、本文はそのフォルダーの下にあるとき `llms-full.txt` に入ります。`collections_dir` も考慮します。プラグインを使うと、これらにも URL に `index.md` を付けたアドレス(`.html` なら `.md` に置き換えたアドレス)に Markdown 版ができます。スタブファイルとソースモードはページだけを扱うので、従来の GitHub Pages ではこれらの `llms.txt` の行は HTML ページにリンクします(adr:modootoday/20261217005550)。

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

コーディングエージェントの単一 fetch 制限内に収めるには、`section: /guides/`（または URL 接頭辞のリスト）と `permalink: /llms-guides.txt`（サブフォルダーに置く場合は `path: llms-guides.txt` も）を持った `layout: llms-full` のスタブを追加します。`/llms.txt` がこれを `## Sections` の下に自動で並べます（`modootoday.llms.shards` の項目も併せて表示されます）。HTML ページは `llms.txt` v2 に合わせて `/llms.txt` を `rel="describedby"` で、Markdown 版を `rel="alternate" type="text/markdown"` でリンクします。`llms.txt` は検索ランキング要因ではなく開発者ドキュメントとコーディングエージェント向けの規約であり、RFC 8615 と SAM 5.1 節に従って `/.well-known/llms.txt` は作成しません。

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

Jekyll が `SKILL.md` の front matter を処理しないよう、元の `skills/` やプラグインのフォルダーは `_marketplace` の下に置くか `exclude:` に追加し、`.nojekyll` は置かないでください。GitHub Actions では `actions/upload-pages-artifact` に `include-hidden-files: true` を設定します。固定のエントリーポイント（`/.well-known/ai-catalog.json`、スキルがあるときの `/.well-known/agent-skills/index.json`、`/.claude-plugin/marketplace.json`）にはオリジンルートのカスタムドメイン（`baseurl: ""`）が必要で、`base` の既定値は `/.agent-marketplace/` であり `/.well-known/` や `/.claude-plugin/` の下には置けません。

```sh
bundle exec modootoday-marketplace . --write
bundle exec jekyll build
bundle exec modootoday-check . _site --byte-exact=.well-known,.claude-plugin,.agent-marketplace
```

生成されたファイルと `agent-marketplace.lock.json`（不変なバージョン付きパスのダイジェスト変更を防ぐ）を一緒にコミットします。ジェネレーターは `_data/agent_marketplace.json` も書き出すため、`_layouts/default.html` が順序固定の `<link rel="alternate">` 発見リンクを出し、`_layouts/llms.html` が `## Agent marketplace` を追加し、`SoftwareApplication` JSON-LD が一致する `softwareVersion` と `downloadUrl` を含みます。`modootoday.records` で `data: agent_marketplace` を指定すると `marketplace_plugin:`・`marketplace_skill:` の front matter が自動で入り（[生成ページ](../recipes/generated-pages.ja.md)を参照）、CI では `modootoday-marketplace . --check` で差分を検出できます。スターターのワークフローは `modootoday.marketplace` が設定されている場合にこの検査を自動で含めます。レガシーなフォールバック（`/.well-known/skills/`、`/.well-known/agent.json`、`/.well-known/mcp*`、`/.well-known/llms.txt`）は出しません。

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

### RSL と MCP サーバーカード

- **RSL 1.0（`layout: rsl`）**: `xmlns="https://rslstandard.org/rsl"` 準拠の `rsl.xml` を出力し、`contents:`、`permits:`/`prohibits:`（`ai-train`、`ai-input`、`ai-index`、`search`、`ai-all`）、`payment:`、`copyright:`、`terms:` に対応します。`layout: robots` は `layout: rsl` ページを自動検出し、`License: <https://...>` を出力します（`license:` で上書き、`false` で省略）。
- **MCP サーバーカード（`layout: mcp-card`）**: `include: [.well-known]` のもとで、`protocol_version`（既定 `"2026-07-28"`）、`protocolVersions`（既定 `["2026-07-28", "2025-03-26"]`）、`server_name`、`endpoint`、`transport`、`capabilities`、`resources`、`skills_url`、`documentation_url` を含む静的 `.well-known/mcp.json` または SEP-1649 `.well-known/mcp/server-card.json` を公開します。既定の出力は後方互換のフラット JSON を維持し、front matter に `format: sep-1649` を指定すると入れ子型の SEP-1649 v1 形式（`$schema`、`server_name`/`title`/`site.title` 由来の `name`、`description`、`version` 既定 `1.0.0`、入れ子 `transport: {type, endpoint}`、任意の `authentication: {type, authorizationUrl}`、真偽値 `capabilities` マップ、`documentationUrl`）を出力します。`modootoday-check` は両形式を検証します（認証情報・制御文字なしの `https://` または `/...` URL、オブジェクト `capabilities`、`sep-1649` の必須 `$schema`/`name`/`transport.endpoint`）。
- **API カタログ（`layout: api-catalog`、RFC 9727）**: front matter の `anchor:` と `apis:` から `/.well-known/api-catalog`（`application/linkset+json`）を公開します（`include: [.well-known]`）。
- **A2A エージェントカード（`layout: agent-card`）**: `agent_name:`（または `title:`。Jekyll が `page.name` をファイル名で上書きするため）、`description:`、`url:`、`version:`、`protocolVersion:`（既定 `"0.3.0"`、`"1.0"` 対応）、任意の `skills:` で `/.well-known/agent-card.json` を公開します（`include: [.well-known]`）。**2.14** front matter で指定すると、`supportedInterfaces`（`supportedInterfaces:` または `supported_interfaces:`、検証済み `url`・空でない `protocolBinding`・任意 `protocolVersion`）と RFC 7515/8785 JWS `signatures`（パディングなし base64url の `protected`・`signature`、任意 `header` マップ）を `jsonify` で安全に追加出力します。**2.16** `modootoday-check` が決定論的な RFC 8785 JCS/JWS 検証（`lib/modootoday/check/layouts/well_known/agent_card_jcs.rb`: UTF-16BE キー順、ECMAScript 浮動小数点形式、base64url 保護ヘッダー復号、非対称 `alg` 許可リスト `EdDSA`/`ES256`/`ES384`/`RS256`/`PS256`、`none`・`HS*`・欠落 `alg`・秘密鍵メンバー `d p q dp dq qi oth k`・PEM 秘密鍵ブロックの拒否）を実行します。**2.17** `lib/modootoday/check/layouts/well_known/jcs/verify.rb` で標準ライブラリ `OpenSSL` により `EdDSA`・`ES256`・`ES384`・`RS256`・`PS256` 署名を `protected["jwk"]` または `kid` 一致の同一サイト `bot-auth` JWKS ディレクトリーに対してオフライン検証します。
- **Pages 隠しファイル警告とトークン予算**: `modootoday-check` は `.well-known/` スタブが `include-hidden-files: true` のない `actions/upload-pages-artifact@` と併用されている場合に警告し、`--llms-budget[=TOKENS]`（既定 `100000`）でビルド済み `llms*.txt` のトークン見積もり（`ceil(ascii/4 + non_ascii/1.5)`）を検証します。
- **Content-Signal と公式テーマスキル**: `layout: robots` は Cloudflare `content_signal: {ai_train, search, ai_input}`（`yes`/`no`）を受け付けます。`modootoday-stubs SRC --agent-skill --write` で `.well-known/agent-skills/index.json` とクラシック Pages 互換の `jekyll-theme-modootoday/SKILL.md.txt` スタブ（`layout: null`、`/.well-known/agent-skills/jekyll-theme-modootoday/SKILL.md` で生 Markdown バイト列を提供）を生成できます。`modootoday-check` はビルド済み `SKILL.md` が HTML ではなく、`index.json` の `sha256:` ダイジェストとバイト単位で一致するかを検証します。
- **宣言型エッジ応答ヘッダー（`script/edge/headers.mjs`）**: `script/edge/markdown-negotiate.mjs` および Cloudflare Worker（`env.EDGE_HEADERS`）・Deno Deploy（`options.headers`）・Vercel Edge（`options.headers`）アダプターに接続された依存ゼロのヘルパーです。`buildEdgeHeaders` または `applyEdgeHeaders` に `contentUsage`（`Content-Usage`）、`contentSignal`（`Content-Signal`）、`speculationRules`（`Speculation-Rules`）、`useAsDictionary`（**2.16**、`script/edge/dictionary.mjs` による RFC 9842 `Use-As-Dictionary`）、`links` / `describedby` / `apiCatalog` / `markdownAlt`（RFC 8288 `Link`）を渡すと、CRLF・制御文字や安全でない `Link` href を拒否してヘッダーを生成します。
- **RFC 9842 圧縮辞書（`script/edge/dictionary.mjs`）**: **2.16** 任意の `useAsDictionary` 文字列または `{ match, id, ttl, type }` オブジェクト（`worker-markdown.mjs` の `env.USE_AS_DICTIONARY`、Deno/Vercel の `options.useAsDictionary` に対応）。`match` の先頭 `/` を必須とし、`//`、`\`、`..`、`%2e%2e`、不正な `%`、復号後のパストラバーサル、引用符、制御文字、非 Latin-1 を拒否し、`id`・非負整数 `ttl`・Structured Field トークン `type` を検証します。未設定時は出力しません。[圧縮辞書と IDE スキーマ](../recipes/system/compression-dictionaries-and-ide.ja.md)を参照してください。
- **Web Bot Auth（`layout: bot-auth`、RFC 9421 / IETF `webbotauth`）**: front matter の `keys:` から `/.well-known/http-message-signatures-directory`（`include: [.well-known]`）に公開鍵専用の JWKS ディレクトリーを公開します。`modootoday-check`（`WellKnown::BotAuth`）は有効な `kty`（`OKP`、`EC`、`RSA`）と必須公開フィールド（`RSA` は `n`/`e`、`OKP`/`EC` は `crv`/`x`）を要求し、秘密鍵メンバー（`d`、`p`、`q`、`dp`、`dq`、`qi`、`oth`）が含まれていると即座にエラーにします。
- **MCP Apps `ui://` メタデータ（`script/mcp/lib/apps.mjs`）**: `/mcp-apps.json` または `/_data/mcp_apps.json` に任意の静的マニフェスト（配列または `{"apps": [...]}` 形式、`{uri, name, html|text, description?, mimeType?, tool?}`、最大 100 件）を置くと、検証済みの `ui://` 項目を `script/mcp/lib/protocol.mjs` の `initialize`（**2.16**）および `server/discover`（`capabilities.ui: {}`）、`resources/list`、`resources/read`、およびツール `_meta.ui.resourceUri` リンクとして公開します。**2.16** `mimeType` 許可リスト（`text/html`、`text/plain`、`application/json`、`image/svg+xml`、安全な `; key=val` パラメーター）を適用し、HTML の `resources/read` 応答で `_meta.ui.csp` が未指定の場合に読み取り専用の既定値（`"default-src 'none'; style-src 'unsafe-inline'; img-src data: https:"`）を付与します。**2.17** `script/mcp/lib/origin.mjs` が厳格な DNS リバインディング `Origin` 一致検証（ワイルドカード・ユーザー情報・`http(s)` 以外・制御文字を拒否）を行い、HTTP `POST /mcp` の未対応 `MCP-Protocol-Version` ヘッダーを HTTP `400` で拒否し、任意の `MCP-Session-Id` ヘッダーを検証します。**2.18** ランタイム非依存の `script/mcp/lib/cache.mjs` が、`protocolVersion >= "2026-07-28"` のキャッシュ可能な読み取り専用応答（`server/discover`、`tools/list`、`prompts/list`、`resources/list`、`resources/read`、`skills/list`、`skills/get`）に `_meta: {ttlMs, cacheScope: "public"}`（既定 `300000`ms）を付与し（`2025-03-26` は変更なし）、`script/mcp/lib/http.mjs` が弱い `ETag`（`W/"..."`）、`Cache-Control: public, max-age=300`、`Vary: Origin, MCP-Protocol-Version` と `If-None-Match` 一致時の空本文 `304 Not Modified` を返します。[Web Bot Auth と MCP Apps](../recipes/system/bot-auth-and-mcp-apps.ja.md) を参照してください。
