---
lang: ko
permalink: /ko/reference/roadmap/
translation_of: true
source_rev: sha256:c2660621cefe
nav_order: 50
title: 로드맵
description: 테마가 지금 지원하는 것, 동작하는 환경과 버전, 다음에 계획한 작업의 주제를 정리합니다. 작업 진행은 저장소의 이슈에서 따라갈 수 있습니다.
last_modified_at: 2026-12-29T01:37:02+00:00
---
# 로드맵

## 지금 지원하는 것

- [컴포넌트](../components/index.ko.md) 페이지의 모든 컴포넌트를 라이트·다크 모드로, 인라인 텍스트부터 페이지 섹션과 사이트 틀까지.
- [공개 API](api.ko.md) 목록의 모든 레이아웃: `doc`, 페이지 셸, 디렉터리 레이아웃, 상세 페이지, 마케팅 페이지, 블로그와 뉴스, 문서 확장, 문서.
- GitHub Markdown 그대로인 콘텐츠 규칙(`md-components v1`)과 안정된 [공개 API](api.ko.md).
- 기본으로 켜지는 canonical, `hreflang`, Open Graph 태그. 사이트맵과 피드는 플러그인을 추가하면 쓸 수 있습니다.
- 언어 선택기, 언어 목록의 모든 언어로 된 인터페이스 문구, 오른쪽에서 왼쪽으로 쓰는 문자([RTL 키친싱크](../components/kitchen-sink-rtl.md)).
- AI 에이전트가 읽는 Markdown 버전과 `llms.txt`([AI 에이전트](../guides/agents.ko.md)).
- 정적 그림으로 보여 주는 다이어그램, 수식, 차트와 직접 만든 인터랙티브 요소([그림과 위젯](../recipes/figures/index.ko.md)).
- 기본 GitHub Pages에서 데이터 파일로 만드는 페이지([생성 페이지](../recipes/generated-pages.ko.md))와 헤더 검색, 목록 필터([검색](../recipes/search.ko.md)).
- 엄격한 콘텐츠 보안 정책([CSP](../recipes/csp.ko.md)).
- 영어, 한국어, 일본어 문서.
- 키 하나로 사이트 전체의 모습을 바꾸는 프리셋 다섯 가지와 색 입력 세 가지(강조색, 중립색, 대비). [프리셋](../guides/customize.ko.md#프리셋)과 [브랜드 토큰](../recipes/brand-tokens.ko.md#색-입력-세-가지)을 참고하세요.
- 라이브 데모가 있는 템플릿 저장소인 스타터 열네 개([스타터 사이트](../guides/install.ko.md#스타터-사이트)).
- 설치해서 오프라인으로도 읽을 수 있는 사이트([설치할 수 있는 사이트](../recipes/pwa.ko.md)), 블로그·릴리스 피드, 릴리스 페이지와 다운로드 표.
- 제목 앵커 링크, 페이지 아래 링크(이 페이지 편집, 문제 신고, 피드백 질문), 인쇄용 스타일시트, 페이지 사이의 크로스페이드 전환.
- 검색 제어: 페이지별 `robots:` 지시문, AI 크롤러 정책을 고를 수 있는 `robots` 레이아웃, git 기록에서 찍는 `modootoday-stubs --last-modified`, `modootoday-check --rich-results`, `indexnow` 레이아웃, 핵심 먼저 보여 주는 `summary:` / `sources:`.
- 팟캐스트 RSS 피드(`layout: podcast-feed`), 접근성 선언문 레이아웃(`layout: accessibility`), 선택형 이미지 확대, 선택형 읽기 진행 막대, `content_visibility`, 동기화 탭 그룹(`tabs_sync`).
- 언어별 검색 샤드와 제목 앵커(`h2`/`h3`), 선택형 WebMCP(`document.modelContext`) 선언적·읽기 전용 도구 등록.
- 선택형 `llms-<section>.txt` 샤드, 상호 `hreflang` 링크를 포함한 Liquid 전용 `sitemap` 레이아웃, `source_rev` 기반 번역 지연 알림, Bing `ai-grounding`/`ai-training` 메타 제어, IETF `aipref` `content_usage`, NLWeb `schemamap` / `schema-feed`(`.jsonl`) 레이아웃.
- 정적 카탈로그, 결정론적 아카이브, 체크섬, 순서가 고정된 검색 링크를 발행하는 Static Agent Marketplace(`modootoday-marketplace`).
- `_data/agent_marketplace.json` 단일 원본 기반 레코드 생성과 마켓플레이스 사이트의 CI 드리프트 검사.
- `modootoday.pwa` 활성 시 페이지 동작 메뉴의 "오프라인에서 보기" / "오프라인 사본 삭제" 버튼.
- 빌드 타임 `c: contributors` 섹션과 저장소 수치(JS·런타임 네트워크 호출 없음), 자동 로드 임베드 차단 검사를 포함한 선택형 클릭-투-로드 `modootoday.comments`(`provider: giscus`) 댓글 파사드.
- 선택형 중첩 구조화 데이터 엄격 검사(`--strict-schema` / `modootoday.schema.strict`), 구 Sass 파셜 경로 전환 진단, diff 가독성과 Jekyll 4 라인 마크 훅 문서, `c: details`·`c: faq`·`c: accordion`의 선택형 `exclusive:` 그룹핑.
- Track A 스타터용 오프라인 Sigstore 번들 포함 `modootoday-cli` 릴리스 타볼 검증, Track B 워크플로용 엄격한 키의 `.jekyll-cache`, 병렬 `docs site QA` 샤딩과 320px 표 리플로우 반올림 수정, `1.x` 호환 스타일시트·히어로·읽기 진행 막대 검사.
- 선택형 `layout: security-txt`(RFC 9116), `layout: speculation-rules`(WICG JSON), 점진적 `view-transition-class`, WCAG 2.2 SC 2.5.8 터치 대상 크기 감사, 테마 스크립트의 Trusted Types 싱크 정리, 선택형 `Cmd/Ctrl+K` 명령 팔레트(`modootoday.search.palette: true`).
- 선택형 버전별 문서(`modootoday.versions`)의 Liquid 경로 매칭, 헤더·사이드바 전환기, 버전별 내비게이션, 구버전·미리보기 안내, `noindex_older`·검색 범위 제한. 그리고 조건부 `push-worker.js`와 RFC 8292 공개키 검사를 포함한 선택형 BYO 웹 푸시(`modootoday.pwa.push`, `c: push`).
- 선택형 인쇄 확장(`modootoday.print: {size: A4|Letter, footer}`, 페이지 `print: workbook|paper`, 섹션 `print: false|only|{break: none, page: landscape}`, 양식 지정 페이지의 `---` 쪽 자르기 및 `details`/FAQ 펼침 인쇄, `.mt-math`를 제외한 화면·인쇄 자동 번호)과 헤드리스 Chromium 실제 PDF 검사.
- `modootoday.print` 활성 시 페이지 도구 메뉴의 "인쇄 / PDF로 저장" 버튼(`print.js`, `data-mt-print-act`, `page_actions.print`, Markdown 버전이 없어도 동작, 엄격한 CSP 준수, 표시 메뉴 버튼의 키보드 탐색), 스타터 발행 시 마켓플레이스 `generator.version` 자동 동기화(`>= 1.22.0`), 병렬 CI 및 Lighthouse 예산 샤딩, 문서 사이트의 `search.palette`·`schema.strict`·`speculation-rules` 실제 적용.
- 선택형 2패스 헤드리스 Chromium PDF 빌드(`script/pdf/build-pdf.mjs`, 북마크 불일치 검사 및 `textContent` 전용 `[data-mt-pdf-toc]` 목차 채우기), 조건부 스타터 워크플로 PDF 단계(`>= 1.23.0`, `modootoday.print.pdf: true`, 조건부 `fonts-noto-cjk`), front matter 표 캡션(`tables:`, `mt-t` 카운터, `print.table`), 머리글(`modootoday.print.header`), 교재 표지 메타데이터(`edition`, `date`, `author`/`authors`), 자체 완결형 [인쇄 및 PDF 마이그레이션](../recipes/print-migration.ko.md) 체크리스트와 픽스처.
- 선택형 Search v2(`fuzzy`, `synonyms`, 가중 랭킹, `facets`), 표준 라이브러리 전용 OpenAPI 3.x 생성기(`modootoday-stubs --openapi`), 선택형 `script/media/{images,og-cards}.mjs`, 빌드 시점 `modootoday.backlinks`, 얇은 `layout: changelog-feed`, 선택형 SAM `0.2.0-draft` / Agent Skills Discovery `0.2.0` 도우미, `aipref` / `c2pa` 사이드카 검증, `QA_TT=1` Trusted Types 강제 감사, `docs/recipes/standards/`·`docs/recipes/media/` 레시피.
- `2.0.0` 정리: 구 Sass 파셜 경로 37개 제거(`modootoday-check` 오류), `strict-schema` 기본 `true`, DTCG `2025.10` 기본, `search.js` 모듈 분리(`loader`/`query`/`fuzzy`/`rank`/`facets`), 선택형 해시 기반 ESM 매니페스트(`asset_version: hash`), 콜로케이션 컴포넌트 투영 시범(`src/components/content/callout/`), 점진적 CSS Anchor Positioning.
- `2.1.0` DX와 AI/API: Sveltia CMS 스키마 생성기(`modootoday-stubs --cms=sveltia`), 다국어 OpenAPI `c: tabs` 샘플 및 클릭 실행 `openapi-try.js` 파사드, 무의존성 stdio Docs MCP 서버(`script/mcp/docs-mcp.mjs`)와 Cloudflare Worker `/mcp` 레시피, `docs/guides/tools/` 정적 엄격 CSP 테마 커스터마이저.
- `2.2.0` 확장과 마감: Track B 선택형 Pagefind(`modootoday.search.engine: pagefind`), 2차 `src/components/content/` 콜로케이션, CSS 자산 해싱(`script/assets/css-manifest.mjs`), 쿠키 없는 `modootoday.analytics`(`plausible` | `umami` | `cloudflare`), 정적 폼 HTTPS 검증, 샌드박스 클릭 실행 `code-preview.js`.
- `2.3.0` 에지 MCP, 다중 프로토콜 명세, 학술 출판, 로컬 DX: 배포 가능한 Cloudflare Worker `/mcp`(`script/mcp/worker-mcp.mjs`), OpenAPI 3.1 `webhooks`·상한 있는 로컬 `$ref`·예시와 GraphQL SDL·AsyncAPI(`--spec`), 표준 라이브러리 BibTeX/CSL-JSON·`.ipynb` 변환(`--academic`), 로컬 개발 래퍼(`script/dev/serve.rb`).
- `2.4.0` 콜로케이션, Baseline UI, 감사, 현지화: 3·4차 `src/components/`(`26/56`), 점진적 `commandfor`(`invoker.js`)·`::scroll-marker`(`@supports selector(...)` 미사용), `modootoday-check --report=json|md`, SSRF 방어 선택형 `--links --external`, `modootoday-stubs --translation-lag [--json]`.
- `2.6.0` 이중 트랙 빌드 엔진과 8-크레이트 네이티브 워크스페이스([가이드](../recipes/standards/print-academic-and-scale.ko.md#4-이중-트랙-빌드-엔진과-네이티브-워크스페이스)): 선택형 `modootoday.build`(`_data/build_index.json` 스키마 v1, `baseurl` 지원 `NavCache`, `DiffCache`, 페이지·포스트/컬렉션 문서 `OutputCache`, `TransformBridge`, `modootoday-stubs --precompute`, 파일 샤딩 `modootoday-check --jobs=N`)와 순수 Ruby gem 설치를 유지하는 선택형 8-크레이트 Rust 워크스페이스(`crates/jekyll-modootoday-*`, `transform` 및 9번째 C-ABI 심볼 `jekyll_modootoday_transform_html`, `SafeRoot` 디렉터리 캐시 + 직접 `write_all`, `rayon::join` + `global_digest` 생략, 병렬 `scan.rs`, `build --baseurl --flat-urls`, `audit --baseurl=PREFIX`) 및 3타깃(`linux-x86_64`, `linux-arm64`, `macos-arm64`) Sigstore 증명 릴리스 아카이브.
- `2.7.0` 네이티브 DX, 구문 강조, 규모 샤딩, 저작 UX: 순수 안전 Rouge 호환 Rust 하이라이터, `flat_urls` 디렉터리 샤딩(`--shard-depth=1|2`), 언어별 Search v2 샤드(`search*.json`), `jekyll-modootoday watch`, `jekyll-modootoday-native` CLI(`install`/`doctor`/`path`), 병렬 `push` 테스트를 포함한 4타깃 릴리스 매트릭스(`+ windows-x86_64`), `serve.rb --native`, 셸 프롬프트 제거 복사·줄 바꿈 전환·`.mt-code-terminal`·구문 대비 테스트, `modootoday-check --freshness[=DAYS]`, `modootoday-stubs --eject=<ns>/<id>|list`, MCP Skills(`skills/list`, `skill://`), 확장된 선언형 WebMCP 폼, 명령 팔레트 `<mark>` 스니펫 및 빠른 동작.
- `2.8.0` 표준, 피드백 UX, 문서 시리즈, 네이티브 미리보기 서버: `layout: rsl`(RSL 1.0) + `robots.html` `license:`, `layout: json-feed`(JSON Feed 1.1), `layout: mcp-card`(`.well-known/mcp.json`), `modootoday.page_actions.open_in`(`claude`/`chatgpt`/`perplexity`), 추적 없는 `modootoday.feedback.endpoint` + `comment:`(`feedback.js`), `doc` `series:`/`series_order:` + `doc_reading_time`(`ko` 분당 400자), 25개 언어 순수 안전 Rust 하이라이터, Tier-3 `--theme-shell` 엄격 CSP HTML 셸, `/__mt_reload` SSE 라이브 리로드를 갖춘 루프백 `jekyll-modootoday serve`.
- `2.9.0` 에이전트 탐색, 에지 협상, 지식 UX, 전체 Tier-3 크롬: `layout: api-catalog`(RFC 9727 `/.well-known/api-catalog`), `layout: agent-card`(A2A `/.well-known/agent-card.json`), MCP SEP-1649 `/.well-known/mcp/server-card.json`, `pages.yml` `include-hidden-files: true` 가드, `modootoday-check --llms-budget[=TOKENS]`, 배포 가능한 `script/edge/markdown-negotiate.mjs` + Worker/Vercel/Deno 어댑터, 선택형 `modootoday.link_preview`·`modootoday.backlinks_graph`, Rust 네이티브 `_config.yml` 기본값(`--title`/`--lang`/`--preset`)·전체 `--theme-shell` 크롬·루프백 `/__mt_reload.js` 자동 리로드.
- `2.10.0` 오프라인 하이브리드 검색, 샌드박스 JS 실행기, 문서 테스트, SEP-1649 v1, 무Jekyll 단독 실행: 선택형 `modootoday.search.hybrid`(`chrome/search/hybrid.js` BM25F + 선택형 `search-vec.json` 코사인 및 바이그램 폴백), 선택형 `modootoday.code_run`(`src/components/content/code-run/`, Trusted Types `modootoday-code-run`, `sandbox="allow-scripts"`), `layout: mcp-card`의 `format: sep-1649`, `modootoday-check --code-lint`·`--doc-drift[=MANIFEST]`, Rust 네이티브 `--theme-root=DIR`·`--emit-feeds`·`--no-feeds`(단독 `feed.xml`/`feed.json`/`robots.txt` + 증분 테마·사이트 자산 복사), JS 자산 상한 최적화(`59`개 컴포넌트).
- `2.11.0` 전체 갭 해소 — 단독 패리티·표준·프런트엔드/TT 보안·현지화·CI 강화: Cloudflare `Content-Signal`(`layout: robots`의 `content_signal`), 선택형 W3C `layout: tdmrep`(`/.well-known/tdmrep.json`), SARIF 2.1.0(`--report=sarif --output=PATH`), 오프라인 Int8 벡터 생성기(`--search-vectors`, `--emit-vectors`), 공식 테마 스킬 생성기(`--agent-skill`, `docs/.well-known/agent-skills/` 발행), 사전 컴파일 CSS 번들(`script/assets/css-bundle.rb`, `--css-dir`), 네이티브 단독 패리티(`--site-url`, `--no-twins`, `--no-diff-cache`, `--llms-budget`, `--freshness`), CI `QA_TT=1` 강제 감사, 누락된 기능 CSS 시트 9개, 30개 언어 JS 레이블.
- `2.12.0` 테마 견고화와 AAA 스타터 엔진: `sections.html` 이후 `doc_reading_time` 삽입(`.mt-hero-lead`, `.mt-hero-plain`, `<h1>` -> `.mt-summary` 인접성 보존), 기본 Pages 호환 `SKILL.md.txt` 스텁(`layout: null`)과 `modootoday-check` SHA-256 바이트 검증·`script/release-prep` 동기화, Track A PDF `_site/` 소유권 가드, `modootoday-check --aaa`(6개 영역 100점 점수표, 텍스트/JSON/SARIF) + `rake starters:aaa`, `>= 2.12.0` 조건 스타터 스텁 동기화(`pwa`, `search-vectors`, `agent-skill`), AAA 스타터 `README.md.erb`(`<=150L`), `search-vectors --check` 워크플로 게이트, `csp: true` 스타터 `QA_TT=1` Trusted Types 검사.
- `2.13.0` 자동 이미지 크기, 범용 AEO, MCP `2026-07-28`, 저작 UX, 네이티브 `c:` 섹션: `modootoday-stubs SRC --image-dims`(공용 `Modootoday::ImageSize` + AVIF `ispe`, `_data/image_dims.yml`, Liquid/Rust `width`/`height`/`decoding="async"`), `modootoday.css: compact` 모드(`print/paper.css` 상한 `768 B`), 13개 콘텐츠 레이아웃 파일 범용 `summary:`/`sources:`, MCP `2026-07-28` 무상태 코어(`server/discover`, `MCP-Protocol-Version`, SEP-2640 `skills/list`·`skills/get`, `layout: mcp-card` `protocolVersions`), WebMCP 이중 바인딩(`document.modelContext ?? navigator.modelContext`, `waitForToolsUntil`), 선택형 접이식 `c: filetree`, `modootoday.backlinks_graph: global`(상한 120노드, 동적 import), 인라인 정적 MathML(`$...$`), `parse_security_txt` 따옴표 제거, 빈 `url:` robots 안내 개선, Rust 네이티브 `c:` 섹션(`callout`, `cards`/`features`, `steps`, `faq`).
- `2.14.0` v2.13 마감, OpenAPI 3.2, A2A v1.0, 무스크립트 소셜 댓글, 단축 링크: CI JS 테스트 글롭(`test/js/doc/backlinks-global.test.js`), 32개 로캘 `backlinks-global` i18n, `math.html`/`figures.rb` 보강, Rust `_data/image_dims.yml` 및 네이티브 `c:` 섹션 연결, OpenAPI 3.2 `QUERY`/`itemSchema`/계층형 `tags`, A2A Agent Card v1.0 `supportedInterfaces`·JWS `signatures`, 무스크립트 클릭-투-로드 Bluesky/Mastodon 댓글(`provider: bluesky | mastodon`), 결정론적 `modootoday-stubs SRC --shortlinks`(`s/<id>/index.html` + `_data/shortlinks.yml` + "단축 링크 복사"), 주간 `maintenance.yml.erb` 워크플로 레시피.
- `2.14.1` 패치 수정: `c: filetree` `<details><summary>` WCAG 2.2 SC 2.5.8 터치 대상 크기(`min-block-size: 1.5rem`, `line-height: 1.75`), 선형 순수 Liquid 인라인 정적 `$...$` 수식 렌더링, Liquid·Rust `image_dims`의 `page.url` 기준 상대 `../` 이미지 경로 해석.
- `2.15.0` Track B 패리티, 단독 섹션·단축 링크, 코드 주석, 에지·에이전트 표준: `TransformBridge`의 `image_dims`/`baseurl`/`page_url`/`code_annotations` 전달 및 8개 JS gzip 상한 조정(`adr:modootoday/20261228194501`), 단독 Rust `c:` 섹션 5종(`filetree`, `details`, `quote`, `cta`, `timeline`) 및 `/s/<id>/index.html` 단축 링크 리디렉션(`adr:modootoday/20261228194502`), 구문을 보존하는 선택형 `modootoday.code_annotations: true`(`[!code ++]`, `[!code --]`, `[!code highlight]`, `[!code focus]`, Liquid/Rust 패리티, JS 없음; `adr:modootoday/20261228194503`), 선언형 `script/edge/headers.mjs`·선택형 `layout: bot-auth`(RFC 9421 JWKS 디렉터리)·MCP Apps `ui://` 메타데이터(`script/mcp/lib/apps.mjs`; `adr:modootoday/20261228194504`).
- `2.16.0` v2.15 P2 마감, Expressive Code DX, Rust 단독 패리티, RFC 9842/JCS/IDE CLI, CSS 캐러셀, 학술 패리티: MCP Apps `initialize` `capabilities.ui: {}`·`mimeType` 허용 목록·HTML 기본 `_meta.ui.csp`, `css-manifest.mjs` Liquid 파셜 해싱, `registry.html` 줄 상한, AAA 탐색 점검(`adr:modootoday/20261229011501`), 무스크립트 `modootoday.code_line_numbers: true`·`[!code title:...]`·`[!code word:...]`(`adr:modootoday/20261229011502`), 단독 Rust `code_annotations`/`code_line_numbers` 설정·캐시·`prune_shortlinks`·재귀 퍼센트 디코딩 차단·9개 로캘 단축 링크 리디렉션·`pricing`/`linkcards`/`params`/`gallery` `c:` 섹션(`adr:modootoday/20261229011503`), RFC 9842 `Use-As-Dictionary`(`script/edge/dictionary.mjs`)·A2A v1.0 RFC 8785 JCS/JWS 검증(`agent_card_jcs.rb`)·`modootoday-stubs SRC --ide`(`adr:modootoday/20261229011504`), 점진적 CSS 캐러셀(`@supports (scroll-marker-group: after)`)·`--csl=chicago`·안전한 `ipynb` 출력(`adr:modootoday/20261229011505`).
- `2.17.0` 탭 코드 제목 호환, 무스크립트 시작 줄 번호, AI 메뉴 확장·문서 피드백, Rust 단독 정적 `c:` 완전 패리티, 오프라인 A2A JWS 검증, MCP 에지 강화: `c: tabs` + `[!code title:...]` 안전 DOM 래핑·`[!code start:N]`(`1..999999`, `data-mt-ln` + CSS `attr(data-mt-ln)`)·`registry.html` 압축(`adr:modootoday/20261229104501`), `page_actions.open_in`의 `gemini`/`grok` 및 선택형 무스크립트·무추적 `modootoday.doc_feedback`(`adr:modootoday/20261229104502`), 단독 Rust `sections/` 재구성 및 마지막 정적 `c:` 섹션 5종(`install`, `subscribe`, `tabs`, `accordion`, `split`) 완전 패리티(`adr:modootoday/20261229104503`), 오프라인 표준 라이브러리 OpenSSL A2A JWS 검증(`well_known/jcs/verify.rb`) 및 엄격한 MCP 에지 `Origin`·`MCP-Protocol-Version`·`MCP-Session-Id` 검증(`script/mcp/lib/origin.mjs`; `adr:modootoday/20261229104504`).

## 호환성

- 테마가 동작하는 환경은 [설치 > 요구 사항](../guides/install.ko.md)에 있습니다.
- 공개 API의 변경은 [변경 이력](changelog.ko.md)에 있고, 사이트에서 바꿀 것은 [마이그레이션과 업그레이드](../guides/upgrade.ko.md)에 있습니다.

## 다음

다음에 계획한 작업이며 순서는 약속하지 않습니다. 새 컴포넌트와 옵션은 기존 사이트를 깨뜨리지 않고 추가됩니다.

- 이후 마이너 릴리스에서는 커뮤니티 피드백, 네이티브 패리티 개선, 추가 스타터·레시피 가이드에 집중합니다.

`2.0.0` 재검토 결과([결정 기록](https://github.com/modootoday/jekyll-theme-modootoday/blob/main/.spec/adr/20261216141824-code-line-marks-and-script-free-tabs-stay-out-of-1-x.adr.md)): 기본 GitHub Pages가 코드 줄 표시 속성을 지원하고 스크립트 없는 탭이 WAI-ARIA 키보드 동작을 만족하기 전까지 ```` ```diff ```` 블록과 점진적 `tabs.js`를 유지합니다.
