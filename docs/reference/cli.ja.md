---
lang: ja
permalink: /ja/reference/cli/
translation_of: true
source_rev: sha256:07ce3b8c51f5
nav_order: 20
title: コマンドライン
description: modootoday-check、modootoday-stubs、modootoday-marketplace のすべてのオプションと各終了コードの意味をまとめます。
last_modified_at: 2026-12-30T11:14:54+00:00
---
# コマンドライン

> [!NOTE]
> オプションの表はコマンドのヘルプから作られるため、英語のまま表示します。

テーマの gem には 3 つのコマンドが入っています。`modootoday-check` はソースとビルドしたサイトを読み、github.com で同じように表示されないものやルール違反を報告します。`jekyll build` の後に実行します。読むページは Jekyll が読むページと同じです。SITE のフォルダーと、`_site_ko` の別のビルドのように名前が `_` で始まるフォルダーは読みません。ただし `_posts`、`_drafts`、コレクション、`include:` に書いたフォルダーは読みます。`modootoday-stubs` は、従来の GitHub Pages が Markdown 版、URL エイリアス、レコードのページに必要とするスタブページを書きます。ビルドの前に実行します。`modootoday-marketplace` は Jekyll の前に Static Agent Marketplace `0.1.0-draft` のカタログ、アーカイブ、発見文書を生成します。gem がある場合とない場合の実行方法は[インストール > ビルドを確認する](../guides/install.ja.md)にあります。

## オプション

表は各コマンドの `--help=markdown` から作られます。

<!-- spec:docs-index:begin -->
### modootoday-check

`modootoday-check SRC SITE [options]`

| Option | Checks |
|---|---|
| `SRC SITE` | always: front matter, `md-components v1` syntax, alerts, badges, fences, and `sections:` counts; `_data/i18n`, `_data/components.yml`, and translated page parity; Sass/CSS portability, token hook, `site_css`/`scripts`/`preload`, figures (`diagrams:`, static math, `chart:`, `widget:`, `filter:`); `search.json`, `modootoday.color` contrast (beyond `color`, use axe/Lighthouse), `preset`, `showcase`; schema.org JSON-LD (v30 `Quantity`), `summary:`/`sources:`, `robots.txt`, `sitemap`, `schemamap`, `schema-feed`, IndexNow, Static Agent Marketplace `0.1.0-draft`, `records`, `pwa`, and `banner.release` (full list: `reference/cli/`) |
| `--aaa` | evaluate the 6-pillar 100-point AAA starter scorecard and Hard Gates (supports `--report=json\|md\|sarif` and `--output=PATH`) |
| `--twins` | every page has a Markdown twin of its source text (links aimed at the site), per-language `llms.txt` and `llms-full.txt` |
| `--links` | same-site links in the built HTML (`a`, `link`, `img`, `script`, `source srcset`) point at files that exist and `#` fragments match an `id` or `a[name]` on the target page; external URLs are not fetched unless `--external` is also passed. Warnings, failures with `--strict`; needs the nokogiri gem, and fails the run without it |
| `--external` | with `--links`, opt into SSRF-guarded outbound HTTP `HEAD` checks on external `http://`/`https://` URLs (off by default) |
| `--freshness[=DAYS]` | warn on stale `last_modified_at` (default `180` days) and broken backticked repo paths (`lib/`, `script/`, `_includes/`, `_layouts/`, `assets/`, `crates/`) |
| `--llms-budget[=TOKENS]` | check built `llms*.txt` UTF-8 token budget (default `100000`) and emit warnings on overrun |
| `--code-lint` | validate front matter and fenced `json`, `jsonl`/`ndjson`, `yaml`/`yml`, `xml`/`svg`, and `ruby`/`rb` code blocks |
| `--doc-drift[=MANIFEST]` | verify documented repo paths, `--flags`, and manifest symbols against disk with symlink-safe containment |
| `--jobs=N` | run independent rule groups across `N` worker processes (`1`..`8`, default `1`; deterministic output identical to `--jobs=1`) |
| `--report=json|md|sarif` | emit a deterministic AEO audit summary as JSON, Markdown, or SARIF 2.1.0 instead of default line text |
| `--output=PATH` | write `--report` output to PATH instead of stdout |
| `--aliases` | the URL aliases `modootoday.aliases` declares: `/<page>.md` byte-identical to the twin (`md`), `/<page>.html` redirecting to the page with the page URL as canonical (`html`); two pages with one alias, or an alias over another source file, fail |
| `--byte-exact=DIR,...` | files under these source folders (an API, downloads) are in the build with the same sha256; a folder under `_` or `.` or excluded, a file with front matter, or one Jekyll converts (Markdown, Sass) fails |
| `--config=FILE,...` | read the site settings from these files instead of `SRC/_config.yml`, merged in order with later keys winning, as `jekyll build --config` does; a missing file fails |
| `--github-pages[=VERSION]` | `Gemfile.lock` pins `github-pages` VERSION (default 232) |
| `--schema-recommended` | also warn about schema.org properties Google Search recommends (author, image, dates, ...) that a JSON-LD node lacks |
| `--rich-results` | also warn where a JSON-LD node misses what Google Search requires for its rich result (JobPosting with `jobLocation.address.addressCountry` or remote work, Event with a `PostalAddress` or `VirtualLocation`, every `BreadcrumbList` item with position, name and item, SoftwareApplication with `offers.price` and a rating or review, Product with a review, rating or offer, ProfilePage with a named `mainEntity`) and about markup for retired rich results (FAQ, HowTo, the sitelinks search box, and the June 2025 phase-outs: Course info, ClaimReview, estimated salary, learning video, special announcement, Book Actions) |
| `--strict-schema` | promote nested schema.org object problems to errors (default in `2.0.0`); same as `modootoday.schema.strict: true` |
| `--no-strict-schema` | demote nested schema.org object errors to warnings during transition; same as `modootoday.schema.strict: false` |
| `--strict` | warnings fail the run |
| `--i18n` | `_data/i18n/<lang>.yml` against the theme registry (`i18n/en.yml` in the gem): unknown keys, `%{name}` placeholder mismatches, and pages marked `translation: pending` |
| `--i18n-pages` | warn about default-language pages with no translation in a `modootoday.full_languages` language (the page with the same `ref:`, else `<name>.<lang>.md` beside it or the same path under `<lang>/`) and about translations without `source_rev` or whose source changed since it; with `--strict` they fail. A translation beside its source whose `permalink` is not the source's URL under `/<lang>` is an error |
| `--i18n-init=LANG,...` | copy the theme's catalogs (`i18n/<lang>.yml`, 23 languages) into `SRC/_data/i18n/` as a starting point for overrides (optional; the theme already uses them), and list keys an existing catalog lacks |
| `--diagrams` | instead of checking, print the static diagrams whose SVG is missing or stale as JSON (`page`, `name`, `line`, `fence`, `digest`, `files`, `reason`) and exit 1 when there is any; SITE may be omitted. A pre-commit hook or a render script reads it |
| `--math` | with `modootoday.math.mode: static`, instead of checking, print the `_data/math` files whose page has math blocks without an entry or with a stale one as JSON (`key`, `file`, `page`, `blocks` with `line`, `tex` and `digest`, `reason`) and exit 1 when there is any; SITE may be omitted. `script/figures/math.mjs` reads it |
| `--gh` | also render each page with `gh api markdown` (network, `gh` login) |
| `--help, -h` | print usage and options (`--help=markdown` prints the README table) |
| `--version` | print the gem version and the rules version, such as `modootoday-check 1.13.0 (rules md-components v1)` |

### modootoday-stubs

`modootoday-stubs SRC [options]`

| Option | Does |
|---|---|
| `SRC` | the site source; without `--write` or `--check` nothing is written and the planned creates, updates and deletes are listed |
| `--twins` | a stub `<name>.md.txt` per page (`layout: twin`) for its twin at `/<name>/index.md` |
| `--aliases` | the aliases `modootoday.aliases` turns on: `md` a stub `<name>.flat.md.txt` (`layout: twin`) at `/<name>.md`, `html` a stub `<name>.html.md.txt` (`layout: redirect`) at `/<name>.html` |
| `--records[=SET,...]` | a page `<dir>/<key>.md` per record of each set in `modootoday.records` (or only the named sets): front matter only, with the title, description, permalink and `record:` the layout reads |
| `--pwa` | the files `modootoday.pwa` needs (with `enabled: true` or `kill`): `manifest.webmanifest`, the service worker `sw.js` and the offline pages `offline.md` and `offline.<lang>.md` for each `full_languages` entry; never pruned, and a site file already at one of those paths is never overwritten |
| `--last-modified` | set `last_modified_at:` in the front matter of every page, post and document of a collection with `output: true` to the author date of the newest commit that changed the file other than in that line (so committing the stamp does not move it); files git does not track, record pages, `layout: redirect` pages, PWA stubs and `last_modified_at: false` are left alone. Needs the full git history |
| `--source-revs` | write `_data/source_revs.yml` mapping each translated default-language page URL to its current `source_rev` hash for opt-in `modootoday.translation_lag: true` notices |
| `--translation-lag` | report missing translations, missing `source_rev`, and stale `source_rev` entries per configured language (pair with `--json`) |
| `--precompute` | write deterministic `_data/build_index.json` (schema v1) for O(1) Liquid lookups on Track A and Track B |
| `--ide` | non-destructively merge `yaml.schemas` mappings for `_config.yml` and front matter into `.vscode/settings.json` |
| `--federate` | sync local multi-repo docs listed in `_data/federation.yml` with link rewrites and `source_rev` manifest tracking |
| `--snapshot-version=VER` | snapshot current Markdown docs under a version prefix (`--noindex`, `--force`, `--out=DIR`) |
| `--eject=NS/ID|list` | copy projected `_includes/`, `_sass/`, and optional `assets/` files for a colocated component into `SRC` (or list all components) |
| `--openapi=SPEC` | generate deterministic `md-components v1` API reference pages from an OpenAPI 3.x JSON or YAML spec (default output: `SRC/api-reference`) |
| `--samples` | with `--openapi=SPEC`, emit multi-language `c: tabs` request samples (`cURL`, `JavaScript`, `Python`, `Go`, `Ruby`, `HTTPie`) |
| `--try-it` | with `--openapi=SPEC`, emit `openapi_try:` front matter payloads for the opt-in `openapi-try` click-to-run facade |
| `--spec=KIND:PATH` | generate deterministic `md-components v1` reference pages from `graphql:PATH` (SDL) or `asyncapi:PATH` (2.x/3.x JSON/YAML) |
| `--academic=KIND:PATH` | convert `bib:FILE` (BibTeX/CSL-JSON, optional `--csl=apa\|ieee\|chicago`), `ipynb:PATH` (nbformat v4, safe `text/markdown`, `text/latex`, and sanitized static `image/svg+xml` outputs), or `marimo:PATH` (`.py`) into static `md-components v1` files |
| `--csl=STYLE` | with `--academic=bib:FILE`, format citations using `apa` (APA 7th), `ieee`, or `chicago` (Chicago 17th author-date) preset |
| `--cms=sveltia` | generate deterministic Sveltia CMS `config.yml` and `index.html` from site contracts (default output: `SRC/admin`) |
| `--out=DIR` | output directory relative to `SRC` for `--openapi`, `--spec`, `--academic`, `--snapshot-version`, or `--cms` |
| `--write` | write the planned stubs; files whose content is already right are not touched |
| `--check` | write nothing; exit 1 when a stub is missing, out of date or orphaned |
| `--no-prune` | keep orphan stubs (by default a twin stub whose page is gone, an alias stub no page wants, or a record page whose record is gone, is deleted) |
| `--json` | print the plan as JSON (`mode`, `kinds`, `changes` with `path`, `action`, `reason`) |
| `--quiet` | print only drift found by `--check` and errors |
| `--help, -h` | print usage and options (`--help=markdown` prints the README table) |
| `--version` | print the gem version and the rules version, such as `modootoday-stubs 1.13.0 (rules md-components v1)` |

### modootoday-marketplace

`modootoday-marketplace SRC [options]`

| Option | Does |
|---|---|
| `SRC` | site source directory containing `_config.yml` with `modootoday.marketplace` |
| `--input=DIR` | input directory holding `skills/` or `.claude-plugin/marketplace.json` (default: `modootoday.marketplace.input` or `SRC`) |
| `--out=DIR` | output directory for generated SAM artifacts (default: `SRC`) |
| `--lock=PATH` | path to `agent-marketplace.lock.json` (must stay outside `base`, `.well-known`, and `.claude-plugin`) |
| `--write` | write generated files, `_data/agent_marketplace.json`, and updated lock file |
| `--check` | write nothing; exit 1 if generated files drift |
| `--json` | print machine-readable result JSON |
| `--case=DIR` | run a single conformance fixture directory (requires `--out=DIR`) |
| `--fragments` | with `--case=DIR`, also emit `_fragments/` discovery snippets |
| `--help, -h` | print usage and options (`--help=markdown` prints the README table) |
| `--version` | print the gem version and the rules version |

<!-- spec:docs-index:end -->

## 終了コード

| コード | `modootoday-check` | `modootoday-stubs` | `modootoday-marketplace` |
|---|---|---|---|
| 0 | 問題なし | 何もすることがない、プレビューした、または書き込んだ | 正常 |
| 1 | 問題あり(stderr に出力)、または使い方の誤り | `--check` が差分を見つけた | 検証エラーまたは `--check` の差分 |
| 2 | — | 使い方の誤り、または `_config.yml` のエラー | 使い方の誤り、または `_config.yml` のエラー |
| 3 | — | データのエラー: front matter、安全でない permalink、エイリアスの衝突、キーがないか重複するレコード | — |

## ネイティブビルドエンジンと CLI

ビルドエンジンフラグ、標準ライブラリ `jekyll-modootoday-native` マネージャー、任意のネイティブ `jekyll-modootoday` CLI です（[印刷・学術変換・規模ベンチマーク](../recipes/standards/print-academic-and-scale.ja.md#4-デュアルトラックビルドエンジンとネイティブワークスペース)を参照）。

- `modootoday-stubs SRC --precompute [--write | --check]`: Track A・B の両方で O(1) Liquid 参照に使える `_data/build_index.json`（スキーマ v1）を決定論的に生成します。
- `modootoday-stubs SRC --ide [--write | --check | --json | --quiet]`: `_config.yml` と Markdown front matter 用の `yaml.schemas` マッピングを `.vscode/settings.json` に非破壊でマージします。ローカル `./schemas/*`（または `.git` のある親ディレクトリーの `../schemas/*`）を優先し、GitHub raw URL にフォールバックし、シンボリックリンクを拒否します（[圧縮辞書と IDE スキーマ](../recipes/system/compression-dictionaries-and-ide.ja.md)）。
- `modootoday-stubs SRC --image-dims [--write | --check] [--json] [--quiet]`: 共有 `Modootoday::ImageSize`（AVIF `ispe` ボックス解析対応）でローカル画像（`.png`、`.jpg`、`.jpeg`、`.gif`、`.webp`、`.avif`、`.svg`）を走査し、ソート済み `_data/image_dims.yml` を生成します。Liquid と `jekyll-modootoday-transform` が `width`/`height`/`decoding="async"` を自動注入します。
- `modootoday-stubs SRC --shortlinks [--write | --check] [--json] [--quiet]`: 公開 Markdown ページを走査（`published: false`、`sitemap: false`、`redirect`/`error`/`twin` レイアウト、`.well-known`/`_site`/`vendor`/`node_modules`/`.git` を除外）し、front matter の `short_id:`（`/^[a-z0-9][a-z0-9-]{1,31}$/`）または `SHA256(canonical_url)` 先頭 8 桁の 16 進数から ID を導出し、衝突（終了 `2`）やシンボリックリンク（終了 `3`）を拒否して静的 `s/<id>/index.html` リダイレクトスタブと `_data/shortlinks.yml` を生成します（[短縮リンクとメンテナンスワークフロー](../recipes/system/maintenance-workflow.ja.md)）。
- `modootoday-stubs SRC --openapi=SPEC` の OpenAPI 3.2 対応（**2.14**）: `QUERY` HTTP メソッド、ストリーミングメディア型（`text/event-stream`、`application/x-ndjson`、`application/jsonl`、`application/json-seq`）の `itemSchema` ブロック、トップレベル `tags` 指定時の循環安全な階層パンくず（`parent`、`kind`、`summary`）と `## Tags` 表を出力します（未指定時は従来の 3.0/3.1 出力を維持）。
- `modootoday-stubs SRC --search-vectors [--write | --check]`: `chrome/search/hybrid.js` と互換性のある決定論的 Int8 量子化 `search-vec.json`（`{dim, vocab, docs}`）を生成します。
- `modootoday-stubs SRC --agent-skill [--write | --check]`: 公式 `jekyll-theme-modootoday` のクラシック Pages 互換 `SKILL.md.txt` スタブ（`layout: null`、`/.well-known/agent-skills/jekyll-theme-modootoday/SKILL.md` で生 Markdown バイト列を出力）と一致する `sha256:` ダイジェスト付きの `.well-known/agent-skills/index.json` を公開します。
- `modootoday-stubs SRC --eject=<ns>/<id>|list [--force] [--write | --check] [--json]`: 単一コンポーネントの投影済み `_includes/`・`_sass/`・`assets/` ファイルを `SRC` にコピーします（`--force` なしで上書きせず、パストラバーサル・シンボリックリンクを拒否）。
- `modootoday-check SRC SITE --jobs=N`: 標準ライブラリ `Process.fork` + `IO.pipe` と HTML ファイルチャンク分割で検査を並列実行します（既定 `1`、非対応環境は順次フォールバック、`--jobs=1` と同一の決定論的出力）。
- `modootoday-check SRC SITE --freshness[=DAYS]`: 古い `last_modified_at` ページと切れたバッククォート付きリポジトリーパス（`lib/`、`script/`、`_includes/`、`assets/`、`crates/`）を検出する決定論的監査です（既定 `180` 日、ネットワーク/LLM なし、警告・`--strict` でエラー、`--report=json|md` 対応）。
- `modootoday-check SRC SITE --llms-budget[=TOKENS]`: ビルド済み `llms*.txt` の決定論的 UTF-8 トークン見積もり（`ceil(ascii/4.0 + non_ascii/1.5)`、既定 `100000`）です。超過時は警告し、`--report=json|md` に `llms_budget` 指標を含めます。
- `modootoday-check SRC SITE --code-lint`: 標準ライブラリ `JSON.parse`/`YAML.safe_load` でサイト Markdown の `json`・`yaml`・`yml` フェンスコードブロックを検証し（`_site`、`vendor`、`node_modules`、`_includes`、`_layouts`、`_data`、`.git` を除外、`invalid`/`example-error`・省略記法・プレースホルダー・Liquid タグをスキップ）、`file:line` の警告を出力します。
- `modootoday-check SRC SITE --doc-drift[=MANIFEST]`: 文書の `--flags` とバッククォート付きリポジトリーパスを任意の JSON/YAML マニフェスト（`paths:`/`flags:`/`symbols:`、既定 `_data/doc_drift.{yml,yaml,json}`）とシンボリックリンク安全な境界検証で照合し、`--report=json|md` に `doc_drift` ブロックを追加します。
- `modootoday-check SRC [SITE] --report=json|md|sarif [--output=PATH]`: 決定論的な JSON、Markdown、または SARIF 2.1.0 監査レポートを出力します（`--code-lint`、`--doc-drift`、`--freshness` は `SITE` なしでも実行可）。
- `modootoday-check SRC SITE --aaa [--report=json|md|sarif] [--output=PATH]`: 6 柱・100 点満点の AAA スタータースコアカードと必須ゲート（`csp: strict`、`schema.strict`、`/.well-known/security.txt`、`include: [.well-known]`、`robots.txt` + `Content-Signal`、`sitemap.xml`、`og_image` 1200x630、`404.html`、`llms.txt`/`llms-full.txt`、画像あり、プレースホルダー文言なし）を評価し、スコア（`0..100`）と `PASS`/`FAIL` を返します。またビルド済みサイトに `.well-known/agent-skills/index.json` がある場合、各 `skill-md` 項目が HTML ではない実ファイルであり `sha256:` ダイジェストとバイト単位で一致するかを検証します。
- `jekyll-modootoday-native`（gem に同梱されたネイティブバンドル導入・診断用標準ライブラリ CLI）:

| コマンド | 動作 |
| --- | --- |
| `jekyll-modootoday-native install [--version=X.Y.Z] [--target=T] [--dest=DIR] [--no-attest]` | フェイルクローズの `SHA256SUMS` + Sigstore 検証後、`.jekyll-cache/jekyll-theme-modootoday/native/vX.Y.Z/<target>/` へ安全に展開 |
| `jekyll-modootoday-native doctor [--src=DIR]` | Ruby、YJIT、ターゲット、解決されたライブラリ・バイナリ、FFI `ABI_VERSION`、`modootoday.build` 状態を表示 |
| `jekyll-modootoday-native path [--version=X.Y.Z] [--dest=DIR]` | 解決されたネイティブライブラリ・バイナリのパスを表示 |

- `modootoday-check` は `lib/modootoday/check/page/a11y/dup_attrs.rb`（標準ライブラリの HTML5 重複属性チェッカー、`a11y/content.rb` に接続）も実行し、robots メタ検査は `lib/modootoday/check/page/robots/meta.rb` に配置し、`PillarUx::FEATURE_KEYS` で `code_annotations`・`code_line_numbers`・`doc_feedback` を追跡します。
- **コントリビューター向けゲート（2.18）**: `bundle exec rake fix` はすべての決定論的ジェネレーター（`components-build --write`、`schema/generate.rb --write`、`css-manifest.mjs --write`、`esm-manifest.mjs --write`、`i18n-build`、`readme-commands`、`docs-index`、`exe/modootoday-stubs docs --last-modified --write`、`exe/modootoday-stubs docs --source-revs --write`、`changelog`）をまとめて実行します。`sh script/ci/fast-gate` は Jekyll サイト全体ビルドなしで実行できるすべての検査を走らせます（`script/hooks/pre-push` にも反映済み）。

- `jekyll-modootoday`（4 ターゲット `jekyll-theme-modootoday-native` リリースアーカイブの任意ネイティブバイナリ）:

| コマンド | 動作 |
| --- | --- |
| `jekyll-modootoday build [--flat-urls] [--shard-depth=0\|1\|2] [--no-search] [--no-twins] [--no-diff-cache] [--emit-vectors] [--css-dir=DIR] [--site-url=URL] [--baseurl=PREFIX] [--title=T] [--lang=L] [--preset=P] [--theme-shell] [--theme-root=DIR] [--emit-feeds\|--no-feeds]` | `_config.yml` 既定値（`title`、`lang`、`baseurl`、`modootoday.preset`、`modootoday.code_annotations`、`modootoday.code_line_numbers`、`modootoday.subscribe.{action,method,field}`、`modootoday.tabs_sync`、`modootoday.webmcp`、`modootoday.doc_feedback`、`modootoday.page_actions.open_in`）を読む全ネイティブストリーミングビルド（事前コンパイル `--css-dir` コピー（`script/assets/css-bundle.rb`）、`theme_root/assets/` → `src_root/assets/` の増分コピー（サイト優先、シンボリックリンク・未変更ファイルをスキップ）、`SafeRoot` ディレクトリーキャッシュ + 直接 `write_all`、`rayon::join` チャンク、`global_digest` スキップ差分キャッシュ、25 言語 Rouge 構文ハイライト、静的 `c:` セクション完全パリティ（`standalone/sections/`、`install`・`subscribe`・`tabs`・`accordion`・`split` を含む）、任意フラット URL 16 進分割、Search v2 `search*.json` + 任意 `--emit-vectors` Int8 シャード、単独 `feed.xml`/`feed.json`/`robots.txt`（`--site-url` + `baseurl`、上限 50 件）、任意厳格 CSP `--theme-shell`（`render/src/theme/{mod,chrome,nav,actions,feedback}.rs`、サイドバー・目次・パンくず・前後ナビ・フッター・プリセット CSS・ダークモード切替・対話型モジュールスクリプト・`webmcp`・`doc_feedback`・`open_in` パリティ）、`fallback_paths`、分割 `sitemapindex`、CLI の HTTP/設定モジュールは `cli/src/http/` と `cli/src/config_read/` に配置） |
| `jekyll-modootoday serve --source=DIR --dest=DIR [--port=4000] [--interval-ms=500] [--flat-urls] [--shard-depth=N] [--baseurl=PREFIX] [--title=T] [--lang=L] [--preset=P] [--theme-shell] [--theme-root=DIR] [--emit-feeds\|--no-feeds] [--once]` | `_config.yml` 既定値、パストラバーサル・シンボリックリンク拒否、厳格 CSP ヘッダー、`/__mt_reload` SSE、ループバック HTML 応答専用の `/__mt_reload.js` 自動リロード付きのループバック専用（`127.0.0.1`）HTTP プレビューサーバー |
| `jekyll-modootoday watch --source=DIR --dest=DIR [--interval-ms=500] [--flat-urls] [--shard-depth=N] [--baseurl=PREFIX] [--title=T] [--lang=L] [--preset=P] [--theme-shell] [--theme-root=DIR] [--emit-feeds\|--no-feeds] [--once]` | `_config.yml` 既定値を読み込み、変更時に増分 `build_site` を実行する依存ゼロのポーリング監視ループ |
| `jekyll-modootoday batch` | `pulldown-cmark` + 25 言語 Rouge ハイライター + Kramdown 互換層による Markdown 一括変換 |
| `jekyll-modootoday precompute` | `u32` インターン化グラフと並列 `scan.rs` による `_data/build_index.json` スキーマ v1 生成 |
| `jekyll-modootoday transform` | `jekyll-modootoday-transform` による HTML アラート・バッジ・kbd・図変換（`jekyll_modootoday_transform_html` 対応） |
| `jekyll-modootoday audit [--baseurl=PREFIX] [--llms-budget[=TOKENS]] [--freshness[=DAYS]] [--report=json\|md\|sarif]` | 制限 RSS のストリーミング並列構造・リンク（任意 `baseurl` 接頭辞除去）・JSON-LD・Markdown 版・`llms*.txt` 予算・鮮度監査（任意 SARIF 2.1.0 出力） |
| `jekyll-modootoday --version` | ネイティブ CLI バージョン出力 |
| `jekyll-modootoday --abi-version` | C-ABI バージョン（`1`）出力 |
