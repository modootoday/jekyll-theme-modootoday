---
lang: ko
permalink: /ko/reference/cli/
translation_of: true
source_rev: sha256:07ce3b8c51f5
nav_order: 20
title: 명령줄
description: modootoday-check, modootoday-stubs, modootoday-marketplace의 모든 옵션과 각 종료 코드의 뜻을 정리합니다.
last_modified_at: 2026-12-30T11:14:54+00:00
---
# 명령줄

> [!NOTE]
> 옵션 표는 명령의 도움말에서 만들어지므로 영어 그대로 보여 줍니다.

테마 gem에는 명령이 세 개 들어 있습니다. `modootoday-check`는 원본과 빌드한 사이트를 읽고, github.com에서 다르게 보이거나 규칙을 어기는 것을 알려 줍니다. `jekyll build` 다음에 실행합니다. 읽는 페이지는 Jekyll이 읽는 페이지와 같습니다. SITE 폴더와, `_site_ko`의 다른 빌드처럼 이름이 `_`로 시작하는 폴더는 읽지 않습니다. 단 `_posts`, `_drafts`, 컬렉션, `include:`에 적은 폴더는 읽습니다. `modootoday-stubs`는 기본 GitHub Pages가 Markdown 버전, URL 별칭, 레코드 페이지에 필요로 하는 스텁 페이지를 씁니다. 빌드 전에 실행합니다. `modootoday-marketplace`는 Jekyll 실행 전에 Static Agent Marketplace `0.1.0-draft` 카탈로그, 아카이브, 검색 문서를 생성합니다. gem이 있을 때와 없을 때 실행하는 법은 [설치 > 빌드 확인](../guides/install.ko.md)에 있습니다.

## 옵션

표는 각 명령의 `--help=markdown`에서 만들어집니다.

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

## 종료 코드

| 코드 | `modootoday-check` | `modootoday-stubs` | `modootoday-marketplace` |
|---|---|---|---|
| 0 | 문제 없음 | 할 일 없음, 미리보기 또는 쓰기 완료 | 정상 |
| 1 | 문제 발견(stderr에 출력) 또는 잘못된 사용법 | `--check`가 차이를 찾음 | 검증 오류 또는 `--check` 차이 발견 |
| 2 | — | 잘못된 사용법 또는 `_config.yml` 오류 | 잘못된 사용법 또는 `_config.yml` 오류 |
| 3 | — | 데이터 오류: front matter, 안전하지 않은 permalink, 별칭 충돌, 키가 없거나 겹치는 레코드 | — |

## 네이티브 빌드 엔진과 CLI

빌드 엔진 플래그, 표준 라이브러리 `jekyll-modootoday-native` 관리자, 선택형 네이티브 `jekyll-modootoday` CLI입니다([인쇄, 학술 변환, 대규모 벤치마크](../recipes/standards/print-academic-and-scale.ko.md#4-이중-트랙-빌드-엔진과-네이티브-워크스페이스) 참고).

- `modootoday-stubs SRC --precompute [--write | --check]`: Track A·B 모두에서 O(1) Liquid 조회를 쓰기 위한 `_data/build_index.json`(스키마 v1)을 결정론적으로 생성합니다.
- `modootoday-stubs SRC --ide [--write | --check | --json | --quiet]`: `_config.yml`과 Markdown front matter용 `yaml.schemas` 매핑을 `.vscode/settings.json`에 비파괴적으로 병합합니다. 로컬 `./schemas/*`(또는 `.git`이 있는 상위 폴더의 `../schemas/*`)를 우선 사용하고 GitHub raw URL로 폴백하며 심볼릭 링크를 차단합니다([압축 사전과 IDE 스키마](../recipes/system/compression-dictionaries-and-ide.ko.md)).
- `modootoday-stubs SRC --image-dims [--write | --check] [--json] [--quiet]`: 공용 `Modootoday::ImageSize`(AVIF `ispe` 박스 파싱 포함)로 로컬 사이트 이미지(`.png`, `.jpg`, `.jpeg`, `.gif`, `.webp`, `.avif`, `.svg`)를 스캔해 정렬된 `_data/image_dims.yml`을 생성하며, Liquid와 `jekyll-modootoday-transform`이 `width`/`height`/`decoding="async"`를 자동 주입합니다.
- `modootoday-stubs SRC --shortlinks [--write | --check] [--json] [--quiet]`: 공개된 Markdown 페이지를 스캔(`published: false`, `sitemap: false`, `redirect`/`error`/`twin` 레이아웃, `.well-known`/`_site`/`vendor`/`node_modules`/`.git` 제외)해 front matter `short_id:`(`/^[a-z0-9][a-z0-9-]{1,31}$/`) 또는 `SHA256(canonical_url)` 앞 8자리 16진수로 ID를 만들고, 충돌(종료 `2`)·심볼릭 링크(종료 `3`)를 차단하며 정적 `s/<id>/index.html` 리디렉션 스텁과 `_data/shortlinks.yml`을 생성합니다([단축 링크와 유지보수 워크플로](../recipes/system/maintenance-workflow.ko.md)).
- `modootoday-stubs SRC --openapi=SPEC` OpenAPI 3.2 지원(**2.14**): `QUERY` HTTP 메서드, 스트리밍 미디어 유형(`text/event-stream`, `application/x-ndjson`, `application/jsonl`, `application/json-seq`)의 `itemSchema` 블록, 최상위 `tags`가 있을 때 순환 안전 계층형 이동 경로(`parent`, `kind`, `summary`)와 `## Tags` 표를 출력합니다(없으면 기존 3.0/3.1 출력 유지).
- `modootoday-stubs SRC --search-vectors [--write | --check]`: `chrome/search/hybrid.js`와 호환되는 결정론적 Int8 양자화 `search-vec.json`(`{dim, vocab, docs}`)을 생성합니다.
- `modootoday-stubs SRC --agent-skill [--write | --check]`: 공식 `jekyll-theme-modootoday`의 기본 Pages 호환 `SKILL.md.txt` 스텁(`layout: null`, `/.well-known/agent-skills/jekyll-theme-modootoday/SKILL.md`에서 원문 Markdown 바이트 출력)과 일치하는 `sha256:` 해시의 `.well-known/agent-skills/index.json` 검색 파일을 발행합니다.
- `modootoday-stubs SRC --eject=<ns>/<id>|list [--force] [--write | --check] [--json]`: 단일 컴포넌트의 투영된 `_includes/`, `_sass/`, `assets/` 파일을 `SRC`로 복사합니다(`--force` 없이는 덮어쓰지 않으며 경로 탈출·심볼릭 링크 차단).
- `modootoday-check SRC SITE --jobs=N`: 표준 라이브러리 `Process.fork` + `IO.pipe`와 HTML 파일 청크 샤딩으로 검사를 병렬 실행합니다(기본 `1`, 미지원 환경 순차 폴백, `--jobs=1`과 동일한 결정론적 출력).
- `modootoday-check SRC SITE --freshness[=DAYS]`: 오래된 `last_modified_at` 문서와 깨진 백틱 저장소 경로(`lib/`, `script/`, `_includes/`, `assets/`, `crates/`)를 찾는 결정론적 감사입니다(기본 `180`일, 네트워크/LLM 없음, 경고·`--strict` 오류, `--report=json|md` 포함).
- `modootoday-check SRC SITE --llms-budget[=TOKENS]`: 빌드된 `llms*.txt`의 결정론적 UTF-8 토큰 추정기(`ceil(ascii/4.0 + non_ascii/1.5)`, 기본 `100000`)입니다. 초과 시 경고하며 `--report=json|md`에 `llms_budget` 지표를 포함합니다.
- `modootoday-check SRC SITE --code-lint`: 표준 라이브러리 `JSON.parse`/`YAML.safe_load`로 사이트 Markdown의 `json`·`yaml`·`yml` 펜스 코드 블록을 검증하고(`_site`, `vendor`, `node_modules`, `_includes`, `_layouts`, `_data`, `.git` 제외; `invalid`/`example-error`, 말줄임표·자리 표시자, Liquid 태그 건너뜀) `file:line` 경고를 보고합니다.
- `modootoday-check SRC SITE --doc-drift[=MANIFEST]`: 문서의 `--flags`와 백틱 저장소 경로를 선택형 JSON/YAML 매니페스트(`paths:`/`flags:`/`symbols:`, 기본 `_data/doc_drift.{yml,yaml,json}`)와 심볼릭 링크 안전 경로 검사로 비교하며 `--report=json|md`에 `doc_drift` 블록을 포함합니다.
- `modootoday-check SRC [SITE] --report=json|md|sarif [--output=PATH]`: 결정론적 JSON, Markdown, 또는 SARIF 2.1.0 감사 리포트를 출력합니다(`--code-lint`, `--doc-drift`, `--freshness`는 `SITE` 없이도 실행 가능).
- `modootoday-check SRC SITE --aaa [--report=json|md|sarif] [--output=PATH]`: 6개 영역 100점 AAA 스타터 점수표와 필수 게이트(`csp: strict`, `schema.strict`, `/.well-known/security.txt`, `include: [.well-known]`, `robots.txt` + `Content-Signal`, `sitemap.xml`, `og_image` 1200x630, `404.html`, `llms.txt`/`llms-full.txt`, 이미지 보유, 자리 표시자 문구 제거)를 평가해 점수(`0..100`)와 `PASS`/`FAIL`을 반환합니다. 또한 빌드 결과에 `.well-known/agent-skills/index.json`이 있을 때 각 `skill-md` 항목이 HTML이 아닌 실제 파일이며 `sha256:` 해시와 바이트 단위로 일치하는지 검증합니다.
- `jekyll-modootoday-native`(gem에 포함된 네이티브 번들 설치·점검용 표준 라이브러리 CLI):

| 명령 | 동작 |
| --- | --- |
| `jekyll-modootoday-native install [--version=X.Y.Z] [--target=T] [--dest=DIR] [--no-attest]` | 실패 차단 `SHA256SUMS` + Sigstore 검증 후 `.jekyll-cache/jekyll-theme-modootoday/native/vX.Y.Z/<target>/`에 안전하게 설치 |
| `jekyll-modootoday-native doctor [--src=DIR]` | Ruby, YJIT, 타깃, 해석된 라이브러리·바이너리, FFI `ABI_VERSION`, `modootoday.build` 상태 출력 |
| `jekyll-modootoday-native path [--version=X.Y.Z] [--dest=DIR]` | 해석된 네이티브 라이브러리·바이너리 경로 출력 |

- `modootoday-check`는 `lib/modootoday/check/page/a11y/dup_attrs.rb`(표준 라이브러리 HTML5 중복 속성 검사기, `a11y/content.rb` 연결)도 실행하며, robots 메타 검사는 `lib/modootoday/check/page/robots/meta.rb`에 두고 `PillarUx::FEATURE_KEYS`에 `code_annotations`, `code_line_numbers`, `doc_feedback`을 포함합니다.
- **기여자 검사 도구(2.18)**: `bundle exec rake fix`는 모든 결정론적 생성기(`components-build --write`, `schema/generate.rb --write`, `css-manifest.mjs --write`, `esm-manifest.mjs --write`, `i18n-build`, `readme-commands`, `docs-index`, `exe/modootoday-stubs docs --last-modified --write`, `exe/modootoday-stubs docs --source-revs --write`, `changelog`)를 한 번에 실행합니다. `sh script/ci/fast-gate`는 전체 Jekyll 빌드 없이 가능한 모든 검사를 실행합니다(`script/hooks/pre-push`에도 반영).

- `jekyll-modootoday`(4타깃 `jekyll-theme-modootoday-native` 릴리스 아카이브의 선택형 네이티브 바이너리):

| 명령 | 동작 |
| --- | --- |
| `jekyll-modootoday build [--flat-urls] [--shard-depth=0\|1\|2] [--no-search] [--no-twins] [--no-diff-cache] [--emit-vectors] [--css-dir=DIR] [--site-url=URL] [--baseurl=PREFIX] [--title=T] [--lang=L] [--preset=P] [--theme-shell] [--theme-root=DIR] [--emit-feeds\|--no-feeds]` | `_config.yml` 기본값(`title`, `lang`, `baseurl`, `modootoday.preset`, `modootoday.code_annotations`, `modootoday.code_line_numbers`, `modootoday.subscribe.{action,method,field}`, `modootoday.tabs_sync`, `modootoday.webmcp`, `modootoday.doc_feedback`, `modootoday.page_actions.open_in`)을 읽는 전체 네이티브 스트리밍 사이트 빌드(사전 컴파일 `--css-dir` 복사(`script/assets/css-bundle.rb`), `theme_root/assets/` → `src_root/assets/` 증분 복사(사이트 우선, 심볼릭 링크·미변경 파일 제외), `SafeRoot` 디렉터리 캐시 + 직접 `write_all`, `rayon::join` 청크, `global_digest` 생략 차분 캐시, 25개 언어 Rouge 구문 강조, 정적 `c:` 섹션 완전 패리티(`standalone/sections/`, `install`·`subscribe`·`tabs`·`accordion`·`split` 포함), 선택형 플랫 URL 16진 샤딩, Search v2 `search*.json` + 선택형 `--emit-vectors` Int8 샤드, 단독 `feed.xml`/`feed.json`/`robots.txt`(`--site-url` + `baseurl`, 최대 50건), 선택형 엄격 CSP `--theme-shell`(`render/src/theme/{mod,chrome,nav,actions,feedback}.rs`; 사이드바·목차·이동 경로·이전/다음·푸터·프리셋 CSS·다크 모드 전환·대화형 모듈 스크립트·`webmcp`·`doc_feedback`·`open_in` 패리티), `fallback_paths`, 샤딩 `sitemapindex`; CLI HTTP/설정 모듈은 `cli/src/http/`와 `cli/src/config_read/` 아래에 구성) |
| `jekyll-modootoday serve --source=DIR --dest=DIR [--port=4000] [--interval-ms=500] [--flat-urls] [--shard-depth=N] [--baseurl=PREFIX] [--title=T] [--lang=L] [--preset=P] [--theme-shell] [--theme-root=DIR] [--emit-feeds\|--no-feeds] [--once]` | `_config.yml` 기본값, 경로 탈출·심볼릭 링크 차단, 엄격 CSP 헤더, `/__mt_reload` SSE, 루프백 HTML 응답 전용 `/__mt_reload.js` 자동 리로드를 갖춘 루프백 전용(`127.0.0.1`) HTTP 미리보기 서버 |
| `jekyll-modootoday watch --source=DIR --dest=DIR [--interval-ms=500] [--flat-urls] [--shard-depth=N] [--baseurl=PREFIX] [--title=T] [--lang=L] [--preset=P] [--theme-shell] [--theme-root=DIR] [--emit-feeds\|--no-feeds] [--once]` | `_config.yml` 기본값을 읽고 변경 시 증분 `build_site`를 실행하는 무의존성 폴링 감시 루프 |
| `jekyll-modootoday batch` | `pulldown-cmark` + 25개 언어 Rouge 하이라이터 + Kramdown 호환 계층으로 Markdown 일괄 변환 |
| `jekyll-modootoday precompute` | `u32` 인터닝 그래프와 병렬 `scan.rs` 기반 `_data/build_index.json` 스키마 v1 생성 |
| `jekyll-modootoday transform` | `jekyll-modootoday-transform`으로 HTML 알림·배지·kbd·그림 변환(`jekyll_modootoday_transform_html` 대응) |
| `jekyll-modootoday audit [--baseurl=PREFIX] [--llms-budget[=TOKENS]] [--freshness[=DAYS]] [--report=json\|md\|sarif]` | 제한된 RSS 스트리밍 병렬 구조·링크(선택형 `baseurl` 접두사 제거)·JSON-LD·사본·`llms*.txt` 예산·최신성 감사(선택형 SARIF 2.1.0 출력) |
| `jekyll-modootoday --version` | 네이티브 CLI 버전 출력 |
| `jekyll-modootoday --abi-version` | C-ABI 버전(`1`) 출력 |
