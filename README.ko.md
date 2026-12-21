# jekyll-theme-modootoday

페이지 본문은 평범한 GitHub Markdown으로 두고, 레이아웃·include·CSS로 꾸미는 Jekyll 테마입니다.

[![CI](https://github.com/modootoday/jekyll-theme-modootoday/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/modootoday/jekyll-theme-modootoday/actions/workflows/ci.yml)
[![Gem Version](https://img.shields.io/gem/v/jekyll-theme-modootoday)](https://rubygems.org/gems/jekyll-theme-modootoday)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

[문서](https://modootoday.github.io/jekyll-theme-modootoday/ko/) · [English](README.md) · [日本語](README.ja.md)

> [!NOTE]
> 이 문서는 [README.md](README.md)의 번역입니다. 내용이 다르면 영어 문서가 우선합니다.

## 왜

- **페이지에는 표준 Markdown만.** GFM과 GitHub 알림만 쓰므로 같은 파일이 github.com에서도 잘 읽힙니다.
- **GitHub Pages에서 동작.** 레이아웃과 include가 Liquid만 쓰므로 기본 빌드의 `remote_theme`도 되고, Jekyll 4도 됩니다.
- **마크업 없는 컴포넌트.** 알림, 상태 배지, 카드, 탭, 버튼, 아코디언, 단계, 타임라인 등이 평범한 Markdown 패턴에서 나옵니다.
- **페이지 계열.** 문서 외에도 레이아웃이 많습니다([전체 목록](https://modootoday.github.io/jekyll-theme-modootoday/ko/reference/api/#레이아웃)). 홈, 블로그와 뉴스, 디렉터리(팀, 채용, 행사, 후원사, 포트폴리오), 상세 페이지, 마케팅(요금, 기능, 문의, 링크 모음), 문서(법적 고지, 이력서), 문서 부가 페이지(레퍼런스, 변경 이력, 로드맵, 용어집, 강좌, 책)가 있습니다. 프리셋 다섯 가지(studio, editorial, product, terminal, stage)가 키 하나로 사이트의 모습을 바꾸고([커스터마이즈 > 프리셋](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/customize/#프리셋)), 스타터 열세 개는 라이브 데모가 딸린 템플릿 저장소입니다([설치 > 스타터 사이트](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/install/#스타터-사이트)).
- **디자인된 듯한 섹션.** `sections:` 항목에 `visual:` include나 코드와 함께 쓰는 `c: split`, 전체 너비 `bleed:` 띠, `reveal:` 페이드인, 4열 카드 같은 옵션을 줄 수 있고, 분할 히어로도 같은 방식으로 씁니다.
- **23개 언어, LTR과 RTL.** 테마 문구가 23개 언어로 현지화되어 있고 언어 메뉴, `hreflang`, 오른쪽에서 왼쪽으로 쓰는 레이아웃을 지원합니다.
- **에이전트가 읽기 쉬움.** 페이지마다 원본 텍스트 그대로인 Markdown 버전과 `llms.txt`, `llms-full.txt`를 둘 수 있습니다.
- **접근성.** 키보드 단축키, 보이는 포커스, 휴대폰 안전 영역, 44 px 터치 대상, 고대비와 동작 줄이기가 기본으로 들어 있습니다.
- **검사기.** `modootoday-check`가 원문과 빌드 결과를 검사합니다.
- **선택 기능.** 검색, 라이트/다크 전환, Mermaid 다이어그램과 KaTeX 수식(기본은 꺼져 있고 쓰는 페이지에서만 불러옵니다), 커밋한 SVG 파일과 MathML로 보여 주는 정적 다이어그램과 수식, schema.org JSON-LD를 제공합니다.

## 설치

gem 방식(`theme:`):

```ruby
# Gemfile
gem "jekyll-theme-modootoday", "~> 1.16"
```

```yaml
# _config.yml
theme: jekyll-theme-modootoday
```

Gemfile 없이 GitHub Pages에서(`remote_theme:`):

```yaml
# _config.yml
remote_theme: modootoday/jekyll-theme-modootoday@v1.16.0
plugins: [jekyll-remote-theme]
```

태그나 커밋으로 고정하세요. 최소 설정, 검사기, 스타터는 [설치 가이드](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/install/)에 있습니다.

## 빠른 시작

```sh
mkdir my-docs && cd my-docs
printf 'source "https://rubygems.org"\ngem "jekyll", "~> 4.4"\ngem "jekyll-theme-modootoday", "~> 1.16"\n' > Gemfile
printf 'theme: jekyll-theme-modootoday\nmarkdown: kramdown\nkramdown: {input: GFM}\nsass: {style: compressed, silence_deprecations: [import, global-builtin]}\n' > _config.yml
printf -- '---\nlayout: doc\ntitle: Home\n---\n# Hello\n\n> [!TIP]\n> Plain Markdown, styled.\n' > index.md
bundle install && bundle exec jekyll build
bundle exec modootoday-check . _site
```

따라 하기: [첫 페이지 쓰기](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/first-page/).

## 개념

- **본문은 평범하게, 레이아웃은 풍부하게.** 본문은 GFM이고 front matter의 `sections:`가 `##`마다 컴포넌트를 연결합니다. [컴포넌트](https://modootoday.github.io/jekyll-theme-modootoday/ko/components/)와 [키친싱크](https://modootoday.github.io/jekyll-theme-modootoday/ko/components/kitchen-sink/)를 보세요.
- **규칙.** 본문에 쓸 수 있는 것과 각 패턴의 변환 결과는 [RULES.md](RULES.md)(`md-components v1`)가 정합니다.
- **평범한 Jekyll 먼저.** `jekyll new`로 만든 사이트는 `_config.yml`의 테마 줄과 `Gemfile`의 테마 gem(`gem "minima"` 자리)만 바꾸면 빌드됩니다. `layout: page`, 홈의 글 목록, 헤더의 `header_pages`나 제목 있는 페이지, 모든 형태의 `author:`를 읽습니다. [마이그레이션과 업그레이드](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/upgrade/)를 보세요.
- **설정과 토큰.** `_config.yml`의 `modootoday:` 블록 하나, 사이트가 Sass 훅 하나(`_sass/modootoday/_site.scss`, 인라인 스타일 없음)로 바꾸는 CSS 사용자 속성 `--mt-*`, 컴포넌트별 Sass 파셜. [설정](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/configuration/)과 [커스터마이즈](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/customize/)를 보세요.
- **블로그와 뉴스.** `blog`, `news`, `news-article`, `author`, `feed` 레이아웃: 페이지네이션 카드 목록(list, grid, magazine), `_data/authors.yml` 바이라인, 시리즈, 관련 글, 공유, JSON-LD, 언어별 Atom 피드. Liquid만 쓰고 스타일과 스크립트는 선택 번들입니다. [블로그와 뉴스](https://modootoday.github.io/jekyll-theme-modootoday/ko/layouts/blog-news/)를 보세요.
- **데이터에서 만드는 페이지.** `modootoday.records`는 `_data` 파일의 레코드마다 기본 Pages에서 페이지를 하나씩 줍니다. `modootoday-stubs --records`가 레코드마다 front matter만 있는 페이지를 쓰고, `records:`를 단 디렉터리 페이지가 그 목록을 보여 주며, `modootoday-check --byte-exact=api`는 폴더가 바이트 그대로 게시되었는지 증명합니다. [생성 페이지](https://modootoday.github.io/jekyll-theme-modootoday/ko/recipes/generated-pages/)를 보세요.
- **Markdown 버전.** 페이지마다 에이전트용 Markdown 버전을 세 가지 방식 중 하나로 둘 수 있습니다. 아래 [AI 에이전트](#ai-에이전트)를 보세요.

## 명령

두 명령은 [명령줄](https://modootoday.github.io/jekyll-theme-modootoday/ko/reference/cli/) 페이지에도 정리되어 있습니다. `modootoday-check SRC SITE [옵션]` (`jekyll build` 다음에 실행, 표는 영어 원본에서 생성):
<!-- commands:begin (generated by script/readme-commands; do not edit) -->

| Option | Checks |
|---|---|
| `SRC SITE` | always: front matter, forbidden syntax, alerts, fence info strings, `status:`/`tag:`/`kbd:` values (`since:` is rejected), `sections:` count, `feed:` (false, or a site path to an Atom feed page in the build), `_data/i18n/<lang>.yml` keys against the default language and translated pages against default-language pages, `_data/components.yml` (keys, slot contract counts per section, `parts` against `api.md` and the built HTML), Sass/CSS rules, the token hook `_sass/modootoday/_site.scss` (only the three override maps, known token names), `site_css`, `preload` and `scripts` files present in the build, `script:` and `poster:` on hero and section items (a registered script, a sized poster that exists), `filter:` on section items and pages (a list or table to filter, a `facet` column the table has), `chart:` lines and `c: chart` sections (a type and options, a table or a `_data/charts` file, number cells), `widget:` lines, `widget_props` and `c: widget` sections (an element a `modootoday.scripts` entry defines, plain prop values, a lead paragraph), `diagrams:` (an entry per Mermaid fence, `alt`, the SVG files, an SVG drawn from another fence), static math (an entry per math block in `_data/math`, entries rendered from other TeX, no inline math), `modootoday.search` keys and collections, `modootoday.webmcp`, `modootoday.translation_lag`, `modootoday.color` (hex values; text on the primary color below 4.5:1 in light or dark mode fails; with `accent_foreground`, chart series 1 below 3:1 on the page is a warning), `modootoday.preset` (editorial, product, stage, studio or terminal), `modootoday.showcase` (also in `_config.demo.yml`) and, while it is enabled, the robots `noindex` on every built page (warning), `search.json` over 1.5 MB (warning), unconverted markers in the build (alerts, status badges, a table left as a paragraph of pipes because no blank line came before it), schema.org JSON-LD in the build (valid JSON, vocabulary, required properties per type, absolute URLs, ISO 8601 dates, one graph per page, agreement with Open Graph, a `DefinedTerm` page's `term_set` glossary, Schema.org v30 `Quantity` subclasses), `modootoday.schema.faq`, front matter `summary:` (text; a warning past 300 characters) and `sources:` (strings or `{title, url}` maps with an http(s) URL or a site path), a `robots.txt` stub with `layout: robots` (its `ai:` preset, `usage_ai_training:`, `content_usage:`, `disallow:`, `sitemaps:` and `schemamap:`, and a warning under a `baseurl`, where crawlers never read it), `layout: sitemap`, `layout: schemamap` and `layout: schema-feed` (`.jsonl`), `modootoday.marketplace` and Static Agent Marketplace `0.1.0-draft` outputs (`SHA256SUMS`, canonical JSON/ZIP, disallowed `.well-known/` entries, site-root containment), a site with `url:` and no sitemap (warning), a page with a robots `noindex` that the built `sitemap.xml` lists (warning), a body that opens with the `# ` title a layout already prints as the h1 (warning), an IndexNow key file (`layout: indexnow`: its file name, the key, is 8 to 128 letters, digits or `-`; a warning in a folder, under a `baseurl` or for a second file), `modootoday.robots` and front matter `robots:` (only `noindex`, `index`, `nofollow`, `noimageindex`, `notranslate`, `indexifembedded`, `none`, `all`, `nosnippet`, `max_snippet`, `max_image_preview`, `max_video_preview`, `noarchive`, `unavailable_after`, `bing_grounding`, `bing_training`, with valid values), `modootoday.records` (a page per record and a record per page, as `modootoday-stubs --records --check` judges), `modootoday.pwa` (its keys and icons, the stub `modootoday-stubs --pwa` writes, the built manifest's fields, icon files and their PNG sizes, the manifest link on every page), `modootoday.banner.release: latest` with no release banner on the built home page (warning). Color contrast is not checked beyond `modootoday.color`: token overrides, site CSS, images and text over pictures need a browser audit (axe, Lighthouse) |
| `--twins` | every page has a Markdown twin of its source text (links aimed at the site), per-language `llms.txt` and `llms-full.txt` |
| `--links` | same-site links in the built HTML (`a`, `link`, `img`, `script`, `source srcset`) point at files that exist and `#` fragments match an `id` or `a[name]` on the target page; external URLs are not fetched; a relative link to a `.md` file that is not in the build names the jekyll-relative-links plugin. Warnings, failures with `--strict`; needs the nokogiri gem, and fails the run without it |
| `--aliases` | the URL aliases `modootoday.aliases` declares: `/<page>.md` byte-identical to the twin (`md`), `/<page>.html` redirecting to the page with the page URL as canonical (`html`); two pages with one alias, or an alias over another source file, fail |
| `--byte-exact=DIR,...` | files under these source folders (an API, downloads) are in the build with the same sha256; a folder under `_` or `.` or excluded, a file with front matter, or one Jekyll converts (Markdown, Sass) fails |
| `--config=FILE,...` | read the site settings from these files instead of `SRC/_config.yml`, merged in order with later keys winning, as `jekyll build --config` does; a missing file fails |
| `--github-pages[=VERSION]` | `Gemfile.lock` pins `github-pages` VERSION (default 232) |
| `--schema-recommended` | also warn about schema.org properties Google Search recommends (author, image, dates, ...) that a JSON-LD node lacks |
| `--rich-results` | also warn where a JSON-LD node misses what Google Search requires for its rich result (JobPosting with `jobLocation.address.addressCountry` or remote work, Event with a `PostalAddress` or `VirtualLocation`, every `BreadcrumbList` item with position, name and item, SoftwareApplication with `offers.price` and a rating or review, Product with a review, rating or offer, ProfilePage with a named `mainEntity`) and about markup for retired rich results (FAQ, HowTo, the sitelinks search box, and the June 2025 phase-outs: Course info, ClaimReview, estimated salary, learning video, special announcement, Book Actions) |
| `--strict-schema` | promote nested schema.org object warnings (such as `Offer` lacking `price` or `priceCurrency`) to errors; same as `modootoday.schema.strict: true` |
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
`modootoday-stubs SRC [옵션]` (Markdown 버전, URL 별칭, 레코드 페이지의 스텁 페이지를 씀, `jekyll build` 전에 실행, 표는 영어 원본에서 생성):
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
| `--write` | write the planned stubs; files whose content is already right are not touched |
| `--check` | write nothing; exit 1 when a stub is missing, out of date or orphaned |
| `--no-prune` | keep orphan stubs (by default a twin stub whose page is gone, an alias stub no page wants, or a record page whose record is gone, is deleted) |
| `--json` | print the plan as JSON (`mode`, `kinds`, `changes` with `path`, `action`, `reason`) |
| `--quiet` | print only drift found by `--check` and errors |
| `--help, -h` | print usage and options (`--help=markdown` prints the README table) |
| `--version` | print the gem version and the rules version, such as `modootoday-stubs 1.13.0 (rules md-components v1)` |

<!-- stubs:end -->
## AI 에이전트

- `guide.md`의 Markdown 버전은 `/guide/index.md`이며 본문 텍스트 그대로이고(소스 파일을 가리키는 링크는 사이트 주소로 바뀝니다), `rel="alternate" type="text/markdown"`으로 연결됩니다.
- `llms.txt`와 `llms-full.txt`는 `/`와 각 `/<lang>/` 아래에 있습니다.
- Jekyll 4에서는 `plugins: [jekyll-theme-modootoday]`가 만들고, 기본 GitHub Pages 빌드는 파일 하나짜리 스텁을 씁니다. 스텁은 `modootoday-stubs SRC --twins --write`가 씁니다.
- 선택 URL 별칭(`modootoday.aliases`): `/guide.md`(Markdown 버전 그대로)와 `/guide.html`(`/guide/`로 리다이렉트)은 `modootoday-stubs SRC --aliases --write`가 만듭니다.
- 소스 모드와 `modootoday-marketplace`(Static Agent Marketplace `0.1.0-draft`)를 포함한 자세한 내용: [AI 에이전트 가이드](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/agents/), 계약은 [RULES.md §5a](RULES.md#5a-markdown-twins), 이 저장소의 [llms.txt](https://modootoday.github.io/jekyll-theme-modootoday/llms.txt).

## 가이드

- [문서 사이트](https://modootoday.github.io/jekyll-theme-modootoday/ko/) ([`docs/`](docs/)에서 이 테마로 빌드) · 지원 스택: 기본 GitHub Pages와 Jekyll 4(버전은 [설치 > 요구 사항](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/install/#요구-사항)).
- [설치](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/install/) · [첫 페이지](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/first-page/) · [컴포넌트](https://modootoday.github.io/jekyll-theme-modootoday/ko/components/) · [설정](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/configuration/) · [커스터마이즈](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/customize/) · [레이아웃](https://modootoday.github.io/jekyll-theme-modootoday/ko/layouts/) · [블로그와 뉴스](https://modootoday.github.io/jekyll-theme-modootoday/ko/layouts/blog-news/) · [레시피](https://modootoday.github.io/jekyll-theme-modootoday/ko/recipes/) · [수식과 다이어그램](https://modootoday.github.io/jekyll-theme-modootoday/ko/recipes/figures/math-diagrams/) · [차트](https://modootoday.github.io/jekyll-theme-modootoday/ko/recipes/figures/charts/) · [위젯](https://modootoday.github.io/jekyll-theme-modootoday/ko/recipes/figures/widgets/) · [생성 페이지](https://modootoday.github.io/jekyll-theme-modootoday/ko/recipes/generated-pages/) · [검색](https://modootoday.github.io/jekyll-theme-modootoday/ko/recipes/search/) · [브랜드 토큰](https://modootoday.github.io/jekyll-theme-modootoday/ko/recipes/brand-tokens/) · [AI 에이전트](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/agents/) · [번역 규칙](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/translation/) · [구조화 데이터](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/structured-data/) · [공개 API](https://modootoday.github.io/jekyll-theme-modootoday/ko/reference/api/) · [명령줄](https://modootoday.github.io/jekyll-theme-modootoday/ko/reference/cli/) · [마이그레이션과 업그레이드](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/upgrade/) · [CSP](https://modootoday.github.io/jekyll-theme-modootoday/ko/recipes/csp/) · [접근성](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/accessibility/) · [성능](https://modootoday.github.io/jekyll-theme-modootoday/ko/guides/performance/) · [로드맵](https://modootoday.github.io/jekyll-theme-modootoday/ko/reference/roadmap/) · [변경 이력](https://modootoday.github.io/jekyll-theme-modootoday/ko/reference/changelog/) ([CHANGELOG.md](CHANGELOG.md)) · [보안 정책](SECURITY.md) · [행동 강령](CODE_OF_CONDUCT.md)

## 종료 코드

| 코드 | 의미 |
|---|---|
| 0 | 문제 없음 (`modootoday-stubs`: 할 일 없음, 미리보기 또는 쓰기 완료) |
| 1 | 문제 발견(stderr에 출력) 또는 잘못된 사용법 (`modootoday-stubs`: `--check`가 차이를 찾음) |
| 2 | `modootoday-stubs`: 잘못된 사용법 또는 `_config.yml` 오류 |
| 3 | `modootoday-stubs`: 데이터 오류(front matter, 안전하지 않은 permalink, 별칭 충돌, 키가 없거나 겹치는 레코드) |

## 기여
이슈와 풀 리퀘스트를 환영합니다. [CONTRIBUTING.md](CONTRIBUTING.md)를 보세요. 스타터 열세 개(`docs`, `blog`, `landing`, `saas`, `help-center`, `portfolio`, `company`, `oss`, `course`, `newsroom`, `conference`, `podcast`, `marketplace`)는 라이브 데모가 딸린 템플릿 저장소이고, 목록은 `example/starters.yml`에, 저장소는 [`example/`](example/)에 git 서브모듈로 있습니다(`--recurse-submodules`로 복제합니다). `bundle exec rake starters:render`는 각 사이트를 GitHub Pages(`remote_theme`)용과 Jekyll 4용으로 만들고, `Gemfile`, `README.md`, `modootoday-check`를 실행하는 Pages 워크플로, 스텁을 함께 씁니다.

## 라이선스

[MIT](LICENSE) © modootoday (모두의오늘)
