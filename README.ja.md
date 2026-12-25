# jekyll-theme-modootoday

ページ本文はふつうの GitHub Markdown のままにして、レイアウト、include、CSS で整える Jekyll テーマです。

[![CI](https://github.com/modootoday/jekyll-theme-modootoday/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/modootoday/jekyll-theme-modootoday/actions/workflows/ci.yml)
[![Gem Version](https://img.shields.io/gem/v/jekyll-theme-modootoday)](https://rubygems.org/gems/jekyll-theme-modootoday)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

[ドキュメント](https://modootoday.github.io/jekyll-theme-modootoday/ja/) · [English](README.md) · [한국어](README.ko.md)

> [!NOTE]
> この文書は [README.md](README.md) の翻訳です。内容が異なる場合は英語版が優先されます。

## 特長

- **ページには標準の Markdown だけ。** GFM と GitHub のアラートだけを使うので、同じファイルが github.com でもそのまま読めます。
- **GitHub Pages で動く。** レイアウトと include は Liquid だけなので、従来のビルドの `remote_theme` でも、Jekyll 4 でも動きます（大規模サイト向けに任意の `modootoday.build`・`jekyll-modootoday-native`・8 クレート `jekyll-modootoday` ワークスペースも備えます）。
- **マークアップなしのコンポーネント。** アラート、ステータスバッジ、カード、タブ、ボタン、アコーディオン、ステップ、タイムラインなどが、ふつうの Markdown のパターンから作られます。
- **ページの種類。** ドキュメント以外にも多くのレイアウトがあります（[一覧](https://modootoday.github.io/jekyll-theme-modootoday/ja/reference/api/#レイアウト)）。ホーム、ブログとニュース、ディレクトリ（チーム、求人、イベント、スポンサー、ポートフォリオ）、詳細ページ、マーケティング（料金、機能、お問い合わせ、リンク集）、文書（法的ページ、履歴書）、ドキュメント拡張（リファレンス、変更履歴、ロードマップ、用語集、講座、書籍）です。5つのプリセット（studio、editorial、product、terminal、stage）がキー1つでサイトの見た目を変え（[カスタマイズ > プリセット](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/customize/#プリセット)）、14 のスターターサイトはライブデモ付きのテンプレートリポジトリです（[インストール > スターターサイト](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/install/#スターターサイト)）。
- **デザインされたようなセクション。** `sections:` の項目には、`visual:` の include やコードと組み合わせる `c: split`、全幅の `bleed:` の帯、`reveal:` のフェードイン、4 列のカードなどを指定でき、分割ヒーローも同じように書けます。
- **23 言語、LTR と RTL。** テーマの文言は 23 言語にローカライズされ、言語メニュー、`hreflang`、右から左に書くレイアウトに対応します。
- **エージェント対応とチェッカー。** ページごとに原文そのままの Markdown 版と `llms.txt`、`llms-full.txt` を置け、`modootoday-check` がソースとビルド結果を検査します。
- **アクセシビリティと任意機能。** キーボードショートカット、見えるフォーカス、セーフエリア、44 px タッチターゲット、ハイコントラスト・視差効果削減を内蔵し、検索、ライト/ダーク切替、Mermaid・KaTeX（利用ページのみ読込）、静的 SVG・MathML、schema.org JSON-LD を備えます。

## インストール

gem として（`_config.yml` に `theme: jekyll-theme-modootoday`）:

```ruby
# Gemfile
gem "jekyll-theme-modootoday", "~> 2.6"
```

Gemfile なしの GitHub Pages（`remote_theme:`、タグ/コミット固定。詳細: [インストールガイド](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/install/)）:

```yaml
# _config.yml
remote_theme: modootoday/jekyll-theme-modootoday@v2.6.0
plugins: [jekyll-remote-theme]
```

## クイックスタート

```sh
mkdir my-docs && cd my-docs
printf 'source "https://rubygems.org"\ngem "jekyll", "~> 4.4"\ngem "jekyll-theme-modootoday", "~> 2.6"\n' > Gemfile
printf 'theme: jekyll-theme-modootoday\nmarkdown: kramdown\nkramdown: {input: GFM}\nsass: {style: compressed, silence_deprecations: [import, global-builtin]}\n' > _config.yml
printf -- '---\nlayout: doc\ntitle: Home\n---\n# Hello\n\n> [!TIP]\n> Plain Markdown, styled.\n' > index.md
bundle install && bundle exec jekyll build
bundle exec modootoday-check . _site
```

手順を追うなら: [最初のページを書く](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/first-page/)。

## 考え方

- **本文はシンプルに、レイアウトは豊かに。** 本文は GFM で、front matter の `sections:` が `##` ごとにコンポーネントを対応させます。[コンポーネント](https://modootoday.github.io/jekyll-theme-modootoday/ja/components/)と[キッチンシンク](https://modootoday.github.io/jekyll-theme-modootoday/ja/components/kitchen-sink/)をご覧ください。
- **ルール。** 本文に書けるものと、各パターンが何に変換されるかは [RULES.md](RULES.md)（`md-components v1`）が決めます。
- **まずはふつうの Jekyll。** `jekyll new` で作ったサイトは、`_config.yml` のテーマの行と `Gemfile` のテーマの gem（`gem "minima"` の代わり）を変えるだけでビルドできます。`layout: page`、ホームの投稿一覧、ヘッダーの `header_pages` やタイトル付きのページ、あらゆる形の `author:` を読み込みます。[移行とアップグレード](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/upgrade/)をご覧ください。
- **設定とトークン。** `_config.yml` の `modootoday:` ブロック 1 つ、サイトが 1 つの Sass フック（`_sass/modootoday/_site.scss`、インラインスタイルなし）から設定する CSS カスタムプロパティ `--mt-*`、コンポーネントごとの Sass パーシャル。[設定](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/configuration/)と[カスタマイズ](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/customize/)をご覧ください。
- **ブログとニュース。** `blog`、`news`、`news-article`、`author`、`feed` のレイアウト: ページ送り付きのカード一覧（list、grid、magazine）、`_data/authors.yml` からの著者表示、シリーズ、関連する投稿、共有、JSON-LD、言語ごとの Atom フィード。Liquid だけで、スタイルとスクリプトは任意のバンドルです。[ブログとニュース](https://modootoday.github.io/jekyll-theme-modootoday/ja/layouts/blog-news/)をご覧ください。
- **データから作るページ。** `modootoday.records` は、`_data` ファイルのレコードごとに従来の Pages でページを 1 つずつ作ります。`modootoday-stubs --records` がレコードごとに front matter だけのページを書き、`records:` を付けたディレクトリのページがその一覧を表示し、`modootoday-check --byte-exact=api` はフォルダーがバイト単位のまま公開されたことを確かめます。[生成ページ](https://modootoday.github.io/jekyll-theme-modootoday/ja/recipes/generated-pages/)をご覧ください。
- **Markdown 版。** ページごとに、エージェント向けの Markdown 版を 3 つの方法のどれかで公開できます。下の [AI エージェント](#ai-エージェント)をご覧ください。

## コマンド

2 つのコマンドは[コマンドライン](https://modootoday.github.io/jekyll-theme-modootoday/ja/reference/cli/)のページにもまとめてあります。`modootoday-check SRC SITE [オプション]`（`jekyll build` の後に実行、表は英語の原文から生成）:
<!-- commands:begin (generated by script/readme-commands; do not edit) -->

| Option | Checks |
|---|---|
| `SRC SITE` | always: front matter, `md-components v1` syntax, alerts, badges, fences, and `sections:` counts; `_data/i18n`, `_data/components.yml`, and translated page parity; Sass/CSS portability, token hook, `site_css`/`scripts`/`preload`, figures (`diagrams:`, static math, `chart:`, `widget:`, `filter:`); `search.json`, `modootoday.color` contrast (beyond `color`, use axe/Lighthouse), `preset`, `showcase`; schema.org JSON-LD (v30 `Quantity`), `summary:`/`sources:`, `robots.txt`, `sitemap`, `schemamap`, `schema-feed`, IndexNow, Static Agent Marketplace `0.1.0-draft`, `records`, `pwa`, and `banner.release` (full list: `reference/cli/`) |
| `--twins` | every page has a Markdown twin of its source text (links aimed at the site), per-language `llms.txt` and `llms-full.txt` |
| `--links` | same-site links in the built HTML (`a`, `link`, `img`, `script`, `source srcset`) point at files that exist and `#` fragments match an `id` or `a[name]` on the target page; external URLs are not fetched unless `--external` is also passed. Warnings, failures with `--strict`; needs the nokogiri gem, and fails the run without it |
| `--external` | with `--links`, opt into SSRF-guarded outbound HTTP `HEAD` checks on external `http://`/`https://` URLs (off by default) |
| `--jobs=N` | run independent rule groups across `N` worker processes (`1`..`8`, default `1`; deterministic output identical to `--jobs=1`) |
| `--report=json|md` | emit a deterministic AEO audit summary as JSON or Markdown instead of default line text |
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

<!-- commands:end -->
`modootoday-stubs SRC [オプション]`（Markdown 版、URL エイリアス、レコードのページのスタブを書く、`jekyll build` の前に実行、表は英語の原文から生成）:
<!-- stubs:begin (generated by script/readme-commands; do not edit) -->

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
| `--federate` | sync local multi-repo docs listed in `_data/federation.yml` with link rewrites and `source_rev` manifest tracking |
| `--snapshot-version=VER` | snapshot current Markdown docs under a version prefix (`--noindex`, `--force`, `--out=DIR`) |
| `--openapi=SPEC` | generate deterministic `md-components v1` API reference pages from an OpenAPI 3.x JSON or YAML spec (default output: `SRC/api-reference`) |
| `--samples` | with `--openapi=SPEC`, emit multi-language `c: tabs` request samples (`cURL`, `JavaScript`, `Python`, `Go`, `Ruby`, `HTTPie`) |
| `--try-it` | with `--openapi=SPEC`, emit `openapi_try:` front matter payloads for the opt-in `openapi-try` click-to-run facade |
| `--spec=KIND:PATH` | generate deterministic `md-components v1` reference pages from `graphql:PATH` (SDL) or `asyncapi:PATH` (2.x/3.x JSON/YAML) |
| `--academic=KIND:PATH` | convert `bib:FILE` (BibTeX/CSL-JSON, optional `--csl=apa\|ieee`), `ipynb:PATH` (nbformat v4), or `marimo:PATH` (`.py`) into static `md-components v1` files |
| `--csl=STYLE` | with `--academic=bib:FILE`, format citations using `apa` (APA 7th) or `ieee` preset |
| `--cms=sveltia` | generate deterministic Sveltia CMS `config.yml` and `index.html` from site contracts (default output: `SRC/admin`) |
| `--out=DIR` | output directory relative to `SRC` for `--openapi`, `--spec`, `--academic`, `--snapshot-version`, or `--cms` |
| `--write` | write the planned stubs; files whose content is already right are not touched |
| `--check` | write nothing; exit 1 when a stub is missing, out of date or orphaned |
| `--no-prune` | keep orphan stubs (by default a twin stub whose page is gone, an alias stub no page wants, or a record page whose record is gone, is deleted) |
| `--json` | print the plan as JSON (`mode`, `kinds`, `changes` with `path`, `action`, `reason`) |
| `--quiet` | print only drift found by `--check` and errors |
| `--help, -h` | print usage and options (`--help=markdown` prints the README table) |
| `--version` | print the gem version and the rules version, such as `modootoday-stubs 1.13.0 (rules md-components v1)` |

<!-- stubs:end -->
## AI エージェント
各 `guide.md` の Markdown 版は `/guide/index.md`(`rel="alternate" type="text/markdown"`)に、`llms.txt`・`llms-full.txt` は `/` と `/<lang>/` の下にあり、Jekyll 4（`plugins: [jekyll-theme-modootoday]`）または GitHub Pages 用の `modootoday-stubs SRC --twins --write`（`--aliases --write`）で生成します。[AI エージェント](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/agents/)、[RULES.md §5a](RULES.md#5a-markdown-twins)、`modootoday-marketplace`（`0.1.0-draft`）、[llms.txt](https://modootoday.github.io/jekyll-theme-modootoday/llms.txt) を参照。
## ガイド

- **はじめる:** [ドキュメント](https://modootoday.github.io/jekyll-theme-modootoday/ja/)（[`docs/`](docs/)） · [インストール](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/install/) · [最初のページ](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/first-page/) · [設定](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/configuration/) · [カスタマイズ](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/customize/) · [移行とアップグレード](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/upgrade/)
- **コンポーネントとレイアウト:** [コンポーネント](https://modootoday.github.io/jekyll-theme-modootoday/ja/components/) · [レイアウト](https://modootoday.github.io/jekyll-theme-modootoday/ja/layouts/) · [ブログとニュース](https://modootoday.github.io/jekyll-theme-modootoday/ja/layouts/blog-news/) · [レシピ](https://modootoday.github.io/jekyll-theme-modootoday/ja/recipes/) · [数式と図](https://modootoday.github.io/jekyll-theme-modootoday/ja/recipes/figures/math-diagrams/) · [チャート](https://modootoday.github.io/jekyll-theme-modootoday/ja/recipes/figures/charts/) · [ウィジェット](https://modootoday.github.io/jekyll-theme-modootoday/ja/recipes/figures/widgets/)
- **トピックとリファレンス:** [生成ページ](https://modootoday.github.io/jekyll-theme-modootoday/ja/recipes/generated-pages/) · [検索](https://modootoday.github.io/jekyll-theme-modootoday/ja/recipes/search/) · [ブランドトークン](https://modootoday.github.io/jekyll-theme-modootoday/ja/recipes/brand-tokens/) · [CSP](https://modootoday.github.io/jekyll-theme-modootoday/ja/recipes/csp/) · [AI エージェント](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/agents/) · [翻訳](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/translation/) · [構造化データ](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/structured-data/) · [アクセシビリティ](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/accessibility/) · [パフォーマンス](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/performance/) · [API](https://modootoday.github.io/jekyll-theme-modootoday/ja/reference/api/) · [CLI](https://modootoday.github.io/jekyll-theme-modootoday/ja/reference/cli/) · [ロードマップ](https://modootoday.github.io/jekyll-theme-modootoday/ja/reference/roadmap/) · [変更履歴](https://modootoday.github.io/jekyll-theme-modootoday/ja/reference/changelog/)（[ファイル](CHANGELOG.md)） · [セキュリティ](SECURITY.md) · [行動規範](CODE_OF_CONDUCT.md) · [要件](https://modootoday.github.io/jekyll-theme-modootoday/ja/guides/install/#動作要件)

## 終了コード

| コード | 意味 |
|---|---|
| 0 | 問題なし（`modootoday-stubs`: することなし、プレビューまたは書き込み完了） |
| 1 | 問題あり（stderr に出力）または使い方の誤り（`modootoday-stubs`: `--check` が差分を検出） |
| 2 | `modootoday-stubs`: 使い方の誤りまたは `_config.yml` のエラー |
| 3 | `modootoday-stubs`: データのエラー（front matter、安全でない permalink、エイリアスの衝突、キーがないか重複するレコード） |

## コントリビュート
Issue とプルリクエストを歓迎します。[CONTRIBUTING.md](CONTRIBUTING.md) をご覧ください。14 のスターターサイト（`docs`、`blog`、`landing`、`saas`、`help-center`、`portfolio`、`company`、`oss`、`course`、`newsroom`、`conference`、`podcast`、`marketplace`、`print`）はライブデモ付きのテンプレートリポジトリで、一覧は `example/starters.yml` に、リポジトリは [`example/`](example/) に git サブモジュールとしてあります（`--recurse-submodules` でクローンします）。`bundle exec rake starters:render` は各サイトを GitHub Pages（`remote_theme`）用と Jekyll 4 用に書き出し、`Gemfile`、`README.md`、`modootoday-check` を実行する Pages のワークフロー、スタブも一緒に書きます。
## ライセンス
[MIT](LICENSE) © modootoday (모두의오늘)
