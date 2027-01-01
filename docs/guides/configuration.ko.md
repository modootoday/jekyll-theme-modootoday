---
lang: ko
permalink: /ko/guides/configuration/
translation_of: true
source_rev: sha256:f7f4cebfcfdd
nav_order: 20
title: 설정
description: _config.yml의 modootoday 키 아래에 두는 사이트 전체 설정을 모두 정리하고, 각 설정의 기본값, 바뀌는 점, 자세히 설명하는 페이지를 알려 줍니다.
sections:
  - keys
  - new-window
  - head
  - i18n
  - registry
last_modified_at: 2026-12-31T14:37:05+00:00
---
# 설정

모든 설정은 선택 사항입니다. 다른 플러그인과 충돌하지 않도록 `modootoday:` 키 하나에 모입니다.

## 키

```yaml
modootoday:
  color_scheme: auto  # auto | auto-dark | auto-light | light | dark
  components: [callout, badge, cta, card, tabs]
  tokens: {primary: "#4f46e5", radius: "0.5rem"}
  nav: main
```

설명이 굵은 릴리스 번호로 시작하는 행은 해당 릴리스에 추가된 키나 새 형식이며, 이전 gem에 고정된 사이트에서는 아직 쓸 수 없습니다. 릴리스별 변경 내용은 [마이그레이션과 업그레이드](upgrade.ko.md#업그레이드)에서 확인하세요.

### 테마, 색, 레이아웃

| 키 | 기본값 | 하는 일 |
|---|---|---|
| `badges` | `true` | 상태 코드 스팬을 배지로 보여 줍니다. `false`면 인라인 코드로 둡니다. |
| `color_scheme` | `auto` | 라이트·다크 모드입니다. `auto`는 기기를 따르고, `auto-dark`·`auto-light`는 시작 모드를, `light`·`dark`는 고정 모드를 정합니다. |
| `color` | 없음 | **1.11** 색 입력 세 가지(`accent`, `neutral`, `contrast`)입니다. [브랜드 토큰](../recipes/brand-tokens.ko.md#색-입력-세-가지) 참고. |
| `preset` | 없음 | **1.11** `studio`, `editorial`, `product`, `terminal`, `stage` 중 하나를 고릅니다. 디렉터리의 `preset:`과는 다릅니다. [프리셋](customize.ko.md#프리셋) 참고. |
| `tokens` | 테마 값 | 테마 색 같은 디자인 토큰을 바꿉니다. 엄격한 CSP 사이트는 [토큰 브리지](customize.ko.md#토큰-브리지)를 씁니다. |
| `tokens_dark` | 테마 값 | 다크 모드 전용 디자인 토큰을 바꿉니다. |
| `site_css` | 없음 | `[/assets/css/site.css]` 같은 자체 스타일시트를 테마 시트 뒤에 불러옵니다. [브랜드 토큰](../recipes/brand-tokens.ko.md) 참고. |
| `css` | `split` | `split`는 쓰는 CSS만, `bundle`은 단일 시트를, (**2.13**) `compact`는 핵심·컴포넌트·조건부 번들을 불러옵니다. |
| `css_layers` | `false` | 테마 CSS 규칙을 `@layer mt.*` 계층으로 감쌉니다. |
| `components` | 전체 | 내보낼 컴포넌트 CSS와 JS 모듈 범위를 줄입니다. |
| `logo` | 없음 | `brand`는 사이트 제목 앞에 테마 마크를, 경로는 자체 이미지를 보여 줍니다. |
| `favicon` | 없음 | `brand`는 테마 마크를, 경로는 자체 아이콘을 사이트 아이콘으로 씁니다. |
| `header` | `{compact_title: true}` | `compact_title: false`면 휴대폰에서도 로고 옆에 사이트 이름을 표시합니다. |
| `theme_color` | 페이지 배경 | 브라우저 막대 색입니다. `"#hex"`, `{light: "#hex", dark: "#hex"}`, 또는 `false`. |
| `viewport_fit` | `cover` | `auto`면 휴대폰 노치를 피해 페이지를 그립니다. [접근성](accessibility.ko.md#설정) 참고. |
| `preload` | 없음 | 글꼴처럼 먼저 받을 파일을 `{href, as, type}` 목록으로 적습니다. |
| `scripts` | 없음 | `script:`나 `element`(위젯)로 지정된 페이지에서만 불러오는 자체 JS 모듈입니다. [위젯](../recipes/figures/widgets.ko.md) 참고. |
| `loading` | `false` | `true`면 자체 스크립트용 스피너·스켈레톤 스타일을 모든 페이지에 불러옵니다. |
| `showcase` | 꺼짐 | `{enabled: true, style: bar, starter:, docs_url:, use_url:}`: 데모 빌드에 문서 링크 바·알약을 띄웁니다. [쇼케이스](../reference/showcase.ko.md) 참고. |

### 내비게이션과 읽기 UX

| 키 | 기본값 | 하는 일 |
|---|---|---|
| `nav` | `main` | `_data/nav/` 메뉴 파일입니다. `items:`가 있으면 그룹이 됩니다. |
| `sidebar` | `auto` | `doc` 페이지 사이드 메뉴입니다. `auto`(그룹 있을 때), `true`, `false`를 받습니다. |
| `tabs_sync` | `false` | **1.13** `group:`이 같은 탭을 함께 바꿉니다. `page`는 탭 이름까지, `true`는 다음 페이지 선택까지 유지합니다. [탭](../components/index.ko.md#탭) 참고. |
| `heading_anchors` | `false` | **1.7** `true`면 문서와 글의 `##`·`###` 제목 끝에 자기 링크를 붙입니다. |
| `zoom` | `false` | **1.13** `true`면 독립 사진·스크린숏을 스크립트 없이 팝오버로 크게 봅니다. [그림](../components/index.ko.md#그림) 참고. |
| `lists` | 없음 | `{link_chips: true, titled_items: true}`면 링크 목록은 칩으로, `**제목**:`은 제목 항목으로 바꿉니다. |
| `view_transitions` | `true` | **1.11** 헤더·사이드바를 유지하며 페이지 전환을 부드럽게 합니다. 동작 줄이기 설정을 존중합니다. |
| `back_to_top` | `false` | `true`면 모든 페이지 끝에 맨 위로 링크를 붙입니다. |
| `reading_progress` | `false` | **1.13** `true`면 상단에 CSS 전용 읽기 진행 막대를 그립니다. [읽기 진행 표시](accessibility.ko.md#읽기-진행-표시) 참고. |
| `content_visibility` | `false` | **1.13** `true`면 긴 페이지의 화면 밖 섹션 그리기를 지연합니다. [긴 페이지](performance.ko.md#긴-페이지) 참고. |
| `external_links` | 없음 | `new_window: true`면 외부 링크를 새 창에서 엽니다. [새 창으로 여는 링크](#새-창으로-여는-링크) 참고. |
| `link_preview` | `false` | **2.9** `true`면 `search*.json`을 재사용해 `doc` 내부 링크의 호버/포커스 팝오버를 표시합니다. |
| `backlinks` | `false` | **1.24** `true`면 JS 없이 빌드 시점 내부 역링크 목록을 표시합니다. |
| `backlinks_graph` | `false` | **2.9** `true`면 최대 24노드 방사형 SVG 그래프(`backlinks: true` 필요), **2.13** `"global"`은 120노드 필터 가능 그래프를 띄웁니다. |
| `doc_reading_time` | `false` | **2.8** `true`면 `doc` 페이지에 읽기 시간을 표시합니다(한국어 보정 포함). 제목·요약 바로 뒤에 배치합니다(**2.12**). |
| `page_actions` | `true` | 복사·Markdown 보기 메뉴입니다. AI 열기 링크(**2.8**, **2.17** `gemini`·`grok`)와 단축 링크 복사(**2.14**)를 지원합니다. |
| `versions` | 없음 | **1.20** 버전별 문서(`{current, list, switcher, noindex_older, search_older}`)와 버전별 내비게이션·검색 범위입니다. |

### 코드, 수식, 다이어그램, 차트

| 키 | 기본값 | 하는 일 |
|---|---|---|
| `code_theme` | `theme` | 코드 블록 색입니다. 테마 색(`theme`)이나 GitHub 색(`github`)을 고릅니다. [코드 색](customize.ko.md#코드-색) 참고. |
| `code_annotations` | `false` | **2.15** JS 없는 코드 줄 표시(`++`, `--`, `highlight`, `focus`)입니다. 제목·단어(**2.16**), 시작 번호(**2.17**), 접기(**2.18**) 지원. [코드 주석](../recipes/docs/code-annotations.ko.md) 참고. |
| `code_line_numbers` | `false` | **2.16** 펜스 코드 블록용 선택형 JS 없는 CSS 줄 번호입니다. [코드 주석](../recipes/docs/code-annotations.ko.md) 참고. |
| `code_run` | `false` | **2.10** `allow-scripts` 샌드박스 iframe에서 실행하는 선택형 JS 콘솔 실행기입니다(시간 제한·중지 제어 포함). |
| `mermaid` | 꺼짐 | 브라우저에서 ```` ```mermaid ```` 블록을 그립니다. [로더](../recipes/figures/loaders.ko.md#내장-로더) 참고. |
| `diagrams` | `{dir: /assets/diagrams/, dark: true, source: details}` | [정적 다이어그램](../recipes/figures/math-diagrams.ko.md#정적-다이어그램)의 경로, 다크 쌍, 원본 표시 여부를 정합니다. |
| `math` | 꺼짐 | KaTeX로 수식을 렌더링하거나 `mode: static`으로 `_data/math`의 MathML을 출력합니다. [정적 수식](../recipes/figures/math-diagrams.ko.md#정적-수식) 참고. |
| `chart` | 꺼짐 | `{enabled: true, src:, integrity:}`: 표 앞 `chart:<type>` 줄을 Chart.js 차트로 바꿉니다. [차트](../recipes/figures/charts.ko.md) 참고. |
| `embed_consent` | `false` | **1.11** `true`면 임베드를 동의 링크로 바꿔 클릭할 때만 프레임을 불러옵니다. |

### 검색, AI 에이전트, 탐색

| 키 | 기본값 | 하는 일 |
|---|---|---|
| `search` | 없음 | 헤더 검색, `headings`, 언어별 샤드, `hybrid: true` 오프라인 BM25F·벡터 검색, (**2.23**) 선택형 무쿠키 `zero_endpoint` 설정입니다. [검색](../recipes/search.ko.md) 참고. |
| `ai_search` | 꺼짐 | **2.5** 선택형 BYO Ask-AI 파사드입니다(HTTPS `endpoint`, 초기 요청 없음). **2.21**에서 `palette`, `stream`(SSE/NDJSON), `allow_origins`를 추가했습니다. [AI 검색](../recipes/standards/ai-search-and-playground.ko.md) 참고. |
| `webmcp` | `false` | **1.14** 실험적 선택형 WebMCP 검색 도구 속성입니다. 필터·구독·API 폼(**2.7**)과 이중 바인딩(**2.13**)을 지원합니다. |
| `twins` | 스텁 | 페이지 Markdown 사본 발행 방식입니다. `source`는 front matter 없는 원본을 씁니다. [AI 에이전트](agents.ko.md) 참고. |
| `llms` | 기본 | **1.8** `llms.txt`, `llms-full.txt`, 섹션 샤드(`group_by: nav`, `shards:`, `optional:`, `false`), (**2.23**) 기본 `--llms-budget` 토큰 상한(`budget:`) 설정입니다. [llms.txt](agents.ko.md#llmstxt) 참고. |
| `aliases` | 없음 | 에이전트용 추가 URL입니다. `md: true`는 `/<page>.md`, `html: true`는 `/<page>.html` 리다이렉트입니다. [URL 별칭](agents.ko.md#url-별칭) 참고. |
| `marketplace` | 없음 | **1.14** Static Agent Marketplace 생성기 설정(`source`, `input`, `base`, `pages`, `site_url`, `version`, `license`, `lock`)입니다. [마켓플레이스](agents.ko.md#static-agent-marketplace) 참고. |
| `robots` | 없음 | **1.14** `{image_preview: large}` 같은 사이트 전체 스니펫 기본값입니다. [스니펫 제어](#스니펫-제어) 참고. |

### SEO, 피드, 언어

| 키 | 기본값 | 하는 일 |
|---|---|---|
| `seo` | `true` | `false`면 내장 canonical, `hreflang`, Open Graph 태그를 끕니다. |
| `hreflang` | `seo`를 따름 | `true`면 `seo: false`여도 `hreflang` 링크를 유지합니다(`jekyll-seo-tag` 병용). |
| `schema` | `url`이 있으면 켜짐 | JSON-LD 구조화 데이터입니다. **2.0**부터 `strict` 기본값이 `true`이며 마이그레이션 중 `strict: false`를 쓸 수 있습니다. [구조화 데이터](structured-data.ko.md) 참고. |
| `og_image` | 없음 | **1.7** 링크 미리보기 기본 이미지(경로 또는 `{path, alt, width, height}`)입니다. 페이지 `image:`나 히어로 이미지가 우선합니다. |
| `feed` | `/feed.xml`이 있으면 켜짐 | **1.13** Atom 피드(또는 팟캐스트 RSS)를 모든 페이지 head와 블로그 목록에 연결합니다. `layout: feed` 페이지가 필요합니다. |
| `archive` | 없음 | `{tags: /tags/, categories: /categories/}` 같은 태그·카테고리 URL입니다. [글과 아카이브](../reference/api.ko.md#글과-아카이브) 참고. |
| `blog` | 없음 | `per_page` 같은 블로그 설정입니다. [블로그와 뉴스](../layouts/blog-news/index.ko.md#설정) 참고. |
| `authors` | `true` | `false`면 글·카드 바이라인을 숨깁니다. `_data/authors.yml` 데이터는 유지됩니다. |
| `news` | 없음 | 첫 화면 `sections:` 같은 뉴스 설정입니다. [블로그와 뉴스](../layouts/blog-news/index.ko.md#설정) 참고. |
| `languages` | 없음 | `[en, ko]` 같은 사이트 언어 코드입니다. `hreflang`(필요: `url:`)과 언어 메뉴에 쓰입니다. |
| `full_languages` | 없음 | 모든 페이지를 번역하는 언어 목록입니다. `modootoday-check --i18n-pages`가 누락을 알립니다. |
| `language_switcher` | 없음 | 언어 메뉴를 `header`(지구본 버튼) 또는 `footer`(언어 목록)에 표시합니다. |
| `translation_lag` | `false` | **1.14** `source_rev`가 `_data/source_revs.yml`보다 오래된 번역 페이지에 안내를 표시합니다. [사이트 번역하기](translate-site.ko.md) 참고. |
| `records` | 없음 | `_data` 파일 항목마다 페이지를 하나씩 생성합니다. [생성 페이지](../recipes/generated-pages.ko.md) 참고. |
| `banner` | 없음 | **1.7** 전체 공지 막대입니다. `{text, url, link}`, `release: latest`, `release: {version, url}`을 받습니다. |

### 피드백, 댓글, 분석, 개인정보

| 키 | 기본값 | 하는 일 |
|---|---|---|
| `doc_feedback` | `false` | **2.17** JS·추적 없는 선택형 문서 피드백 바(`true` 또는 `{repo, labels, url}`)입니다. 페이지별 `doc_feedback: false`로 숨깁니다. |
| `feedback` | 꺼짐 | **1.7** 하단 피드백 줄(`issues`, `helpful`, `discuss`, `labels`)입니다. **2.8** HTTPS `endpoint:`·`comment:` JSON 피드백을 지원합니다. |
| `comments` | 꺼짐 | **1.16** 클릭-투-로드 `giscus` 댓글(CSP 예외 필요), **2.14** 무스크립트 `bluesky`·`mastodon`을 지원합니다. [CSP](../recipes/csp.ko.md#댓글) 참고. |
| `analytics` | 꺼짐 | **2.2** 쿠키 없는 선택형 분석(`plausible`, `umami`, `cloudflare`)입니다. 외부 HTTPS는 SRI `integrity`가 필요합니다. [분석](../recipes/standards/analytics-forms-preview.ko.md) 참고. |
| `indieweb` | 꺼짐 | **2.5** 선택형 `fediverse_creator`, HTTPS `webmention`, `h_card: true` 설정입니다. [IndieWeb](../recipes/media/indieweb-slides-and-charts.ko.md) 참고. |
| `subscribe` | 없음 | `{action: https://…}`: `c: subscribe` 양식이 구독 요청을 보낼 주소입니다. |
| `edit_url` | 없음 | **1.7** "이 페이지 편집" URL 접두사(`/`로 끝남) 또는 GitHub Pages 저장소 기반 `auto`입니다. |
| `build_link` | `false` | **1.7** `true`면 빌드 커밋을 GitHub 커밋 링크로 표시합니다. |

### 빌드, 캐시, CSP, PWA, 인쇄

| 키 | 기본값 | 하는 일 |
|---|---|---|
| `build` | `false` | **2.6** 선택형 이중 트랙 빌드 엔진(`index`, `nav_cache`, `diff_cache`, `markdown`, `transport`, `strict`)입니다. [대규모 가이드](../recipes/standards/print-academic-and-scale.ko.md#4-이중-트랙-빌드-엔진과-네이티브-워크스페이스) 참고. |
| `asset_version` | `theme` | `?v=` 캐시 무효화 방식입니다. `theme`, `build`, `hash`(**2.0** ESM, **2.2** CSS), 또는 `false`. [성능](performance.ko.md#버전-붙은-자산-url) 참고. |
| `csp` | 없음 | `strict`면 초기 테마 스크립트를 인라인 대신 외부 파일로 불러옵니다. |
| `pwa` | 끔 | **1.7** 설치형 매니페스트와 오프라인 워커(`enabled: true\|kill`, `precache`, `shortcuts`, `screenshots`, **1.20** `push`)입니다. [PWA](../recipes/pwa.ko.md) 참고. |
| `print` | `false` | **1.7** 인쇄 시트입니다. 맵 형식으로 `size`/`footer`(**1.21**), PDF 버튼(**1.22**), `header`/`pdf: true`(**1.23**)를 켭니다. [인쇄 마이그레이션](../recipes/print-migration.ko.md) 참고. |

`modootoday-check`가 모든 키를 검사합니다. 안정 이름 전체 목록은 [공개 API](../reference/api.ko.md)에 있습니다.

### 몇몇 키 자세히

- `color_scheme`: `auto-dark`·`auto-light`는 전환 버튼을 유지하고 선택을 기억합니다. `light`·`dark`는 버튼을 숨깁니다. 시작 색은 HTML에 바로 적혀 깜빡임이 없습니다.
- `components`: `lists`, `bleed`, `terminal`, `visual`, `filter`, `table`, `table-stack`, `showcase`는 항상 등록되며 쓰는 페이지에만 연결됩니다. 목록을 줄일 때 정적 SVG 전환을 쓰면 `figure` 옆에 `figure-svg`와 `diagram`을 함께 남기세요.
- `nav`: 이전·다음 링크는 메뉴 순서를 따릅니다. `_data/nav/` 파일이 없으면 `_data/navigation.yml`, `header_pages`, 최상위 페이지(최대 100개) 순으로 대신 읽습니다. `nav: false`는 자동 목록을 끕니다.
- `sidebar`: 64rem 미만에서는 본문 위 접이식 메뉴가 됩니다. front matter `sidebar: false`로 한 페이지에서만 숨깁니다.
- `page_actions`: Markdown 버전이 있는 페이지에 표시되며, `modootoday.print` 활성 시 PDF 버튼과 단축 링크 데이터 존재 시 단축 링크 복사(**2.14**)를 더합니다. 아예 빼려면 `components`에서 `page-actions`를 제외하세요.
- `tokens`, `tokens_dark`: 값은 인라인 `<style>`에 출력됩니다. 엄격한 CSP에서는 [토큰 브리지](customize.ko.md#토큰-브리지)를 씁니다.
- `site_css`, `preload`: `site_css`는 테마 시트와 같은 `?v=`를 받습니다. `preload`는 `{href, as}`(`font`, `image`, `style`, `script`, `fetch`) 형식이며 글꼴·fetch에 `crossorigin`을 붙입니다.
- `scripts`: 사이트 경로 기반 `{src, css, preload, element}` 목록입니다. `element`는 하이픈이 든 소문자 이름(`mt-` 제외)이며 `c: widget`·`widget:`으로 배치합니다.
- `aliases`: `modootoday-stubs --aliases`로 스텁을 생성하고 `modootoday-check --aliases`로 확인합니다. `twins: source`와는 `md`를 함께 쓸 수 없습니다.
- `records`: 세트마다 `{data, key, dir, permalink, layout, title, description, facts, labels, body, lang}`를 받고 `modootoday-stubs --records`로 생성합니다.
- `schema`: `publisher`, `search_url`, `layouts`, `faq` 설정을 받습니다.
- `languages`: 헤더 사이트 제목이 해당 언어 홈(`/<lang>/`)으로 연결됩니다.
- `lists`: 일반 섹션과 페이지에서 링크 목록을 `ul.mt-chips`로, `**제목**:` 항목을 제목 항목으로 바꿉니다.
- `heading_anchors`: JS 없이 `##`·`###` 제목 끝에 `a.mt-anchor`를 추가합니다. `c:` 섹션 제목은 바꾸지 않으며 `components` 목록을 줄일 때 `anchor`를 유지하세요.
- `language_switcher`: 번역본이나 언어 홈으로 연결합니다. JS 없이 열리고 `menu.js`가 키보드·외부 클릭 닫기를 더합니다. 언어가 둘 미만이면 숨깁니다.
- `logo`, `favicon`: `brand`는 `currentColor`로 라이트·다크를 따릅니다. 사용자 로고는 장식용(`alt=""`)이며, `brand` 파비콘은 SVG·32px PNG·Apple 터치 아이콘을 연결합니다.
- `header`: 30rem(480px) 미만에서 `logo`가 있으면 아이콘만 표시하되 스크린 리더용 이름은 유지합니다.
- `diagrams`: ```` ```mermaid ```` 펜스마다 `diagrams:` 항목을 하나씩 둡니다. `dark: false`는 단일 SVG, `source: none`은 HTML에서 펜스를 뺍니다.
- `mermaid`, `math`: `{enabled, src, integrity}`를 받으며 블록이 있는 페이지에만 불러옵니다. KaTeX는 자체 호스팅용 `base:`와 인라인 `$…$`용 `inline: true`를 지원하며, `mode: static`은 JS 없이 `_data/math/`의 MathML(인라인 포함, **2.13**)을 출력합니다.
- `chart`: 고정 URL·SRI `integrity`의 Chart.js 4를 쓰며 차트가 있는 페이지에만 불러옵니다. `src`가 없으면 표 그대로 남습니다.
- `banner`, `loading`: `banner`는 건너뛰기 링크 아래에 놓입니다. `loading` 시트는 스피너·스켈레톤을 쓰는 페이지에서 자동으로 불러옵니다.
- 문서 사이트 적용 기능: 이 사이트는 `search.palette`, `schema.strict`, `layout: speculation-rules`를 켜 두고 있습니다.

## 새 창으로 여는 링크

새 창으로 열기는 선택 사항입니다. 링크별 또는 외부 링크 전체(`url:`로 시작하지 않는 링크)에 켤 수 있습니다.

```yaml
# _config.yml: 외부 링크 전체
modootoday:
  external_links:
    new_window: true
    icon: true        # false면 화살표를 숨깁니다
```

```yaml
# 링크마다: 메뉴, 카드, 버튼, 링크 카드, 디렉터리 항목, 요금제 버튼, 푸터 링크
- {title: "상태 페이지", url: "https://status.example.com", new_window: true}
- {title: "포럼", url: "https://forum.example.com", target: _blank}
```

```markdown
[릴리스 노트](https://github.com/modootoday/jekyll-theme-modootoday/releases "new-window")
```

이런 링크에는 `target="_blank"`, `rel="noopener noreferrer"`, CSS 화살표, `aria-describedby`로 읽히는 현지화 안내가 붙습니다. 스크립트가 없어 엄격한 CSP에서도 동작하며, 링크에 `new_window: false`를 적으면 개별 해제됩니다.

## 헤드와 SEO

`url:`을 설정하면 플러그인 없이 모든 페이지에 canonical과 Open Graph 태그가 들어갑니다. 홈 페이지와 사이트 제목과 같은 페이지는 제목을 한 번만 출력하고, 나머지는 "페이지 · 사이트"로 표시합니다.

`languages:`와 `url:`을 함께 설정하면 `hreflang` 링크가 생성됩니다. 글(post)은 `ref:`·`translation_key:` 또는 파일 이름으로 짝을 짓고, `og:locale`은 지역 코드(`en_US`, `ko_KR`)를 씁니다.

GitHub Pages는 `url`을 자동으로 채웁니다. 사이트맵은 `jekyll-sitemap`을 쓰거나, 플러그인 없이 상호 `hreflang`과 `noindex` 제외가 필요하면 `layout: sitemap` 스텁(`sitemap.xml`)을 두세요.

```yaml
url: https://example.github.io
modootoday:
  languages: [en, ko]
  edit_url: https://github.com/OWNER/REPO/edit/main/docs/
plugins: [jekyll-remote-theme, jekyll-sitemap]
```

피드백 줄은 선택형 맵을 받습니다.

```yaml
modootoday:
  feedback:
    issues: auto        # 또는 https://github.com/OWNER/REPO/issues, 또는 false
    helpful: true       # true 또는 false; issues가 필요합니다
    discuss: https://github.com/OWNER/REPO/discussions
    labels: [docs, feedback]
```

각 링크는 미리 채워진 GitHub 양식을 열며 클릭 전에는 요청을 보내지 않습니다. 레이블은 권한이 있을 때만 적용됩니다.

`edit_url: auto`, `build_link: true`, `feedback.issues: auto`는 `site.github`를 읽습니다. GitHub Pages 밖에서는 `jekyll-github-metadata`를 쓰거나 `github:` 맵을 직접 설정하세요. 명시한 `edit_url`은 항상 `auto`보다 우선합니다.

```yaml
github:
  repository_url: https://github.com/OWNER/REPO
  source:
    branch: main
    path: /docs  # 저장소 루트는 /
  build_revision: 0123456789abcdef0123456789abcdef01234567  # build_link용 전체 커밋 SHA
  latest_release:  # banner: {release: latest}용
    tag_name: v1.2.0
    html_url: https://github.com/OWNER/REPO/releases/tag/v1.2.0
```

`jekyll-seo-tag`를 쓰려면 `seo: false`로 두고 `_includes/head-custom.html`에 `seo` 태그를 넣으세요. `last_modified_at:`은 [`modootoday-stubs --last-modified`](#git으로-마지막-수정일-기록)로 찍을 수 있습니다. 이동 경로 첫 항목은 홈 페이지 `short_title:` 또는 `title`입니다. 엄격한 CSP는 [CSP](../recipes/csp.ko.md)를 참고하세요.

### 스니펫 제어

front matter `robots:`로 검색 스니펫 규칙을 정합니다. `noindex: true`와 합쳐 `<meta name="robots">` 하나만 출력하며, 검색 엔진이 문서로 밝힌 지시어만 허용합니다.

- 불리언: `noindex`(또는 `index: false`), `nofollow`, `noimageindex`, `notranslate`, `indexifembedded`, `none`, `all`, `nosnippet`, `noarchive`
- 한도와 날짜: `max_snippet`(`0` 없음, `-1` 무제한), `max_image_preview`(`none`, `standard`, `large`), `max_video_preview`(초, `-1` 무제한), `unavailable_after`(날짜)

Google AI 개요와 AI 모드도 같은 지시어를 따릅니다. `modootoday-check`는 `noai`처럼 문서화되지 않은 키를 보고합니다.

```yaml
---
title: Release notes
robots: {max_snippet: 160, max_image_preview: large, unavailable_after: 2027-06-30}
---
```

폴더 단위는 `defaults:`, 사이트 전체는 `modootoday.robots.image_preview`를 씁니다. 특정 섹션만 스니펫에서 빼려면 `sections:` 항목에 `nosnippet: true`를 적으세요. 본문 밖 테마 UI에는 이미 `data-nosnippet`이 붙어 있습니다.

### 요약과 출처

답변 엔진과 빠르게 훑어보는 독자를 위한 front matter 키입니다.

- `summary:`는 지원 레이아웃(`doc`, `detail`, `directory`, `reference`, `course`, `book`, `changelog`, `glossary`, `roadmap`, `feature`, `download`, `pricing`, `legal`, `status`) 헤더 아래에 한 줄 요약을 표시합니다. JSON-LD `abstract`와 Markdown 버전 첫 인용 줄로도 쓰입니다.
- `sources:`는 페이지 끝에 번호가 매겨진 출처 목록(`{title, url}` 또는 문자열)을 출력합니다. JSON-LD `citation`과 Markdown 버전 출처 절에도 들어갑니다. 뉴스 기사는 기존 끝 메모에 유지됩니다.

두 값은 텍스트로 이스케이프되며 본문에 이미 있으면 중복 출력하지 않습니다. `modootoday-check`는 `summary:` 300자 초과나 잘못된 `sources:` 항목을 경고합니다.

```yaml
---
title: Install the theme
summary: Add the gem to your Gemfile, set theme in _config.yml and build; GitHub Pages users set remote_theme instead.
sources:
  - {title: GitHub Pages dependency versions, url: "https://pages.github.com/versions/"}
  - {title: Install the theme, url: /guides/install/}
  - Jekyll documentation, "Themes", 2026
---
```

### robots.txt와 AI 크롤러

사이트 루트에 `layout: robots`를 쓴 `robots.txt` 스텁을 두면 front matter로 파일을 생성합니다. `ai:`는 AI 크롤러 정책을 고릅니다.

| `ai:` 정책 | 막는 크롤러 |
| --- | --- |
| `allow-all`(기본값) | AI 크롤러를 따로 막지 않습니다. |
| `block-training` | 학습 크롤러: `GPTBot`, `ClaudeBot`, `Google-Extended`, `Applebot-Extended`, `CCBot`, `meta-externalagent`, `Amazonbot`, `Bytespider`, `AI2Bot`, `Webzio-Extended`. |
| `block-all-ai` | 학습 크롤러 및 AI 검색·사용자 요청 크롤러: `OAI-SearchBot`, `ChatGPT-User`, `Claude-SearchBot`, `Claude-User`, `PerplexityBot`, `Perplexity-User`, `meta-externalfetcher`, `Amzn-SearchBot`, `Amzn-User`. |

사용자 요청 기반 가져오기는 운영사 정책상 `robots.txt`를 따르지 않을 수 있습니다. Googlebot과 Applebot은 막지 않습니다. `disallow:`에는 제외 경로를, `sitemaps:`에는 사이트맵 URL(`jekyll-sitemap` 사용 시 기본 `/sitemap.xml`, 끄려면 `false`)을 적고, 본문 내용은 끝에 덧붙습니다.

```yaml
---
layout: robots
ai: block-training
usage_ai_training: true
content_usage: {train_ai: "n", search: "y"}
schemamap: /schemamap.xml
disallow: [/drafts/]
---
```

**AI 사용 선호 설정:** `modootoday.robots`는 `bing_grounding`(`allow`, `disallow`, `disallowextended`)과 `bing_training`(`disallow`)도 지원합니다. `layout: robots`는 `block-training`·`block-all-ai`에서 기본적으로 `User-agent: __usage_ai-training`을 출력하며(`usage_ai_training:`으로 제어), IETF `content_usage:`와 NLWeb용 `schemamap:`도 지원합니다.

크롤러는 호스트 루트(`https://example.com/robots.txt`)만 읽습니다. `OWNER.github.io/REPO/` 프로젝트 사이트는 사용자 지정 도메인을 쓰거나 루트 사이트 `robots.txt`에 각 프로젝트 사이트맵을 등록하세요.

### IndexNow

[IndexNow](https://www.indexnow.org/documentation)로 Bing, Yandex, Seznam, Naver 등 참여 엔진(Google 제외)에 변경된 URL을 바로 알릴 수 있습니다. 8~128자 키(영문·숫자·`-`)를 정해 루트에 `<키>.txt`(`layout: indexnow`) 스텁을 두세요. 파일 이름이 그대로 키 값이 되므로 어긋나지 않습니다.

키는 공개 값이며 호스트 제어 권한만 증명합니다. `modootoday-check`는 파일 이름을 검증하고 하위 폴더 키, 중복 키, `keyLocation`이 필요한 `baseurl` 환경을 경고합니다.

```yaml
---
layout: indexnow
---
```

GitHub Pages는 알림을 직접 보내지 못하므로 GitHub Actions 배포 뒤에 변경 URL을 전송하는 작업을 붙이세요. 이름 변경 시 이전 URL도 함께 보내며 비밀 값은 필요 없습니다.

```yaml
  indexnow:
    needs: deploy
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0                # the whole push range, not only the last commit
      - name: Ping IndexNow with the pages this push changed
        env:
          SITE: https://example.com     # your url:, at the host root
          KEY: 3f9c2a7e5b1d4c8a         # the key file's name; public by design
        run: |
          set -euo pipefail
          # The push's previous head, from the event; first push (all zeros), a force push or a manual run: the last commit.
          base=$(jq -r '.before // empty' "$GITHUB_EVENT_PATH")
          if ! git cat-file -e "$base^{commit}" 2>/dev/null || ! git merge-base --is-ancestor "$base" HEAD; then
            base=$(git rev-parse -q --verify HEAD~1 || git hash-object -t tree /dev/null)
          fi
          # A page's URL from its text on stdin (LF or CRLF): its permalink: (translations set one), else its path ($1), pretty style.
          url_of() {
            local p
            p=$(tr -d '\r' | sed -E -n -e '1{/^---$/!q;}' -e '2,/^---$/{/^permalink:/{s/^permalink:[[:space:]]*//;s/[[:space:]]+#.*$//;s/[[:space:]]*$//;s/^(["'\''])(.*)\1$/\2/;p;q;};}')
            [ -n "$p" ] || p=/$(printf '%s' "${1%.md}" | sed -E 's#(^|/)index$#\1#; s#[^/]$#&/#')
            case $p in *:*) ;; *) printf '%s\n' "$p" ;; esac
          }
          skip() { case /$1 in */_*|/README*) return 0 ;; esac; return 1; }
          git -c core.quotePath=false diff --name-status -M --diff-filter=AMR "$base" HEAD -- '*.md' \
            | while IFS=$'\t' read -r st a b; do
                # A renamed page: the old URL too, so engines drop it.
                case $st in R*) skip "$a" || git show "$base:$a" | url_of "$a"; a=$b ;; esac
                skip "$a" || url_of "$a" < "$a"
              done > paths.txt
          # Percent-encode what a URL cannot hold as is; an existing %XX stays, a bare % becomes %25.
          urls=$(jq -R -s -c --arg site "$SITE" 'split("\n") | map(select(. != "") | gsub("%(?![0-9A-Fa-f]{2})"; "%25") | gsub("(?<c>[^A-Za-z0-9._~!$&()*+,;=@/%-])"; .c | @uri) | $site + .) | unique' paths.txt)
          if [ "$urls" = "[]" ]; then echo "no page changed"; exit 0; fi
          jq -n -c --arg host "${SITE#https://}" --arg key "$KEY" --argjson urls "$urls" '{host: $host, key: $key, urlList: $urls}' > body.json
          curl -sS --fail-with-body -X POST https://api.indexnow.org/indexnow \
            -H 'Content-Type: application/json; charset=utf-8' --data-binary @body.json
```

`200`·`202` 응답은 접수 성공입니다. `403`은 키 파일 누락·불일치, `422`는 호스트 외부 URL을 뜻합니다. `baseurl` 프로젝트 사이트는 JSON에 키 파일의 전체 URL을 담은 `"keyLocation"`을 추가하세요.

### git으로 마지막 수정일 기록

`last_modified_at:`은 "마지막 수정" 표시, 글 바이라인, `article:modified_time`, JSON-LD `dateModified`, 사이트맵 `lastmod`에 쓰입니다. GitHub Pages는 git을 실행하지 않으므로 `modootoday-stubs`로 소스에 기록하세요.

```sh
bundle exec modootoday-stubs . --last-modified --write
git commit -am "chore: stamp last_modified_at"
```

추적되는 각 페이지·글·컬렉션 문서에서 다른 줄을 바꾼 최신 커밋 작성일을 기록합니다. `last_modified_at: false`와 `layout: redirect` 페이지는 건너뜁니다. CI의 `--last-modified --check`는 전체 이력(`fetch-depth: 0`)이 필요합니다.

## 언어

단계별 안내는 [사이트 번역하기](translate-site.ko.md)를 보세요. 이 절은 전체 레퍼런스입니다.

UI 문자열은 `_data/i18n/<lang>.yml`에, 번역 페이지는 원문 옆이나 `<lang>/`에 둡니다.

```yaml
language: 한국어
site_title: 모두의오늘 테마   # 헤더, <title>, og:site_name, JSON-LD 이름. 없으면 site.title
callout: {note: 참고, tip: 팁, important: 중요, warning: 경고, caution: 주의}
tabs: {label: 설치 방법}
status: {available: 사용 가능, partial: 일부 구현, planned: 계획}
skip: 본문으로 건너뛰기
```

기본 문구는 23개 언어로 내장되어 있습니다(en, zh-CN, zh-TW, ja, ko, tr, ru, vi, th, de, es, fr, uk, pl, pt-BR, ar, fa, id, it, el, ml, ur-Latn, ro). 지역 코드가 없으면 기본 언어로(`pt`→pt-BR, `zh`→zh-CN), 그 외는 영어로 대체됩니다.

문구 우선순위는 다음과 같습니다.

1. 사이트 `_data/i18n/<lang>.yml` (키 단위)
2. 테마 내장 언어 카탈로그
3. 영어

확장자는 `.yml`을 쓰세요(`.yaml`은 거부됨). 카탈로그 복사와 검사는 다음 명령으로 합니다.

```sh
modootoday-check . _site --i18n-init=ko   # optional: copy the theme's ko.yml to edit
modootoday-check . _site --i18n           # unknown keys and placeholder mismatches
```

- **사용자 언어:** 영어 카탈로그 키로 `_data/i18n/<code>.yml`을 만들고 `languages`에 추가하세요. RTL 언어는 자동으로 `dir="rtl"`이 붙습니다(`ur-Latn` 제외).
- **파일 배치:** 원문 옆(`guides/start.ko.md`, `lang: ko`, `permalink: /ko/guides/start/`) 또는 폴더(`ko/guides/start.md`, `defaults` 범위 지정)에 둡니다.
- **언어 홈:** 기본 언어를 제외한 모든 언어에 `/<lang>/` 홈(`index.<lang>.md` 또는 `<lang>/index.md`)이 있어야 언어 메뉴 링크가 깨지지 않습니다.
- **경로가 다른 번역 짝:** 같은 `ref:`를 붙이면 `hreflang`과 언어 메뉴가 서로 연결됩니다. include에서는 `modootoday/link.html`의 `ref=`로 현재 언어 URL을 얻습니다.
- **누락·지연 검사:** `full_languages` 설정 후 `modootoday-check . _site --i18n-pages`를 실행하면 누락 번역과 오래된 `source_rev:`를 경고합니다(`--strict`로 실패 처리). 글·레코드·`/404.html`은 제외됩니다.
- **사이트별 레이블:** 탭 목록 이름은 언어 카탈로그의 `tabs.label`에 적으세요.
- **자체 include:** `modootoday/t.html`에 `key="nav.label"`을 넘겨 같은 우선순위로 문구를 가져올 수 있습니다.

## 컴포넌트 레지스트리

선택 파일 `_data/components.yml`이 있으면 검사기가 `sections:` 매개변수를 검증합니다.

```yaml
features: {params: {cols: {allowed: [2, 3, 4], required: false}, badge: {allowed: [bottom], required: false}}}
tabs: {i18n: [tabs.label]}
cta: {}
```
