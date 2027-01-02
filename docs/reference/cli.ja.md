---
lang: ja
permalink: /ja/reference/cli/
translation_of: true
source_rev: sha256:b02d38b7641d
nav_order: 20
title: コマンドライン
description: modootoday-check、modootoday-stubs、modootoday-marketplace のすべてのオプションと各終了コードの意味をまとめます。
last_modified_at: 2027-01-01T01:17:18+00:00
---
# コマンドライン

> [!NOTE]
> オプションの表はコマンドのヘルプから作られるため、英語のまま表示します。

テーマの gem には 3 つのコマンドが入っています。

- `modootoday-check` はソースとビルドしたサイトを読み、github.com で同じように表示されないものやルール違反を報告します。`jekyll build` の後に実行し、SITE フォルダーや `_site_ko` のように `_` で始まるフォルダー（`_posts`、`_drafts`、コレクション、`include:` を除く）は読みません。
- `modootoday-stubs` は、従来の GitHub Pages が Markdown 版、URL エイリアス、レコードのページに必要とするスタブページを書きます。ビルドの前に実行します。
- `modootoday-marketplace` は Jekyll の前に Static Agent Marketplace `0.1.0-draft` のカタログ、アーカイブ、発見文書を生成します。

gem がある場合とない場合の実行方法は[インストール > ビルドを確認する](../guides/install.ja.md)にあります。

## オプション

表は各コマンドの `--help=markdown` から作られます。

<!-- spec:docs-index:begin -->
### modootoday-check

`modootoday-check SRC SITE [options]`

| Option | Checks |
|---|---|
| `SRC SITE` | always: front matter, `md-components v1`, `sections:`, i18n, CSS/figures, `search.json`, `modootoday.color` contrast (beyond `color`, use axe/Lighthouse), JSON-LD, feeds, `robots.txt`, `sitemap`, marketplace, `records`, `pwa`, `banner.release` |
| `--aaa` | evaluate the 6-pillar 100-point AAA starter scorecard and Hard Gates (supports `--report=json\|md\|sarif` and `--output=PATH`) |
| `--twins` | every page has a Markdown twin of its source text (links aimed at the site), per-language `llms.txt` and `llms-full.txt` |
| `--links` | check same-site links and `#` fragments in built HTML (requires nokogiri). Warnings, or errors with `--strict`; external URLs are only fetched with `--external` |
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
| `--rich-results` | warn on missing Google rich-result fields (JobPosting, Event, BreadcrumbList, SoftwareApplication, Product, ProfilePage) and retired markup (FAQ, HowTo, sitelinks search box, June 2025 phase-outs) |
| `--strict-schema` | promote nested schema.org object problems to errors (default in `2.0.0`); same as `modootoday.schema.strict: true` |
| `--no-strict-schema` | demote nested schema.org object errors to warnings during transition; same as `modootoday.schema.strict: false` |
| `--strict` | warnings fail the run |
| `--i18n` | `_data/i18n/<lang>.yml` against the theme registry (`i18n/en.yml` in the gem): unknown keys, `%{name}` placeholder mismatches, and pages marked `translation: pending` |
| `--i18n-pages` | warn on missing translations for `modootoday.full_languages` and missing or stale `source_rev` hashes (`--strict` promotes to errors; wrong sibling `permalink` is an error) |
| `--i18n-init=LANG,...` | copy the theme's catalogs (`i18n/<lang>.yml`, 23 languages) into `SRC/_data/i18n/` as a starting point for overrides (optional; the theme already uses them), and list keys an existing catalog lacks |
| `--diagrams` | print missing or stale static diagram SVGs as JSON and exit 1 when any exist (SITE optional) |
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
| `--last-modified` | set `last_modified_at:` from each tracked file's newest content commit date (skips record, redirect, PWA stub, untracked, and `false` pages; needs full git history) |
| `--source-revs` | write `_data/source_revs.yml` mapping each translated default-language page URL to its current `source_rev` hash for opt-in `modootoday.translation_lag: true` notices |
| `--translation-lag` | report missing translations, missing `source_rev`, and stale `source_rev` entries per configured language (pair with `--json`) |
| `--precompute` | write deterministic `_data/build_index.json` (schema v1) for O(1) Liquid lookups on Track A and Track B |
| `--ide` | non-destructively merge `yaml.schemas` mappings for `_config.yml` and front matter into `.vscode/settings.json` |
| `--federate` | sync local multi-repo docs listed in `_data/federation.yml` with link rewrites and `source_rev` manifest tracking |
| `--snapshot-version=VER` | snapshot current Markdown docs under a version prefix (`--noindex`, `--force`, `--out=DIR`) |
| `--eject=NS/ID|list` | copy projected `_includes/`, `_sass/`, and optional `assets/` files for a colocated component into `SRC` (or list all components) |
| `--openapi=SPEC` | generate deterministic `md-components v1` API reference pages from an OpenAPI 3.x/3.2 JSON or YAML spec (default output: `SRC/api-reference`) |
| `--samples` | with `--openapi=SPEC`, emit multi-language `c: tabs` request samples (`cURL`, `JavaScript`, `Python`, `Go`, `Ruby`, `HTTPie`) with auth/header placeholders |
| `--try-it` | with `--openapi=SPEC`, emit `openapi_try:` front matter payloads (params, servers, summary, auth descriptor) for the opt-in `openapi-try` click-to-run facade |
| `--openapi-diff=OLD:NEW` | compare two OpenAPI 3.x/3.2 specs for breaking and non-breaking changes (deterministic Markdown or `--json`; `--check` exits 1 on breaking changes or drift) |
| `--spec=KIND:PATH` | generate deterministic `md-components v1` reference pages from `graphql:PATH` (SDL) or `asyncapi:PATH` (2.x/3.x JSON/YAML) |
| `--academic=KIND:PATH` | convert `bib:FILE` (BibTeX/CSL-JSON, optional `--csl=apa\|ieee\|chicago`), `ipynb:PATH` (nbformat v4), `marimo:PATH` (`.py`), or `resume:FILE` (JSONResume) into static `md-components v1` files |
| `--resume=FILE` | convert a JSONResume v1.0.0 JSON file into a sanitized `layout: resume` Markdown page (default output: `SRC/resume/index.md`) |
| `--csl=STYLE` | with `--academic=bib:FILE`, format citations using `apa` (APA 7th), `ieee`, or `chicago` (Chicago 17th author-date) preset |
| `--cms=sveltia` | generate deterministic Sveltia CMS `config.yml` and `index.html` from site contracts (default output: `SRC/admin`) |
| `--import=KIND:DIR` | migrate `mkdocs:DIR`, `jtd:DIR`, `chirpy:DIR`, `docusaurus:DIR`, `hugo:DIR`, `starlight:DIR`, or `obsidian:DIR` docs into `md-components v1` (preview by default; `--check` exits 1 on drift; `--write` writes) |
| `--copy-assets` | with `--import=KIND:PATH`, safely copy allowlisted static assets (`.png`, `.jpg`, `.jpeg`, `.webp`, `.avif`, `.svg`, `.gif`, `.pdf`, max 10 MiB, no symlinks) |
| `--out=DIR` | output directory relative to `SRC` for `--openapi`, `--openapi-diff`, `--spec`, `--academic`, `--resume`, `--snapshot-version`, `--cms`, or `--import` |
| `--write` | write the planned stubs; files whose content is already right are not touched |
| `--check` | write nothing; exit 1 when a stub is missing, out of date, orphaned, or `--openapi-diff` finds breaking changes |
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

### modootoday-init

`modootoday-init [options]`

| Option | Does |
|---|---|
| `--starter=NAME` | starter template name from the 14-starter catalog (see `--list`) |
| `--out=DIR` | target directory to scaffold (dry-run by default; refuses non-empty dirs without `--force`) |
| `--preset=NAME` | design preset (`studio`, `editorial`, `product`, `terminal`, `stage`) |
| `--accent=#RRGGBB` | hex brand accent color written to `modootoday.color.accent` |
| `--lang=CODE` | default site language code (default: starter's first language or `en`) |
| `--track=STACK` | build track: `github-pages` (default, Track A) or `jekyll4` (Track B with Actions workflow) |
| `--list` | list all 14 starters and exit 0 |
| `--write` | write planned files (without `--write`, previews only) |
| `--force` | allow writing into a non-empty target directory |
| `--json` | emit structured JSON output |
| `--help, -h` | print usage and options (`--help=markdown` prints a Markdown table) |
| `--version` | print the gem version and rules version |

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
- `modootoday-stubs SRC --shortlinks [--write | --check] [--json] [--quiet]`: 公開 Markdown ページから `short_id:` または `SHA256(canonical_url)` 先頭 8 桁で ID を導出し、静的 `s/<id>/index.html` リダイレクトスタブと `_data/shortlinks.yml` を生成します。
  - `published: false`、`sitemap: false`、`redirect`/`error`/`twin` レイアウト、`.well-known`/`_site`/`vendor`/`node_modules`/`.git` を除外し、衝突（終了 `2`）やシンボリックリンク（終了 `3`）を拒否します（[短縮リンクとメンテナンスワークフロー](../recipes/system/maintenance-workflow.ja.md)）。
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
- `modootoday-check SRC SITE --aaa [--report=json|md|sarif] [--output=PATH]`: 6 柱・100 点満点の AAA スタータースコアカードを評価し、スコア（`0..100`）と `PASS`/`FAIL` を返します。
  - 必須ゲート: `csp: strict`、`schema.strict`、`/.well-known/security.txt`、`include: [.well-known]`、`robots.txt` + `Content-Signal`、`sitemap.xml`、`og_image` 1200x630、`404.html`、`llms*.txt`、画像あり、プレースホルダー文言なし。
  - ビルド済み `.well-known/agent-skills/index.json` の各 `skill-md` 項目が HTML ではない実ファイルであり、`sha256:` ダイジェストと一致するかも検証します。
- `jekyll-modootoday-native`（gem に同梱されたネイティブバンドル導入・診断用標準ライブラリ CLI）:

| コマンド | 動作 |
| --- | --- |
| `jekyll-modootoday-native install [--version=X.Y.Z] [--target=T] [--dest=DIR] [--no-attest]` | フェイルクローズの `SHA256SUMS` + Sigstore 検証後、`.jekyll-cache/jekyll-theme-modootoday/native/vX.Y.Z/<target>/` へ安全に展開 |
| `jekyll-modootoday-native doctor [--src=DIR]` | Ruby、YJIT、ターゲット、解決されたライブラリ・バイナリ、FFI `ABI_VERSION`、`modootoday.build` 状態を表示 |
| `jekyll-modootoday-native path [--version=X.Y.Z] [--dest=DIR]` | 解決されたネイティブライブラリ・バイナリのパスを表示 |

- `modootoday-check` は描画済みページの HTML5 重複属性チェックも実行し、AAA UX スコアカードで `code_annotations`・`code_line_numbers`・`doc_feedback` を追跡します。
- **コントリビューター向けゲート（2.18）**:
  - `bundle exec rake fix` はすべての決定論的ジェネレーター（`components-build`、`schema`、`css-manifest`、`esm-manifest`、`i18n-build`、`readme-commands`、`docs-index`、`--last-modified`、`--source-revs`、`changelog`）をまとめて実行します。
  - `sh script/ci/fast-gate` は Jekyll サイト全体ビルドなしで実行できるすべての検査を走らせます（`script/hooks/pre-push` にも反映済み）。

- `jekyll-modootoday`（4 ターゲット `jekyll-theme-modootoday-native` リリースアーカイブの任意ネイティブバイナリ）:

| コマンド | 動作 |
| --- | --- |
| `jekyll-modootoday build` | `_config.yml` 既定値（`title`、`lang`、`baseurl`、`preset`、`code_annotations`、`code_line_numbers`、`subscribe`、`tabs_sync`、`webmcp`、`doc_feedback`、`open_in`）を読む全ストリーミングビルド |
| `build` 資産・キャッシュ | `--css-dir=DIR` 事前コンパイル CSS コピー、`--minify-html` HTML 縮小、`theme_root/assets/` → `src_root/assets/` の増分コピー（サイト優先）、並列チャンク、`global_digest` スキップ差分キャッシュ、`--no-diff-cache` |
| `build` 検索・出力 | `--flat-urls`、`--shard-depth=0\|1\|2`、`--no-search`、`--no-twins`、`--emit-vectors`、`--site-url=URL`、`--baseurl=PREFIX`、`--emit-feeds\|--no-feeds`、分割 `sitemapindex` |
| `build --theme-shell` | 任意厳格 CSP シェル（`--theme-root=DIR`、`--title=T`、`--lang=L`、`--preset=P`）: サイドバー・目次・パンくず・前後ナビ・フッター・ダークモード切替・対話型スクリプト・`webmcp`・`doc_feedback`・`open_in` パリティ |
| `jekyll-modootoday serve` | ループバック専用（`127.0.0.1`）HTTP プレビュー（`--source=DIR`、`--dest=DIR`、`--port=4000`、`--interval-ms=500`、ビルドフラグ、`--once`）、厳格 CSP、`.br`/`.gz` 配信（`Vary: Accept-Encoding`）、トラバーサル・シンボリックリンク拒否、`/__mt_reload` SSE 自動リロード |
| `jekyll-modootoday watch` | 変更時に増分ビルドを実行する依存ゼロのポーリング監視ループ（`--source=DIR`、`--dest=DIR`、`--interval-ms=500`、ビルドフラグ、`--once`） |
| `jekyll-modootoday batch` | `pulldown-cmark` + 25 言語 Rouge ハイライター + Kramdown 互換層による Markdown 一括変換 |
| `jekyll-modootoday precompute` | `u32` インターン化グラフと並列 `scan.rs` による `_data/build_index.json` スキーマ v1 生成 |
| `jekyll-modootoday transform` | `jekyll-modootoday-transform` による HTML アラート・バッジ・kbd・図変換（`jekyll_modootoday_transform_html` 対応） |
| `jekyll-modootoday audit [--baseurl=PREFIX] [--llms-budget[=TOKENS]] [--freshness[=DAYS]] [--report=json\|md\|sarif]` | 制限 RSS のストリーミング並列構造・リンク（任意 `baseurl` 接頭辞除去）・JSON-LD・Markdown 版・`llms*.txt` 予算・鮮度監査（任意 SARIF 2.1.0 出力） |
| `jekyll-modootoday --version` | ネイティブ CLI バージョン出力 |
| `jekyll-modootoday --abi-version` | C-ABI バージョン（`1`）出力 |
