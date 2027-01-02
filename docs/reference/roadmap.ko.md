---
lang: ko
permalink: /ko/reference/roadmap/
translation_of: true
source_rev: sha256:1de3c8104cdc
nav_order: 50
title: 로드맵
description: 테마가 지금 지원하는 것, 동작하는 환경과 버전, 다음에 계획한 작업의 주제를 정리합니다. 작업 진행은 저장소의 이슈에서 따라갈 수 있습니다.
last_modified_at: 2027-01-02T06:11:34+00:00
---
# 로드맵

## 지금 지원하는 것

### 핵심 기능

- [컴포넌트](../components/index.ko.md) 페이지의 모든 컴포넌트를 라이트·다크 모드로 지원합니다.
- [공개 API](api.ko.md)의 모든 레이아웃(`doc`, 페이지 셸, 디렉터리, 상세, 마케팅, 블로그·뉴스, 문서 확장, 문서)을 제공합니다.
- GitHub Markdown 그대로인 콘텐츠 규칙(`md-components v1`)과 안정된 [공개 API](api.ko.md)를 유지합니다.
- 기본 canonical·`hreflang`·Open Graph 태그, 선택형 Atom/RSS/JSON 피드와 사이트맵, 엄격한 [CSP](../recipes/csp.ko.md)를 지원합니다.
- 30개 언어 로캘, 언어 선택기, RTL 문자([RTL 키친싱크](../components/kitchen-sink-rtl.md)), 한·영·일 문서를 제공합니다.
- 5가지 프리셋([프리셋](../guides/customize.ko.md#프리셋)), 3가지 색 입력([브랜드 토큰](../recipes/brand-tokens.ko.md#색-입력-세-가지)), 14개 스타터 사이트([스타터 사이트](../guides/install.ko.md#스타터-사이트))를 제공합니다.
- AI용 Markdown 사본, `llms.txt`와 섹션 샤드, Static Agent Marketplace, WebMCP, MCP 서버 레시피, 탐색 레이아웃(`api-catalog`, `agent-card`, `mcp-card`, `bot-auth`, `security-txt`, `tdmrep`)을 지원합니다.
- 정적 다이어그램, 정적·인라인 MathML 수식, 표 기반 차트, 위젯([그림과 위젯](../recipes/figures/index.ko.md)), [생성 페이지](../recipes/generated-pages.ko.md)를 지원합니다.
- 언어별 헤더 검색, `Cmd/Ctrl+K` 명령 팔레트, 선택형 하이브리드 검색, Track B Pagefind 연동([검색](../recipes/search.ko.md))을 지원합니다.
- 오프라인 설치형 사이트([PWA](../recipes/pwa.ko.md)), 웹 푸시, 버전별 문서, 인쇄·교재·논문 스타일, 2패스 PDF 빌드([인쇄 마이그레이션](../recipes/print-migration.ko.md))를 지원합니다.
- 제목 앵커, 피드백 줄, 무추적 `doc_feedback`, 읽기 진행 막대, 이미지 확대, `content_visibility`, 동기화 탭, 링크 미리보기, 로컬·전체 역링크 그래프를 제공합니다.

### 최근 릴리스

- **`2.25.0`:** 네이티브 Rust `--theme-shell` 스타터 전체 패리티(마케팅 6종·기본 `detail` 및 5종·디렉터리 별칭 6종·전역 `hero:`/`hero.image`)와 선택형 루프백 전용 `serve --studio` 실시간 JSON/SARIF/SSE 진단.
- **`2.24.0`:** 다국어 OpenAPI SDK 스니펫 고도화(인증·헤더 플레이스홀더, Python 리터럴, Ruby `QUERY`), `openapi-controls.js` 분리(휘발성 `apikey-query` 인증, 편집 가능 본문, 응답 복사, cURL 마스킹), OpenAPI 3.1/3.2 `webhooks:` 전체 렌더링, `--openapi-diff=OLD:NEW` 호환성 비교 CLI, 표준 라이브러리 `--resume=FILE` JSONResume v1.0.0 변환기.
- **`2.23.1`:** 선언형 `src/assets/*.yml`을 도메인별 `registry/{sheets,sections,scripts,fixed}.html`로 투영하고 Liquid 맵 사전 계산과 정적 ESM 의존성 자동 추출 적용.
- **`2.23.0`:** `registry/fixed.html` 분리, `stubs/`·`check/build/`·`check/layouts/`·`render/tests/` 디렉터리 분산, 다중 CLI 플래그·CSS 변수 필터가 적용된 `--doc-drift`/`--freshness`, 선언형 `modootoday.llms.budget`, GitHub Actions(`cache@v6`, `upload-artifact@v7`, `download-artifact@v8`) 정렬, 선택형 무쿠키 `modootoday.search.zero_endpoint`(`search/zero.js`).
- **`2.22.0`:** 공용 Ask-AI 클라이언트(`ai/client.js`)와 지연 팔레트 RAG, `openapi-try` 확장(`servers[]`, 경로/쿼리 매개변수, Body/Headers 전환), 공용 `Migrate::Walker`(`--check`, `--copy-assets`) 및 Hugo·Astro Starlight·Obsidian 어댑터, `init/profiles.rb`, CodeQL `#50` 수정, `doc-drift.yml.erb` 버전 고정, 무쿠키 엣지 AI/MCP/검색 무결과 분석(`worker-analytics.mjs`, `<edge-analytics-report>`), 정적 `<section-builder>`, Rust `--theme-shell` 패리티(`directory`, `archive`, `changelog`, `roadmap`), 타입 SSE CSS HMR.
- **`2.21.0`:** 테마 사용자 지정기 v2(DTCG `2025.10` 내보내기, `#hash` 공유 URL, WCAG 대비 배지, 헤더·검색 미리보기), `openapi-try` v2(휘발성 인증, cURL 마스킹, JSON 트리, 지표, 순수 Markdown 스키마 트리), 선택형 검색 팔레트 Ask-AI 스트리밍(`ai_search.palette`, `stream`, `allow_origins`), 재사용 PR doc-drift 워크플로, 네이티브 `--theme-shell` `home`·`hub`·`blog`·`news` 패리티, 다중 플랫폼 `--import=` 마이그레이터(MkDocs·Just the Docs·Chirpy·Docusaurus), 오프라인 `modootoday-init` CLI.
- **`2.20.0`:** 조건부 `showcase` 스타일시트 분리(`modootoday-components.css` 약 886 B gzip 절감), 무의존성 HTML/SVG/JS 축소기 및 Brotli q11/Gzip L9 사전 압축 생성기, 네이티브 `--minify-html` 빌드 옵션, 루프백 `.br`/`.gz` 협상(`Vary: Accept-Encoding`), 순수 Liquid 4.0.4 `image-dims`, Playwright CI 캐시·재시도 강화.
- **`2.19.1`:** 레이아웃 전역 `image_dims` 자동 주입 및 스타터 히어로 배너 크기 보강(zero-CLS).
- **`2.19.0`:** `url:` 보유 상단 그룹 1클릭 직행 링크, 간결한 README 요약 표, CSP 안전 문서 SVG 3종, 경량 EN/KO/JA 문서, 자동 문서 비대화 린트.
- **`2.18.0`:** 무스크립트 `[!code collapse]` 블록, diff·접기 영역 정리 복사, 외부 링크 중복 `rel` 수정, HTML5 중복 속성 검사, MCP 캐시 힌트와 약한 `ETag`/`304`, CSS `reading-flow`·`::target-text`, 단독 셸 패리티.
- **`2.17.0`:** `c: tabs` 내 `[!code title:...]` 지원, 무스크립트 `[!code start:N]` 시작 줄 번호, `gemini`·`grok` AI 열기 링크, 선택형 무추적 `doc_feedback`, 단독 정적 컴포넌트 완전 패리티, 오프라인 A2A JWS 검증, 엄격한 MCP 에지 검증.
- **`2.16.0`:** 선택형 무스크립트 `code_line_numbers`·`[!code title:...]`·`[!code word:...]`, 단독 패리티와 단축 링크 정리, RFC 9842 압축 사전 헤더, A2A JCS/JWS 검증, `--ide` 스키마 생성, CSS 캐러셀, Chicago CSL 인용.
- **`2.15.0`:** 선택형 구문 보존 `code_annotations`, 추가 단독 `c:` 섹션과 단축 링크 리디렉션, 선언형 에지 헤더, 선택형 `layout: bot-auth`(RFC 9421 JWKS), MCP Apps `ui://` 메타데이터.

### 이전 릴리스

- **`2.14.x`:** OpenAPI 3.2 `QUERY`·스트리밍 명세, A2A Agent Card v1.0, 무스크립트 Bluesky·Mastodon 댓글, 결정론적 `--shortlinks`(`s/<id>/`), 32개 로캘 전역 역링크, `c: filetree` 터치 크기·인라인 수식 수정.
- **`2.13.0`:** 자동 이미지 크기(`--image-dims`), `css: compact`, 범용 `summary:`·`sources:`, MCP `2026-07-28`·SEP-2640, WebMCP 이중 바인딩, 접이식 `c: filetree`, 전체 역링크 그래프, 인라인 정적 MathML.
- **`2.12.0`:** `doc_reading_time` 배치 개선, 기본 Pages 호환 `SKILL.md.txt`, PDF 소유권 가드, `--aaa` 스타터 점수표.
- **`2.11.0`:** `robots.txt`의 `content_signal`, `layout: tdmrep`, SARIF 2.1.0 감사, 오프라인 Int8 검색 벡터, 테마 스킬 생성, 사전 컴파일 CSS 번들, 30개 언어 JS 레이블.
- **`2.10.0`:** 오프라인 하이브리드 검색(BM25F + 선택형 벡터), 샌드박스 JS `code_run`, SEP-1649 `mcp-card`, `--code-lint`·`--doc-drift`, 단독 피드·자산 출력.
- **`2.9.0`:** `api-catalog`, `agent-card`, SEP-1649 서버 카드, `--llms-budget`, 에지 Markdown 협상 템플릿, `link_preview`, `backlinks_graph`, 확장된 단독 미리보기 크롬.
- **`2.8.0`:** `rsl`, `json-feed`, `mcp-card`, `open_in` AI 링크, HTTPS 피드백 엔드포인트, `doc` 시리즈 정보, 한국어 읽기 시간 보정, 루프백 SSE 라이브 리로드.
- **`2.7.0`:** 네이티브 구문 강조, `flat_urls` 샤딩, 언어별 검색 샤드, `watch`, 네이티브 설치 CLI, 프롬프트 제거 복사, `--freshness`, `--eject`, MCP Skills, 확장된 WebMCP 폼.
- **`2.6.0`:** 사전 계산 색인, 페이지·출력 캐시, 병렬 검사(`--jobs=N`), 선택형 서명 네이티브 FFI/CLI 아카이브를 갖춘 이중 트랙 빌드(`modootoday.build`).
- **`2.5.0`:** 컴포넌트 콜로케이션 완료, BYO `ai_search`, API 플레이그라운드 v2, JSON Schema `2020-12`, 개발 오버레이, 연합, 버전 스냅샷, `indieweb`, `layout: slides`, 대화형 차트.
- **`2.0.0–2.4.0`:** 구 Sass 파셜 경로 제거, `strict-schema`·DTCG `2025.10` 기본화, 검색 모듈 분리, Sveltia CMS, Pagefind, 쿠키 없는 분석, Worker `/mcp`, OpenAPI·GraphQL·AsyncAPI, BibTeX·`.ipynb` 도구 추가.

## 호환성

- 테마가 동작하는 환경은 [설치 > 요구 사항](../guides/install.ko.md)에 있습니다.
- 공개 API의 변경은 [변경 이력](changelog.ko.md)에 있고, 사이트에서 바꿀 것은 [마이그레이션과 업그레이드](../guides/upgrade.ko.md)에 있습니다.

## 다음

다음에 계획한 작업이며 순서는 약속하지 않습니다. 새 컴포넌트와 옵션은 기존 사이트를 깨뜨리지 않고 추가됩니다.

- 이후 마이너 릴리스에서는 스타터 프리셋 전반의 시각 회귀 기준선, 편집기 스키마 힌트, 자동 접근성 검사를 확장할 예정입니다.
- 기본 GitHub Pages가 코드 줄 표시 속성을 지원하고 스크립트 없는 탭이 WAI-ARIA 키보드 동작을 만족하기 전까지 ```` ```diff ```` 블록과 점진적 `tabs.js`를 유지합니다.
