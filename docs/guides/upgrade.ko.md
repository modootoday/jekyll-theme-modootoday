---
lang: ko
permalink: /ko/guides/upgrade/
translation_of: true
source_rev: sha256:d61bea12cd55
nav_order: 30
title: 마이그레이션과 업그레이드
description: 다른 Jekyll 테마에서 사이트를 옮기는 방법, 기존 프로젝트에 테마를 도입하는 방법, 버전 사이에서 업그레이드할 때 바꿀 점을 단계별로 설명합니다.
sections:
  - from-another-theme
  - adopting
  - markdown-twins
  - from-jekyll-seo-tag
  - upgrading
  - {name: release-history, c: details}
last_modified_at: 2027-01-02T03:19:45+00:00
---
# 마이그레이션과 업그레이드

## 다른 테마에서

1. `theme:` 또는 `remote_theme:`을 이 테마로 바꾸고([설치](install.ko.md) 참고) 버전을 고정합니다.
2. `_config.yml`에서 `layout: doc`을 기본값으로 두거나, 기존 레이아웃을 유지하고 필요한 부분만 include로 불러옵니다.
3. 페이지 본문은 그대로 둡니다. GitHub 알림, 표, 코드 블록은 그대로 동작하며, 이식성이 없는 HTML·Liquid는 `modootoday-check`가 알려 줍니다.
4. 색과 글꼴은 CSS 선택자를 덮어쓰는 대신 `modootoday.tokens`로 옮깁니다.
5. `jekyll build`와 `modootoday-check SRC _site`를 실행해 보고된 항목을 고칩니다.

`jekyll new`(minima) 사이트는 `gem "minima"`를 `gem "jekyll-theme-modootoday"`로 바꾸고 `bundle install`을 실행한 뒤 [설치](install.ko.md)의 `sass: silence_deprecations` 설정을 추가하세요. GitHub Pages에서는 대신 `remote_theme` 두 줄을 씁니다.

`layout: page`는 `doc`의 별칭이며, 홈 페이지는 글 목록을, 최상위 제목 페이지는 헤더 메뉴를 채웁니다. `modootoday-check`가 검사하도록 `.markdown` 파일은 `.md`로 바꾸세요.

흔한 대응: just-the-docs `layout: default` → `layout: doc`, `include note.html` → `> [!NOTE]`, HTML 배지 → `` `status:available` `` 코드 스팬.

## 기존 프로젝트에 도입하기

| 방법 | 쓸 때 | 업데이트 |
|---|---|---|
| gem (`theme:`) | 사이트에 `Gemfile`이 있을 때(Jekyll 4 또는 `github-pages`) | `bundle update jekyll-theme-modootoday` |
| `remote_theme:` | `Gemfile` 없는 기본 GitHub Pages | `@vX.Y.Z` 태그 변경 |
| 복사해 넣기 | 레이아웃을 수정해야 하거나 의존성을 추가할 수 없을 때 | 릴리스 태그에서 테마 폴더를 복사하고 업데이트를 직접 병합 |

태그로 고정한 gem이나 `remote_theme:`을 권합니다. 복사해 넣으면 기준 버전을 기록해야 하며 수정한 파일의 자동 업그레이드와 검사기 보장을 잃습니다.

## Markdown 버전

Markdown 버전은 스텁 파일, 플러그인, 소스 모드 중 하나로 만들며, 방식을 바꿔도 본문은 바뀌지 않습니다. 세 방식 비교는 [AI 에이전트](agents.ko.md)를 참고하세요.

## jekyll-seo-tag에서 옮기기

1. `plugins:`와 `Gemfile`에서 `jekyll-seo-tag`를 빼고 `_includes/head-custom.html`에서 `seo` 태그를 지웁니다.
2. `modootoday:`에서 `seo: false`·`hreflang: true`를 빼고 직접 쓴 중복 alternate 링크를 지웁니다.
3. 브라우저 막대 색은 `modootoday.theme_color`로 정하고([설정](configuration.ko.md) 참고) 중복 `theme-color` 태그를 지웁니다.
4. `twitter:card`만 자동 출력됩니다. `twitter:site`가 필요하면 `_includes/head-custom.html`에 직접 추가하세요.
5. 다시 빌드하고 `modootoday-check SRC _site`로 경고가 사라졌는지 확인합니다.

## 업그레이드

건너뛰는 버전의 `CHANGELOG.md`를 읽고, 안정 이름은 [공개 API](../reference/api.ko.md)에서 확인하세요. 업그레이드 뒤에는 사이트를 빌드하고 `modootoday-check . _site --strict`를 실행하세요.

아래는 최신 릴리스부터 정리한 목록이며, 이전 릴리스와 전환 안내는 [릴리스 이력](#릴리스-이력)에 접어 두었습니다.

| 이전 | 이후 | 할 일 |
|---|---|---|
| 2.24 | 2.25 | `~> 2.25`(`@v2.25.0`)로 고정합니다. 비파괴 Rust `--theme-shell` 스타터 패리티(마케팅 6종·상세 6종·디렉터리 별칭 6종·전역 `hero:`/`hero.image`)와 선택형 루프백 `serve --studio`. |
| 2.23 | 2.24 | `~> 2.24`(`@v2.24.0`)로 고정합니다. 비파괴 API 포털·CV 확장: SDK 스니펫 고도화, `openapi-controls.js`, OpenAPI 3.1/3.2 `webhooks:` 전체 렌더링, `--openapi-diff=OLD:NEW`, `--resume=FILE`. |
| 2.23.0 | 2.23.1 | `~> 2.23.1`(`@v2.23.1`)로 고정합니다. 비파괴 내부 리팩터링: 선언형 `src/assets/*.yml`에서 도메인별 `registry/{sheets,sections,scripts,fixed}.html`을 자동 투영하고 Liquid 맵을 사전 계산하며 정적 ESM 의존성을 자동 추출합니다. |
| 2.22 | 2.23 | `~> 2.23`(`@v2.23.0`)로 고정합니다. 비파괴 구조 정리: `registry/fixed.html` 분리, 포화 디렉터리 해소, `--doc-drift`/`--freshness`/`llms.budget` 정비, Actions v6/v7/v8 정합성, 선택형 `search.zero_endpoint`. |
| 2.21 | 2.22 | `~> 2.22`(`@v2.22.0`)로 고정합니다. 비파괴 업데이트: Ask-AI 클라이언트 통합·팔레트 RAG, `openapi-try` 확장, 공용 마이그레이터 워커·Hugo/Starlight/Obsidian 어댑터, `init` 프로필, 무쿠키 엣지 분석, Section Builder, Rust 레이아웃 패리티, CSS HMR SSE. |
| 2.20 | 2.21 | `~> 2.21`(`@v2.21.0`)로 고정합니다. 사용자 지정기 v2, `openapi-try` v2, Ask-AI 팔레트, doc-drift 워크플로, 네이티브 레이아웃, 마이그레이터, `modootoday-init` 추가(비파괴). |
| 2.19 | 2.20 | `~> 2.20`(`@v2.20.0`)로 고정합니다. 비파괴 압축·네이티브 축소·CI 강화이며 페이지 수정이 필요 없습니다. |
| 2.18 | 2.19 | `~> 2.19`(`@v2.19.0`)로 고정합니다. `url:` 보유 상단 그룹이 1클릭 직행 링크로 바뀌며 비파괴 문서·린트 개선입니다. |
| 2.17 | 2.18 | `~> 2.18`(`@v2.18.0`)로 고정합니다. 비파괴 수정·추가이며 페이지 수정이 필요 없습니다. |
| 2.16 | 2.17 | `~> 2.17`(`@v2.17.0`)로 고정합니다. 비파괴 추가이며 페이지 수정이 필요 없습니다. |
| 2.15 | 2.16 | `~> 2.16`(`@v2.16.0`)로 고정합니다. 비파괴 추가이며 페이지 수정이 필요 없습니다. |
| 2.14 | 2.15 | `~> 2.15`(`@v2.15.0`)로 고정합니다. 비파괴 추가이며 페이지 수정이 필요 없습니다. |

- **2.25:** 네이티브 Rust `--theme-shell` 패리티를 마케팅 6종(`brand`, `contact`, `download`, `feature`, `links`, `pricing`), 기본 `detail` 및 5종(`project`, `case-study`, `job`, `event`, `episode`), 디렉터리 별칭 6종(`events`, `integrations`, `jobs`, `portfolio`, `sponsors`, `team`), 전역 `hero:`(`hero.image` 포함)로 확장하고, 선택형 루프백 전용 `jekyll-modootoday serve --studio` 실시간 JSON/SARIF/SSE 진단을 추가합니다.
- **2.23.1:** 수동 파이프 테이블을 선언형 `src/assets/{sheets,sections,scripts,fixed}.yml`로 옮기고 `script/assets/registry-build`(정적 ESM `deps` 자동 추출)를 추가하며, `mt_context_sheets`와 `mt_section_sheets`를 빌드 시 사전 계산해 CSS 빌드 시 JS 행을 읽지 않도록 분리합니다.
- **2.23:** 미사용 `_mta_fixed` 행을 `_includes/modootoday/assets/registry/fixed.html`로 분리하고 포화된 코드 디렉터리 4곳을 해소하며, `--doc-drift`·`--freshness` 루트/CSS 변수 오탐 수정, 선언형 `modootoday.llms.budget`, GitHub Actions(`cache@v6`, `upload-artifact@v7`, `download-artifact@v8`) 정렬, 선택형 무쿠키 `modootoday.search.zero_endpoint`(지연 `search/zero.js`)를 추가합니다.
- **2.22:** 공용 `ai/client.js`·팔레트 지연 RAG, `openapi-try` 확장(`servers[]`, 파라미터, Body/Headers), 공용 `Migrate::Walker`(`--check`, `--copy-assets`)와 Hugo·Starlight·Obsidian 어댑터, `init/profiles.rb`, CodeQL `#50` 수정, `doc-drift.yml.erb` 고정, 무쿠키 엣지 분석(`worker-analytics.mjs`, `<edge-analytics-report>`), 정적 `<section-builder>`, Rust 레이아웃 패리티, CSS HMR SSE를 추가합니다.
- **2.21:** 테마 사용자 지정기 v2(DTCG `2025.10` 내보내기, `#hash` 공유 링크, WCAG 대비 배지, 헤더·검색 미리보기), `openapi-try` v2(휘발성 인증, cURL 마스킹, JSON 트리, 응답 지표, 순수 Markdown 스키마 트리), 선택형 검색 팔레트 Ask-AI 스트리밍(`ai_search.palette`, `stream`, `allow_origins`), 재사용 PR doc-drift 워크플로, 네이티브 `--theme-shell` `home`·`hub`·`blog`·`news` 패리티, 다중 플랫폼 `--import=` 마이그레이터(MkDocs·Just the Docs·Chirpy·Docusaurus), 오프라인 `modootoday-init`을 추가합니다.
- **2.20:** `showcase` CSS를 `modootoday-components.css`에서 조건부 로드로 분리해 약 886 B gzip을 확보하고, 선택형 `script/assets/minify-site.mjs`·`script/assets/precompress.mjs`(Brotli q11·결정론적 Gzip L9), 네이티브 `--minify-html` 및 루프백 `.br`/`.gz` 제공(`Vary: Accept-Encoding`), 순수 Liquid 4.0.4 `image-dims.html` 슬라이싱, Playwright CI 브라우저 캐시·재시도를 추가합니다.

- **2.19:** `url:`과 `items:`를 함께 둔 상단 메뉴가 1클릭 직행 링크(모바일 시트 제목도 클릭 가능)로 열리며 `url:`이 없거나 `false`인 그룹은 드롭다운을 유지합니다. README 요약 표, CSP 안전 정적 SVG 3종, 내부 ADR 제거·문서 경량화, 자동 문서 비대화 린트를 추가합니다.
- **2.18:** 외부 링크 중복 `rel` 속성을 고치고 HTML5 중복 속성 검사를 추가합니다. 무스크립트 `[!code collapse]` 블록, diff·접기 영역 정리 복사, MCP 캐시 힌트와 약한 `ETag`/`304`, 점진적 CSS `reading-flow`·`::target-text`, 단독 셸의 `webmcp`·`doc_feedback`·`open_in` 패리티를 더합니다.
- **2.17:** `c: tabs` 내 `[!code title:...]` 지원, 무스크립트 `[!code start:N]` 시작 줄 번호, `gemini`·`grok` AI 열기 링크, 선택형 무추적 `doc_feedback`, 단독 정적 컴포넌트 완전 패리티, 오프라인 A2A JWS 검증, 엄격한 MCP 에지 요청 검증을 추가합니다.
- **2.16:** 선택형 무스크립트 `code_line_numbers`, `[!code title:...]`, `[!code word:...]`, 단독 `pricing`·`linkcards`·`params`·`gallery`·단축 링크 정리 패리티, RFC 9842 압축 사전 헤더, A2A JCS/JWS 검증, `--ide` 스키마 생성, CSS 캐러셀, Chicago CSL 인용을 추가합니다.
- **2.15:** 선택형 구문 보존 `code_annotations`(`++`, `--`, `highlight`, `focus`), 단독 `filetree`·`details`·`quote`·`cta`·`timeline`과 단축 링크 리디렉션, 선언형 에지 헤더, 선택형 `layout: bot-auth`(RFC 9421 JWKS), MCP Apps `ui://` 메타데이터를 추가합니다.

## 릴리스 이력

아래 항목을 눌러 이전 릴리스 버전 고정, 요약, 마이그레이션 안내를 펼칠 수 있습니다.

### 이전 2.x 릴리스 (2.0–2.14)

| 이전 | 이후 | 할 일 |
|---|---|---|
| 2.13 | 2.14 | `~> 2.14`(`@v2.14.0`)로 고정합니다. 비파괴 추가이며 페이지 수정이 필요 없습니다. |
| 2.12 | 2.13 | `~> 2.13`(`@v2.13.0`)로 고정합니다. 비파괴 추가이며 페이지 수정이 필요 없습니다. |
| 2.11 | 2.12 | `~> 2.12`(`@v2.12.0`)로 고정합니다. 비파괴 수정·스타터 점수표이며 페이지 수정이 필요 없습니다. |
| 2.10 | 2.11 | `~> 2.11`(`@v2.11.0`)로 고정합니다. 비파괴 표준·패리티 개선이며 페이지 수정이 필요 없습니다. |
| 2.9 | 2.10 | `~> 2.10`(`@v2.10.0`)로 고정합니다. 선택형 추가이며 페이지 수정이 필요 없습니다. |
| 2.8 | 2.9 | `~> 2.9`(`@v2.9.0`)로 고정합니다. `.well-known/` 스텁 사용 시 `include-hidden-files: true`를 확인하세요. |
| 2.7 | 2.8 | `~> 2.8`(`@v2.8.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 2.6 | 2.7 | `~> 2.7`(`@v2.7.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 2.5 | 2.6 | `~> 2.6`(`@v2.6.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 2.4 | 2.5 | `~> 2.5`(`@v2.5.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 2.3 | 2.4 | `~> 2.4`(`@v2.4.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 2.2 | 2.3 | `~> 2.3`(`@v2.3.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 2.1 | 2.2 | `~> 2.2`(`@v2.2.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 2.0 | 2.1 | `~> 2.1`(`@v2.1.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 1.24 | 2.0 | `~> 2.0`(`@v2.0.0`)로 고정합니다. 아래 호환성 변경 체크리스트를 확인하세요. |

- **2.14.1:** `c: filetree` 토글 터치 크기(WCAG 2.2 SC 2.5.8), 인라인 정적 `$...$` 수식 렌더링, 이미지 크기 계산의 상대 `../` 경로 해석을 고칩니다.
- **2.14:** OpenAPI 3.2 `QUERY`·스트리밍 `itemSchema`, A2A Agent Card v1.0, 무스크립트 Bluesky·Mastodon 댓글, 결정론적 `--shortlinks`(`s/<id>/`), 32개 로캘 전역 역링크 레이블, 단독 이미지 크기 연동을 추가합니다.
- **2.13:** `--image-dims`, `css: compact`, 범용 `summary:`·`sources:`, MCP `2026-07-28`·SEP-2640, WebMCP 이중 바인딩, 접이식 `c: filetree`, `backlinks_graph: global`, 인라인 정적 MathML, 초기 단독 컴포넌트 섹션을 추가합니다.
- **2.12:** `doc_reading_time` 위치를 제목·요약 뒤로 정리하고, 기본 Pages 호환 `SKILL.md.txt`, PDF 소유권 가드, `--aaa` 스타터 점수표를 추가합니다.
- **2.11:** `layout: robots`의 `content_signal`, `layout: tdmrep`, SARIF 2.1.0 출력, 오프라인 Int8 벡터 생성, 테마 스킬 생성, 사전 컴파일 CSS 번들, 30개 언어 JS 레이블을 추가합니다.
- **2.10:** 선택형 하이브리드 검색(BM25F + 선택형 벡터), 샌드박스 JS `code_run`, SEP-1649 `mcp-card`, `--code-lint`·`--doc-drift`, 단독 피드·자산 출력을 추가합니다.
- **2.9:** `layout: api-catalog`, `layout: agent-card`, SEP-1649 서버 카드, `--llms-budget`, 에지 Markdown 협상 템플릿, `link_preview`, `backlinks_graph`, 확장된 단독 미리보기 크롬을 추가합니다.
- **2.8:** `layout: rsl`, `layout: json-feed`, `layout: mcp-card`, `open_in` AI 링크, HTTPS 피드백 엔드포인트, `doc` 시리즈 메타데이터, 한국어 읽기 시간 보정, 루프백 SSE 라이브 리로드를 추가합니다.
- **2.7:** 네이티브 구문 강조, `flat_urls` 샤딩, 언어별 검색 샤드, `watch` 모드, 네이티브 설치 CLI, 프롬프트 제거 복사, `--freshness`, `--eject`, MCP Skills, 확장된 WebMCP 폼을 추가합니다.
- **2.6:** 사전 계산 색인, 페이지·출력 캐시, 병렬 검사(`--jobs=N`), 선택형 Sigstore 증명 네이티브 FFI/CLI 아카이브를 포함한 선택형 이중 트랙 빌드(`modootoday.build`)를 추가합니다.
- **2.5:** 컴포넌트 콜로케이션을 마치고 BYO `ai_search`, API 플레이그라운드 v2, JSON Schema `2020-12`, 개발 오버레이, 연합, 버전 스냅샷, `indieweb`, `layout: slides`, 대화형 차트, 30개 기본 로캘을 추가합니다.
- **2.4:** 컴포넌트 콜로케이션 확대, 점진적 `commandfor`·스크롤 마커, JSON·Markdown 감사 리포트, SSRF 안전 외부 링크 검사, 번역 지연 추적을 추가합니다.
- **2.3:** Cloudflare Worker `/mcp` 템플릿, OpenAPI 3.1 웹훅, GraphQL·AsyncAPI 생성기, BibTeX/CSL-JSON·`.ipynb` 변환기, 로컬 개발 서버 래퍼를 추가합니다.
- **2.2:** 선택형 Track B Pagefind 검색, CSS 콘텐츠 해싱, 쿠키 없는 분석(`plausible`, `umami`, `cloudflare`), HTTPS 폼 검증, 샌드박스 코드 미리보기를 추가합니다.
- **2.1:** Sveltia CMS 스키마 생성, 다국어 OpenAPI 샘플과 클릭 실행 파사드, stdio Docs MCP 서버, 정적 테마 커스터마이저를 추가합니다.
- **2.0 (호환성 변경):** 구 Sass 파셜 경로 37개를 제거하고, `strict-schema`와 DTCG `2025.10`을 기본값으로 전환하며, 검색 모듈 분리, 해시 ESM 매니페스트, CSS Anchor Positioning을 도입합니다.

### 1.x 릴리스 (1.0–1.24)

| 이전 | 이후 | 할 일 |
|---|---|---|
| 1.23 | 1.24 | `~> 1.24`(`@v1.24.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 1.22 | 1.23 | `~> 1.23`(`@v1.23.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 1.21 | 1.22 | `~> 1.22`(`@v1.22.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 1.20 | 1.21 | `~> 1.21`(`@v1.21.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 1.19 | 1.20 | `~> 1.20`(`@v1.20.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 1.18 | 1.19 | `~> 1.19`(`@v1.19.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 1.17 | 1.18 | `~> 1.18`(`@v1.18.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 1.16 | 1.17 | `~> 1.17`(`@v1.17.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 1.15 | 1.16 | `~> 1.16`(`@v1.16.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 1.14 | 1.15 | `~> 1.15`(`@v1.15.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 1.13 | 1.14 | `~> 1.14`(`@v1.14.0`)로 고정합니다. 페이지 수정이 필요 없습니다. |
| 1.12 | 1.13 | `~> 1.13`(`@v1.13.0`)로 고정합니다. 마케팅 제목은 `--mt-hero-title-size` 대신 `.mt-mk-head h1`을 지정하세요. |
| 1.11 | 1.12 | `~> 1.12`(`@v1.12.0`)로 고정합니다. |
| 1.10 | 1.11 | `~> 1.11`(`@v1.11.0`)로 고정합니다. |
| 1.9 | 1.10 | `~> 1.10`(`@v1.10.0`)로 고정합니다. |
| 1.8 | 1.9 | `~> 1.9`(`@v1.9.0`)로 고정합니다. |
| 1.7 | 1.8 | `~> 1.8`(`@v1.8.2`)로 고정합니다. |
| 1.6 | 1.7 | `~> 1.7`(`@v1.7.1`)로 고정합니다. |
| 1.5 | 1.6 | `~> 1.6`(`@v1.6.0`)로 고정합니다. |
| 1.4 | 1.5 | `~> 1.5`(`@v1.5.0`)로 고정합니다. 아래 1.5 스타일 안내를 보세요. |
| 1.3 | 1.4 | `~> 1.4`(`@v1.4.1`)로 고정합니다. |
| 1.2 | 1.3 | `~> 1.3`(`@v1.3.0`)로 고정합니다. |
| 1.0 또는 1.1 | 1.2 | `~> 1.2`(최신 `v1.2.x` 태그)로 고정합니다. |
| 1.0 이전 빌드 | 1.0 | `~> 1.0`(`@v1.0.0`)로 고정합니다. |

- **1.24:** Search v2(`fuzzy`, `synonyms`, 가중 랭킹, `facets`), 표준 라이브러리 OpenAPI 3.x 생성기, 빌드 시점 `backlinks`, `changelog-feed`, SAM `0.2.0-draft` 도우미, Trusted Types 감사를 추가합니다.
- **1.23:** 2패스 Chromium PDF 빌드, 표 캡션(`tables:`), 인쇄 머리글, 교재 표지 메타데이터, [인쇄 및 PDF 마이그레이션](../recipes/print-migration.ko.md) 체크리스트를 추가합니다.
- **1.22:** `modootoday.print` 활성 시 `page-actions`의 "인쇄 / PDF로 저장" 버튼, 스타터 발행 시 마켓플레이스 버전 동기화, 병렬 CI·Lighthouse 검사를 추가합니다.
- **1.21:** 인쇄 확장(`size`, `footer`, `print: workbook|paper`, 섹션 인쇄 제어, 펼침 인쇄)과 실제 PDF 검증을 추가합니다.
- **1.20:** 버전별 문서(`modootoday.versions`)와 선택형 BYO 웹 푸시(`modootoday.pwa.push`, `c: push`)를 추가합니다.
- **1.19:** `layout: security-txt`(RFC 9116), `layout: speculation-rules`, `view-transition-class`, WCAG 2.2 터치 크기 감사, Trusted Types 정리, `Cmd/Ctrl+K` 명령 팔레트를 추가합니다.
- **1.18:** Track A 스타터용 서명된 `modootoday-cli` 타볼, Track B 엄격 키 캐싱, 병렬 QA 샤딩을 제공합니다.
- **1.17:** 선택형 `--strict-schema`, 구 Sass 경로 경고, `exclusive:` 그룹핑, 표준 레지스트리를 추가합니다.
- **1.16:** `page-actions` 오프라인 저장/삭제, 빌드 타임 `c: contributors`, 클릭-투-로드 `giscus` 댓글을 추가합니다.
- **1.15:** `_data` 맵 레코드용 `list:`와 `marketplace_plugin:`·`marketplace_skill:` 자동 생성을 추가합니다.
- **1.14:** 언어별 검색 샤드, WebMCP, `modootoday.robots`, `nosnippet: true`, `llms` 샤드, `layout: sitemap`, 번역 지연 알림, NLWeb 레이아웃, Agent Marketplace 도구를 추가합니다.
- **1.13:** `radius-pill`·`radius-mark`, `layout: podcast-feed`, 확장 JSON-LD, 자동 `/feed.xml` 연결, 지역 `og:locale`, 글 `hreflang` 짝짓기를 추가합니다.
- **1.12:** `modootoday.color.accent` 기반 차트 계열 색·대비 검사, 홈·최소 셸 주요 동작 프리셋을 확장합니다.
- **1.11:** `modootoday.color`, `modootoday.preset`, `embed_consent`, 배타 펼침, 문서 간 뷰 전환, 고대비 포커스 링을 추가합니다.
- **1.9–1.10:** 14개 스타터 사이트를 라이브 데모가 있는 템플릿 저장소로 공개합니다.
- **1.8:** `modootoday.llms`(`group_by: nav`, `optional:`)와 `modootoday-check --twins`를 추가합니다.
- **1.7:** `modootoday.pwa`, `heading_anchors`, `edit_url: auto`, `build_link`, `feedback`, `banner`, `print: true`, 행사 티켓 맵, 활성 목차 추적을 추가합니다.
- **1.6:** 정적 다이어그램, 정적 수식, 표 기반 차트, 위젯, `showcase`, 중첩 JSON-LD 경고를 추가합니다.
- **1.5:** 평면 중립 스타일과 컴포넌트별 분할 CSS·ES 모듈 로딩을 도입합니다(아래 참고).
- **1.2–1.4:** `bleed:`, `reveal:`, `c: split` 시각 요소, `reference` 사이드바·패키지 표, 알림 변환을 추가합니다.

### 1.x에서 2.0으로 마이그레이션

본문 Markdown 규칙(`md-components v1`)은 바뀌지 않습니다. `1.24`에서 `2.0`으로 올릴 때 아래 변경 사항을 확인하세요.

1. **구 Sass 파셜 섀도잉 제거:** `core/chrome/`, `core/inline/`, `section/showcase/`, `section/structure/`의 파일은 [커스터마이즈](customize.ko.md#구-sass-파셜-경로-다음-메이저-마이그레이션-매핑표)의 매핑표를 따라 옮기세요.
2. **`strict-schema` 기본값 `true`:** 중첩 JSON-LD 오류를 고치거나 임시로 `--no-strict-schema`·`modootoday.schema.strict: false`를 쓰세요.
3. **DTCG `tokens-json` 기본값 `2025.10`:** 이전 형식이 필요하면 `--format=legacy`를 지정하세요.
4. **검색 모듈 분리와 해시 ESM:** `search.js`가 `chrome/search/` 아래 모듈을 불러옵니다. 콘텐츠 해시는 `modootoday.asset_version: hash`로 켭니다.
5. **diff 블록과 점진적 탭:** 기본 GitHub Pages가 줄 표시 속성과 스크립트 없는 ARIA 탭을 지원하기 전까지 ```` ```diff ```` 블록과 `tabs.js`를 유지합니다.
6. **1.0 이전 front matter 정리:** `sections:` 개수를 `##` 제목 수에 맞추고 `resume`·`links` 페이지의 `name:`을 `display_name:`으로 바꾸세요.

### 1.5의 모습과 로딩

1.5는 평면 중립 팔레트, 불투명 4rem 헤더, 그림자 없는 얇은 테두리, 굵기 600 제목, 줄 높이 1.75 본문, 컴포넌트별 분할 CSS·JS 로딩을 도입했습니다. 토큰 이름은 그대로이며 기본값만 바뀌었습니다.

1.4 색·크기·그림자를 유지하려면 `_sass/modootoday/_site.scss`에 아래 값을 넣고 `modootoday.theme_color: {light: "#ffffff", dark: "#0d1117"}`를 설정하세요.

```scss
// _sass/modootoday/_site.scss
$mt-overrides-base: (heading-weight: 650, line-height: 1.7, measure: 46rem, container: 76rem, header-height: 3.75rem,
  space-section: 3rem);
$mt-overrides: (
  foreground: #1f2328, card-foreground: #1f2328, accent-foreground: #1f2328, muted: #f6f8fa, accent: #eff2f5,
  muted-foreground: #59636e, status-planned: #59636e, code-comment: #59636e, border: #d1d9e0,
  shadow-sm: 0 1px 2px rgba(31, 35, 40, 0.06), shadow: 0 6px 20px -6px rgba(31, 35, 40, 0.16)
);
$mt-overrides-dark: (
  background: #0d1117, primary-foreground: #0d1117, foreground: #e6edf3, card-foreground: #e6edf3,
  accent-foreground: #e6edf3, muted: #1a212b, card: #1a212b, accent: #151b23, muted-foreground: #9198a1,
  status-planned: #9198a1, code-comment: #9198a1, border: #3d444d,
  shadow-sm: 0 1px 2px rgba(0, 0, 0, 0.3), shadow: 0 8px 24px -6px rgba(0, 0, 0, 0.5)
);
```

- `.mt-nav-flat` 선택자는 `.mt-nav-sheet`로, 제목 말줄임 규칙은 `.mt-site-name`으로 바꾸세요.
- 강조색으로 채운 주 버튼을 유지하려면 `:root { --mt-button-primary-bg: var(--mt-primary); --mt-button-primary-fg: var(--mt-primary-foreground); }`를 설정하세요.
- `assets/css/modootoday.scss`를 섀도잉했다면 규칙 중복 로딩을 막기 위해 갱신하거나 삭제하세요.
- 직접 연결한 스크립트는 `type="module"`과 새 `assets/js/modootoday/<group>/<name>.js` 경로를 써야 합니다.
