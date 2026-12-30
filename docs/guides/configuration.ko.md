---
lang: ko
permalink: /ko/guides/configuration/
translation_of: true
source_rev: sha256:af656cf9df41
nav_order: 20
title: 설정
description: _config.yml의 modootoday 키 아래에 두는 사이트 전체 설정을 모두 정리하고, 각 설정의 기본값, 바뀌는 점, 자세히 설명하는 페이지를 알려 줍니다.
sections:
  - keys
  - new-window
  - head
  - i18n
  - registry
last_modified_at: 2026-12-29T11:17:56+00:00
---
# 설정

모두 선택 사항입니다. 다른 플러그인과 겹치지 않도록 설정은 `modootoday:` 키 하나에 모입니다.

## 키

```yaml
modootoday:
  color_scheme: auto  # auto | auto-dark | auto-light | light | dark
  components: [callout, badge, cta, card, tabs]
  tokens: {primary: "#4f46e5", radius: "0.5rem"}
  nav: main
```

설명이 굵은 릴리스 번호로 시작하는 행은 그 번호의 릴리스가 추가한 키, 또는 기존 키의 새 형식(`edit_url: auto` 등)입니다. 더 오래된 gem에 고정한 사이트에는 아직 없습니다. **1.8** 표시가 있는 키는 `llms`, **1.7** 표시가 있는 키는 `heading_anchors`, `og_image`, `pwa`, `edit_url`, `feedback`, `build_link`, `banner`, `print`이고, **1.11** 표시가 있는 키는 `color`, `view_transitions`, `embed_consent`, `preset`이고, **1.13** 표시가 있는 키는 `feed`, `tabs_sync`, `zoom`, `reading_progress`, `content_visibility`이고, **1.14** 표시가 있는 키는 `robots`, `translation_lag`, `webmcp`, `marketplace`이고, **1.16** 표시가 있는 키는 `comments`, **1.20** 표시가 있는 키는 `versions`, **1.21**·**1.22**·**1.23** 확장은 `print`, **1.24** 표시가 있는 키는 `backlinks`(`search`, `marketplace` 선택형 확장 포함), **2.2** 표시가 있는 키는 `analytics`(`asset_version: hash` CSS 해싱 및 `search.engine: pagefind` 포함), **2.5** 표시가 있는 키는 `ai_search`와 `indieweb`, **2.8** 표시가 있는 키는 `doc_reading_time`(`page_actions`, `feedback` 선택형 확장 포함), **2.9** 표시가 있는 키는 `link_preview`와 `backlinks_graph`, **2.10** 표시가 있는 키는 `search.hybrid`와 `code_run`입니다. **2.11**은 `layout: robots`의 `content_signal`, `layout: tdmrep`, 오프라인 `search-vec.json` 생성(`--search-vectors` / `--emit-vectors`), 사전 컴파일 CSS 번들, 기능 CSS 시트 9개, 30개 언어 JS 레이블을 더합니다. **2.12**는 `sections.html` 실행 뒤(`.mt-summary`가 있으면 그 뒤)로 `doc_reading_time` 삽입 순서를 바로잡고, 기본 Pages 호환 `SKILL.md.txt`, `modootoday-check --aaa`, `>= 2.12.0` 스타터 스텁 동기화를 더합니다. **2.13**은 `modootoday-stubs --image-dims`, `css: compact`, 범용 `summary:`/`sources:`, MCP `2026-07-28` + SEP-2640, WebMCP 이중 바인딩, 접이식 `c: filetree`, `backlinks_graph: global`, 인라인 정적 MathML, Rust 네이티브 `c:` 섹션을 더합니다. **2.14**는 `modootoday.comments` `provider: bluesky | mastodon`, 결정론적 `modootoday-stubs --shortlinks`(`s/<id>/index.html`, `short_id:`, "단축 링크 복사"), OpenAPI 3.2(`QUERY`, `itemSchema`, 태그 계층), A2A Agent Card v1.0(`supportedInterfaces`, `signatures`), Rust `_data/image_dims.yml`·네이티브 `c:` 섹션 연결, 32개 로캘 `backlinks-global` i18n을 더합니다. **2.15**는 선택형 `code_annotations`, Track B `TransformBridge`의 `image_dims`/`baseurl`/`page_url`/`code_annotations` 전달, Rust 단독 `c:` 섹션 5종과 `/s/<id>/` 단축 링크 리디렉션, 선언형 에지 헤더(`script/edge/headers.mjs`), `layout: bot-auth`, MCP Apps `ui://` 메타데이터(`script/mcp/lib/apps.mjs`)를 더합니다. **2.16**은 선택형 `code_line_numbers`, `[!code title:...]`·`[!code word:...]`, Rust 단독 `code_annotations`/`code_line_numbers`·단축 링크 정리/다국어·`pricing`/`linkcards`/`params`/`gallery` 패리티, RFC 9842 `Use-As-Dictionary`, A2A RFC 8785 JCS/JWS 검증, `modootoday-stubs --ide`, 점진적 CSS 캐러셀, `--csl=chicago`, 안전한 `ipynb` 출력을 더합니다. **2.17**은 `[!code start:N]`, `c: tabs` + `[!code title:...]` 호환성, `page_actions.open_in`의 `gemini`/`grok`, 선택형 무추적 `doc_feedback`, Rust 단독 마지막 정적 `c:` 섹션 5종, 오프라인 OpenSSL A2A JWS 검증, 엄격한 MCP 에지 `Origin`/`MCP-Protocol-Version`/`MCP-Session-Id` 검증을 더합니다. **2.18**은 무스크립트 `[!code collapse]`/`[!code collapse:<label>]`/`[!code collapse:end]`, diff·접기 영역 정리 복사(`extractCodeText`), `PillarUx::FEATURE_KEYS` 갱신(`code_annotations`, `code_line_numbers`, `doc_feedback`), `dup_attrs.rb`, `rake fix`/`script/ci/fast-gate`, MCP `2026-07-28` 캐시 힌트와 약한 `ETag`/`304`, CSS `reading-flow: grid-rows`/`::target-text`, Rust 단독 `--theme-shell`의 `webmcp`/`doc_feedback`/`open_in` 패리티를 더합니다. 릴리스마다 추가된 내용은 [마이그레이션과 업그레이드](upgrade.ko.md#업그레이드)에 있습니다.

| 키 | 기본값 | 하는 일 |
|---|---|---|
| `badges` | `true` | 상태 코드 스팬을 배지로 보여 줍니다. `false`면 코드 그대로 둡니다. |
| `code_theme` | `theme` | 코드 블록 색입니다. 테마 색(`theme`)이나 GitHub 색(`github`)을 고릅니다. [코드 색](customize.ko.md#코드-색) 참고. |
| `code_annotations` | `false` | **2.15** JavaScript 없이 구문을 보존하는 선택형 코드 줄 주석입니다(`_includes/modootoday/markdown/code/annotations.html`, Rust `TransformRequest` 패리티). `<pre class="highlight"><code>...</code></pre>` 안의 후행 주석(`//`, `#`, `--`, `/* ... */`, `<!-- ... -->`, 평문 또는 Rouge `<span class="c...">`)에서 `[!code ++]`, `[!code --]`, `[!code highlight]`, `[!code focus]`를 스캔합니다. **2.16** `[!code title:<label>]`(첫 줄 프레임 헤더 `.mt-code-title`)과 `[!code word:<term>]`(텍스트 노드 전용 `<mark class="mt-cw">`), 단독 Rust 설정·캐시 지원도 포함합니다. **2.17** `[!code start:<N>]`(`1..999999`, 무스크립트 `data-mt-ln` + CSS `attr(data-mt-ln)`)과 `c: tabs` 내 `[!code title:...]` 호환성도 지원합니다. **2.18** 무스크립트 `[!code collapse]` / `[!code collapse:<label>]` / `[!code collapse:end]`(`<details class="mt-code-collapse">`), 삭제 줄과 요약 문구를 제외하고 복사하는 `extractCodeText`(`code-copy.js`), 공유 코퍼스 `test/fixtures/code-dx/cases.json`, `PillarUx::FEATURE_KEYS` 추적을 추가합니다. [코드 주석](../recipes/docs/code-annotations.ko.md) 참고. |
| `code_line_numbers` | `false` | **2.16** 펜스 코드 블록용 선택형 무스크립트 CSS 카운터 줄 번호입니다(`_includes/modootoday/markdown/code/lines.html`, Rust `TransformRequest` 패리티). `<pre class="highlight ...">`에 `mt-code-lines`를 추가하고 `.mt-cl::before`로 선택 불가 줄 번호를 렌더링합니다(라이트·다크·`forced-colors: active` 안전). [코드 주석](../recipes/docs/code-annotations.ko.md) 참고. |
| `code_run` | `false` | **2.10** 선택형 샌드박스 JavaScript 콘솔 실행기(`[data-code-run]`, `content/code-run.js`)입니다. 초기 로드 시 iframe·실행이 없으며, 실행 시 `<iframe sandbox="allow-scripts" referrerpolicy="no-referrer">`(`allow-same-origin` 없음), Trusted Types `modootoday-code-run`, `3000ms` 시간 제한, `role="status"` 내 `textContent` 전용 출력, 중지·지우기·Esc 제어를 제공합니다. |
| `color` | 없음 | **1.11** 색 입력 세 가지입니다. `accent`(`#hex` 색), `neutral`(`neutral`, `warm`, `cool`), `contrast`(`standard`, `more`). [브랜드 토큰](../recipes/brand-tokens.ko.md#색-입력-세-가지) 참고. |
| `color_scheme` | `auto` | 라이트·다크 모드입니다. `auto`는 기기를 따르고, `auto-dark`·`auto-light`는 시작 모드를, `light`·`dark`는 고정 모드를 정합니다. |
| `components` | 전체 | 사이트가 내보낼 컴포넌트 CSS와 JS를 줄입니다. |
| `css_layers` | `false` | 테마 CSS를 `@layer mt.*`로 감쌉니다. |
| `nav` | `main` | 메뉴를 만드는 `_data/nav/`의 파일입니다. `items:`가 있는 항목은 그룹이 됩니다. |
| `sidebar` | `auto` | `doc` 페이지의 사이드 메뉴입니다. `auto`는 메뉴에 그룹이 있을 때, `true`는 항상, `false`는 표시하지 않습니다. |
| `tabs_sync` | `false` | **1.13** `group:` 키가 같은 탭 묶음은 언제나 한 페이지에서 함께 바뀝니다. `page`는 탭 이름이 같은 묶음도 함께 바꾸고, `true`는 여기에 더해 독자가 고른 탭을 브라우저의 로컬 저장소에 남겨 사이트의 다음 페이지에서도 기억합니다. [탭](../components/index.ko.md#탭)을 보세요. |
| `page_actions` | `true` | 페이지를 복사하거나 Markdown으로 보는 메뉴입니다. `false`면 끕니다. **2.8** `{open_in: [claude, chatgpt, perplexity]}`(**2.17**에서 `gemini`·`grok` 추가) 맵을 지정하면 절대 Markdown 버전 URL을 가리키는 정적 "AI에서 열기" 링크(`rel="noopener noreferrer" target="_blank"`, JS 없음)를 함께 출력합니다. **2.14** `site.data.shortlinks[page.url]` 항목이 있으면(`modootoday-stubs --shortlinks`, front matter `short_id:` 또는 URL SHA-256) "단축 링크 복사" 버튼(`page_actions.copy_short`)을 함께 표시합니다. **2.18** 단독 Rust `--theme-shell`도 같은 `open_in` 링크(`claude`, `chatgpt`, `perplexity`, `gemini`, `grok`)를 렌더링합니다. |
| `view_transitions` | `true` | **1.11** 지원하는 브라우저에서 사이트 안 페이지를 옮길 때 화면을 부드럽게 바꾸고, 헤더와 사이드바는 그대로 둡니다. 움직임 줄이기를 켠 독자에게는 쓰지 않습니다. `false`로 끕니다. |
| `embed_consent` | `false` | **1.11** `true`로 하면 각 임베드가 다른 사이트 이름을 밝힌 링크로 보입니다. 프레임과 그 사이트가 남기는 것은 독자가 선택할 때만 불러옵니다. JavaScript가 없으면 링크가 원래 주소를 엽니다. |
| `preset` | 없음 | **1.11** 다섯 가지 모습 중 하나를 고릅니다. 각각 스타일시트 하나가 더 붙을 뿐이고, 사이트의 `tokens`와 자체 시트가 여전히 우선합니다. [프리셋](customize.ko.md#프리셋)에서 비교하고 각 프리셋을 쓰는 스타터 데모를 볼 수 있습니다. `studio`: 각진 모서리, 더 크고 가는 제목, 좁은 본문 폭, 텍스트 링크인 주요 동작. `editorial`: 라틴 문자의 세리프 제목, 종이색 배경, 밑줄 친 주요 링크. `product`: 더 둥근 모서리, 한 단계 크고 굵고 촘촘한 제목, 브랜드 색으로 채운 주 버튼. `terminal`: 라틴 문자의 고정폭 제목, 작은 모서리, 넓은 본문 폭, 회색 면. `stage`: `color_scheme`을 정하지 않았다면 다크 모드로 시작, 굵은 대문자 제목, 브랜드 색으로 채운 주 버튼. `layout: directory` 페이지의 front matter `preset:`과는 다르며, 그쪽은 디렉터리 종류를 고릅니다. |
| `tokens` | 테마 값 | 테마 색 같은 디자인 토큰을 바꿉니다. 엄격한 CSP 사이트는 [토큰 브리지](customize.ko.md#토큰-브리지)를 씁니다. |
| `tokens_dark` | 테마 값 | 같은 일을 다크 모드에서만 합니다. |
| `site_css` | 없음 | `[/assets/css/site.css]`처럼 직접 만든 스타일시트를 테마 시트 뒤에 불러옵니다. [브랜드 토큰](../recipes/brand-tokens.ko.md) 참고. |
| `preload` | 없음 | 글꼴처럼 브라우저가 먼저 받을 파일입니다. `{href, as, type}` 목록으로 적습니다. |
| `scripts` | 없음 | 직접 만든 JavaScript 모듈입니다. `script:`로 이름을 적었거나 그 `element`(위젯)가 있는 페이지만 불러옵니다. [모듈 스크립트와 포스터](customize.ko.md#모듈-스크립트와-포스터), [위젯](../recipes/figures/widgets.ko.md) 참고. |
| `search` | 없음 | 헤더 검색 설정입니다. 색인할 글의 양, `headings` 앵커, 언어별 샤드, 검색어를 맞추는 방식을 정합니다. **2.10** `hybrid: true`(기본 `false`, `data-search-hybrid="1"` 출력)를 지정하면 `chrome/search/hybrid.js`를 지연 로드해 오프라인 BM25F(`k1=1.2`, `b=0.75`)와 선택형 `search-vec.json` 코사인 유사도를 결합합니다(파일이 없으면 BM25F + 바이그램 중첩으로 폴백). [검색](../recipes/search.ko.md) 참고. |
| `webmcp` | `false` | **1.14** 실험적 옵트인 WebMCP(W3C WebML CG 초안, Chrome Origin Trial)입니다. `.mt-search-form`과 (**2.7**) 필터(`filter_items`)·구독(`subscribe_updates`)·API 플레이그라운드(`api_request`) 폼에 선언형 속성을 더하고 읽기 전용 `search_site` 도구를 등록합니다(**2.13** `document.modelContext ?? navigator.modelContext` 이중 바인딩과 선택형 `waitForToolsUntil`, `search.js` 지연 import 가드 확장). **2.18** 단독 Rust `--theme-shell`이 `modootoday.webmcp`를 `BuildConfig`와 `SectionCtx.webmcp`로 전달합니다. `Permissions-Policy: tools=()`는 순수 GitHub Pages 밖의 엣지 헤더가 필요합니다. |
| `ai_search` | 꺼짐 | **2.5** 선택형 BYO Ask-AI 파사드입니다(`endpoint`, 선택 `max_chunks`, `model`). 기본값은 꺼짐(로드 시 0바이트·네트워크 요청 없음)이며 `endpoint`는 자격 증명과 제어 문자가 없는 `https://` URL이어야 합니다. [AI 검색과 API 플레이그라운드](../recipes/standards/ai-search-and-playground.ko.md) 참고. |
| `twins` | 스텁 | 페이지마다 Markdown 사본을 내는 방식입니다. `source`는 front matter 없는 페이지를 씁니다. [AI 에이전트](agents.ko.md) 참고. |
| `llms` | 기본 | **1.8** `llms.txt`, `llms-full.txt`와 (**1.14**) 섹션 샤드 설정입니다. `group_by: nav`는 메뉴 파일 기준으로 페이지를 묶고 정렬하며, `shards:`는 `## Sections` 아래에 샤드를 나열하고, `optional:`은 `## Optional` 절을 더합니다. `false`면 플러그인 생성을 끕니다. [llms.txt](agents.ko.md#llmstxt) 참고. |
| `aliases` | 없음 | 에이전트용 추가 URL입니다. `md: true`는 `/<page>.md`를 더하고, `html: true`는 `/<page>.html`을 리다이렉트합니다. [URL 별칭](agents.ko.md#url-별칭) 참고. |
| `marketplace` | 없음 | **1.14** Static Agent Marketplace `0.1.0-draft` 생성기 설정입니다. `source`(`skills` 또는 `marketplace`), `input`(예: `_marketplace`), `base`(기본 `/.agent-marketplace/`, `/.well-known/`·`/.claude-plugin/` 아래 금지), `pages`, `site_url`, `marketplace`, `version`, `license`, `lock`을 받습니다. Jekyll 실행 전에 `modootoday-marketplace SRC --write`를 돌리세요. [Static Agent Marketplace](agents.ko.md#static-agent-marketplace) 참고. |
| `records` | 없음 | `_data` 파일의 항목마다 페이지를 하나씩 만듭니다. [생성 페이지](../recipes/generated-pages.ko.md) 참고. |
| `seo` | `true` | `false`면 내장 canonical, `hreflang`, Open Graph 태그를 뺍니다. |
| `robots` | 없음 | **1.14** `{image_preview: large}` 같은 사이트 전체 스니펫 기본값입니다. 페이지의 front matter `robots:`가 우선합니다. [스니펫 제어](#스니펫-제어) 참고. |
| `hreflang` | `seo`를 따름 | `true`면 `seo: false`여도 `hreflang` 링크를 남깁니다. `jekyll-seo-tag`를 쓰는 사이트용입니다. |
| `schema` | `url`이 있으면 켜짐 | schema.org 구조화 데이터를 넣습니다. `false`면 끄고, **2.0**부터 `strict` 기본값이 `true`입니다(중첩 객체 문제가 오류이며, 마이그레이션 중 `--no-strict-schema`나 `strict: false`로 해제 가능). [구조화 데이터](structured-data.ko.md) 참고. |
| `languages` | 없음 | `[en, ko]` 같은 사이트 언어 코드입니다. `hreflang`과 언어 메뉴에 쓰입니다. `hreflang` 링크에는 `url:`도 필요합니다. |
| `full_languages` | 없음 | 모든 페이지를 번역하는 언어입니다(예: `[ko, ja]`). `modootoday-check --i18n-pages`가 빠진 번역을 알려 줍니다. |
| `lists` | 없음 | `{link_chips: true, titled_items: true}`면 링크만 있는 목록은 칩으로, `**제목**:` 항목은 제목 있는 항목으로 바뀝니다. |
| `heading_anchors` | `false` | **1.7** `true`면 문서와 글의 `##`, `###` 제목 끝에 그 제목 자신을 가리키는 링크가 붙습니다. 마우스를 올리거나 포커스하면 보이고, 터치 화면에서는 늘 보입니다. |
| `zoom` | `false` | **1.13** `true`면 문단이나 그림에 홀로 있는 사진과 스크린숏을 독자가 팝오버로 크게 열어 볼 수 있습니다. 스크립트는 쓰지 않습니다. front matter `zoom:`으로 페이지마다 정합니다. [그림](../components/index.ko.md#그림)을 보세요. |
| `language_switcher` | 없음 | 언어 메뉴를 `header`(지구본 버튼)나 `footer`(언어 이름 목록)에 표시합니다. |
| `translation_lag` | `false` | **1.14** `source_rev`가 `_data/source_revs.yml`(`modootoday-stubs --source-revs`가 생성)보다 뒤처진 번역 페이지에 경고 안내(`data-nosnippet`)를 표시합니다. [사이트 번역하기](translate-site.ko.md) 참고. |
| `versions` | 없음 | **1.20** 선택형 버전별 문서: `{current, list, switcher, noindex_older, search_older}`. 각 `list` 항목은 `{id, path}`와 선택형 `label`, `status`(`current`, `maintenance`, `eol`, `preview`), `nav`(버전별 `_data/nav/<name>.yml`)를 받습니다. 헤더·사이드바 전환기, 비현행 버전 `data-nosnippet` 안내, 구버전 기본 `noindex`와 사이트맵 제외, 범위가 지정된 `search.json`(`include.version`)을 추가합니다. |
| `og_image` | 없음 | **1.7** (맵 형식) 링크 미리보기의 기본 이미지입니다. 경로, 또는 이미지의 대체 텍스트(`og:image:alt`)와 크기를 더하는 `{path, alt, width, height}`입니다. 페이지의 `image:`가 우선하고, 그다음은 hero 이미지나 포스터입니다. 페이지의 `image.alt`나 `image_alt`는 그 이미지의 대체 텍스트입니다. |
| `feed` | `/feed.xml`이 있으면 켜짐 | **1.13** 모든 페이지의 head에 사이트 피드(`/feed.xml`, 또는 피드가 있는 언어의 페이지에서는 `/<lang>/feed.xml`)를 Atom으로, `layout: podcast-feed` 페이지면 RSS로 연결하고, `category`나 `tag`가 없는 블로그 목록에 구독 링크를 더합니다. 피드 파일을 쓰지는 않습니다. 피드는 `layout: feed`를 쓴 `feed.xml` 페이지가 플러그인 없이 씁니다([작성자와 피드](../layouts/blog-news/index.ko.md#작성자와-피드) 참고). 그 페이지와 `jekyll-feed`는 둘 다 `/feed.xml`을 쓰므로 하나만 쓰세요. 설정하지 않으면 그 페이지가 빌드에 있을 때 연결하고, `true`면 항상, `false`면 연결하지 않습니다. |
| `logo` | 없음 | `brand`면 사이트 제목 앞에 테마 마크를, 경로를 주면 그 이미지를 보여 줍니다. |
| `favicon` | 없음 | `brand`면 테마 마크를, 경로를 주면 그 아이콘을 사이트 아이콘으로 씁니다. |
| `pwa` | 끔 | **1.7** `enabled: true`면 사이트 제목, `theme_color`, 브랜드 마크로 만든 웹 앱 매니페스트를 연결해 브라우저가 사이트를 설치할 수 있고, 오프라인에서 읽을 수 있도록 서비스 워커를 등록합니다. `precache:`에는 더 보관할 사이트 경로를 적습니다(페이지는 front matter `pwa: precache`로 스스로 더할 수 있습니다). `shortcuts:`와 `screenshots:`는 앱 아이콘 메뉴와 설치 대화상자의 그림을 더합니다. `push:`(**1.20**)는 `c: push`와 함께 쓰는 선택형 BYO 웹 푸시(`vapid_public_key`, `subscribe_url`, 선택형 `unsubscribe_url`)를 더합니다. `enabled: kill`은 스스로를 제거하는 워커를 내보냅니다. [설치할 수 있는 사이트](../recipes/pwa.ko.md)를 보세요. |
| `header` | `{compact_title: true}` | `compact_title: false`면 휴대폰에서도 로고 옆에 사이트 이름을 보여 줍니다. |
| `csp` | 없음 | `strict`면 처음 그리기 전에 도는 테마 스크립트를 인라인 대신 파일로 불러옵니다. |
| `asset_version` | `theme` | 테마 파일 URL의 `?v=`에 붙일 값입니다. `theme`은 버전, `build`는 커밋까지, `hash`(**2.0** ESM, **2.2** CSS)는 `_data/esm_manifest.json`과 `_data/css_manifest.json`의 파일별 콘텐츠 해시(`theme` 폴백), `false`는 붙이지 않습니다. [성능](performance.ko.md#버전-붙은-자산-url) 참고. |
| `viewport_fit` | `cover` | `auto`면 휴대폰 노치를 피해 페이지를 그립니다. [접근성](accessibility.ko.md#설정) 참고. |
| `theme_color` | 페이지 배경 | 브라우저 막대 색입니다. `"#hex"` 하나, `{light: "#hex", dark: "#hex"}`, 또는 없애려면 `false`. |
| `edit_url` | 없음 | **1.7** "이 페이지 편집" 링크 URL의 앞부분입니다. `/`로 끝납니다. `auto`이면 GitHub Pages가 빌드하는 저장소, 브랜치, 폴더로 만듭니다(아래 참고). |
| `doc_feedback` | `false` | **2.17** 선택형 무스크립트·무추적 문서 피드백 바(`<aside class="mt-feedback">`, `_layouts/doc.html`의 `page-meta.html` 바로 앞, 인쇄 시 숨김)입니다. 기본값은 `false`(기존 출력 변경 없음)이며 `false`, `true`(`repo`와 `url`이 모두 없으면 경고), `{repo: "owner/repo", labels: [...], url: "https://..."}`(`.`/`..` 제외 엄격한 `owner/repo`, 사용자 정보·공백·제어 문자 없는 HTTPS URL, 레이블 최대 10개 x 50자)를 받습니다. 페이지별 `doc_feedback: false`로 숨길 수 있습니다. **2.18** 단독 Rust `--theme-shell`도 같은 `.mt-feedback` 마크업을 렌더링하며 `PillarUx::FEATURE_KEYS`에 `doc_feedback`이 포함됩니다. |
| `feedback` | 꺼짐 | **1.7** 페이지 아래 한 줄을 만드는 맵입니다(예시는 헤드와 SEO에 있습니다). `issues`는 `auto`, `https://github.com/OWNER/REPO/issues` 같은 저장소의 이슈 URL, 또는 `false`이고 문제를 신고하는 링크를 더합니다. `helpful`은 `true`나 `false`이고, `true`면 페이지가 도움이 되었는지 묻는 답 두 개짜리 질문을 더하며 `issues`가 필요합니다. `discuss`는 저장소의 Discussions 페이지 같은 http(s) URL이고 그곳으로 가는 링크를 더합니다. `labels`는 미리 채운 이슈에 붙일 레이블 이름의 목록입니다. **2.8** 추적 없는 점진적 JSON 피드백용 `endpoint:`(`https://` 전용, `issues:` 없이도 `helpful: true` 허용)와 `comment:`(`true` 또는 `false`)를 받습니다(`feedback.js`, 정적 링크는 무스크립트 폴백으로 유지). front matter `feedback: false`면 그 페이지에서 숨깁니다. |
| `analytics` | 꺼짐 | **2.2** 쿠키 없는 선택형 분석입니다(`provider: plausible\|umami\|cloudflare`, 선택 `src`·`integrity`; Plausible은 `domain`, Umami는 `website_id`·`src`, Cloudflare는 `token`). 외부 `https://` 스크립트는 `crossorigin="anonymous"`와 SRI `integrity`를 요구하며 자체 호스팅 `/...` 경로는 `crossorigin` 없이 `relative_url`을 씁니다. [분석, 폼, 코드 미리보기](../recipes/standards/analytics-forms-preview.ko.md) 참고. |
| `indieweb` | 꺼짐 | **2.5** 선택형 IndieWeb·Fediverse 메타데이터입니다(`fediverse_creator` `@user@host`, HTTPS 전용 `webmention` URL, 선택 `h_card: true`). 미설정 시 아무것도 출력하지 않으며 설정 시 `<meta name="fediverse:creator">`와 `<link rel="webmention">`을 출력합니다. [IndieWeb, 슬라이드, 대화형 차트](../recipes/media/indieweb-slides-and-charts.ko.md) 참고. |
| `comments` | 꺼짐 | **1.16** 선택형 클릭-투-로드 댓글 파사드입니다(`provider: giscus`, `repo: OWNER/REPO`, `repo_id`, `category`, `category_id`, 선택 `mapping`, `strict`, `reactions_enabled`, `emit_metadata`, `input_position`, `lang`, `theme`, `discussion_url`). **2.14** 무스크립트 `provider: bluesky`(선택 `bluesky_handle`, `discussion_url`; 페이지별 `bluesky_uri` 또는 `comments_url`)와 `provider: mastodon`(선택 `mastodon_host`, `discussion_url`; 페이지별 `mastodon_url` 또는 `comments_url`)도 지원하며 초기 로드 시 스크립트·네트워크 요청이 없고 클릭 시 `createElement`/`textContent`로만 표시합니다. `post`와 `news-article`에서는 `comments: false`가 아니면 표시되고, 일반 `doc`에서는 `comments: true`일 때만 표시됩니다. `giscus`는 엄격한 CSP에서 `script-src https://giscus.app`, `frame-src https://giscus.app` 예외가 필요하며 [CSP](../recipes/csp.ko.md#댓글)를 참고하세요. |
| `build_link` | `false` | **1.7** `true`이면 사이트를 빌드한 커밋을 "[commit]에서 빌드"로 보여 주고 GitHub의 그 커밋으로 연결합니다. |
| `build` | `false` | **2.6** 선택형 이중 트랙 빌드 엔진입니다(`true` 또는 `{index, nav_cache, diff_cache, markdown: kramdown\|native, transport: auto\|ffi\|cli, library, binary, strict}`). 사전 계산 `_data/build_index.json`, `baseurl` 지원 `NavCache`, 안전한 페이지 단위 차분 캐시와 전체 `page.output` `OutputCache`(`.jekyll-cache/jekyll-theme-modootoday/v1/pages/`), 선택형 네이티브 `Fiddle` FFI(`jekyll_modootoday_transform_html` 포함) 또는 `jekyll-modootoday` CLI를 지원합니다. **2.7**은 순수 안전 Rouge 구문 강조, `flat_urls` `shard_depth`(`0..=2`), Search v2 샤드(`emit_search`), `watch`, `jekyll-modootoday-native`, 4타깃 릴리스 아카이브(`+ windows-x86_64`)를 더합니다. **2.15**는 Track B `TransformBridge`가 HTML에 `<img `가 있을 때 `_data/image_dims.yml` 기준으로 실행되고 `image_dims`, `baseurl`, `page_url`, `code_annotations`를 `jekyll_modootoday_transform_html`에 전달하도록 수정하며, 단독 Rust 엔진에 `filetree`, `details`, `quote`, `cta`, `timeline`과 `/s/<id>/` 단축 링크 리디렉션을 추가합니다. **2.16**은 단독 `BuildConfig`에 `code_annotations`·`code_line_numbers`(설정 파싱·캐시 다이제스트·무효화), `prune_shortlinks`, 재귀 `%252e%252e` 디코딩 차단, 9개 로캘 단축 링크 리디렉션, 네이티브 `pricing`/`linkcards`/`params`/`gallery` `c:` 렌더러(`standalone/sections_showcase.rs`)를 추가합니다. **2.17**은 단독 섹션 렌더러를 `standalone/sections/` 아래로 재구성하고 마지막 정적 `c:` 컴포넌트 5종(`install`, `subscribe`, `tabs`, `accordion`, `split`)과 선택형 `subscribe_action`, `subscribe_method`, `subscribe_field`, `tabs_sync` 설정·다이제스트 필드를 추가합니다. [인쇄, 학술 변환, 대규모 벤치마크](../recipes/standards/print-academic-and-scale.ko.md#4-이중-트랙-빌드-엔진과-네이티브-워크스페이스) 참고. |
| `archive` | 없음 | `{tags: /tags/, categories: /categories/}`처럼 태그·카테고리 페이지 URL입니다. 글 하단 링크가 여기로 갑니다. [글과 아카이브](../reference/api.ko.md#글과-아카이브) 참고. |
| `mermaid` | 꺼짐 | ```` ```mermaid ```` 블록을 다이어그램으로 그립니다. [다이어그램과 수식 로더](../recipes/figures/loaders.ko.md#내장-로더) 참고. |
| `diagrams` | `{dir: /assets/diagrams/, dark: true, source: details}` | [정적 다이어그램](../recipes/figures/math-diagrams.ko.md#정적-다이어그램)의 SVG가 있는 곳, 다크 모드용 SVG가 따로 있는지, Mermaid 원본을 페이지에 남길지 정합니다. |
| `math` | 꺼짐 | ```` ```math ````와 `$$` 블록을 브라우저에서 KaTeX로 렌더링하거나, `mode: static`이면 `_data/math`에 커밋한 MathML을 보여 줍니다. [수식과 다이어그램](../recipes/figures/math-diagrams.ko.md#정적-수식) 참고. |
| `external_links` | 없음 | `new_window: true`면 다른 사이트로 가는 링크를 새 창에서 엽니다. [새 창으로 여는 링크](#새-창으로-여는-링크) 참고. |
| `blog` | 없음 | `per_page` 같은 블로그 설정입니다. [블로그와 뉴스](../layouts/blog-news/index.ko.md#설정) 참고. |
| `authors` | `true` | `false`면 글과 글 카드의 바이라인을 숨깁니다. 저자 데이터는 `_data/authors.yml`에 그대로 둡니다. |
| `news` | 없음 | 첫 화면의 `sections:` 같은 뉴스 설정입니다. [블로그와 뉴스](../layouts/blog-news/index.ko.md#설정) 참고. |
| `css` | `split` | `split`는 페이지가 쓰는 CSS만, `bundle`은 모든 것이 담긴 시트 하나를 불러옵니다. (**2.13**) `compact`는 핵심 시트, `modootoday-components.css`, 선택형 레이아웃 번들, 그리고 섹션 시트를 쓸 때만 `modootoday-sections.css`를 불러옵니다. |
| `banner` | 없음 | **1.7** `{text: "…", url: /path/, link: "더 보기"}`면 모든 페이지에 공지 막대를 표시합니다. `text`가 없을 때 `release: latest`는 빌드 시점에 `site.github`에서 저장소의 최신 릴리스 버전과 그 릴리스로 가는 "새 기능 보기" 링크를 알리고(태그 앞의 `v`는 뺍니다), GitHub Pages 밖에서는 `latest_release`가 있는 `github:` 맵에서 읽습니다(예시는 헤드와 SEO에 있습니다). `release: {version, url}`은 적은 값으로 같은 막대를 만듭니다. 맵을 따로 둔 설정 파일에 넣었다면 검사기에도 함께 넘깁니다(`modootoday-check --config=_config.yml,<파일>`). |
| `print` | `false` | **1.7** `true`면 인쇄할 때만 불러오는 인쇄용 스타일시트를 더합니다. 머리글, 메뉴, 배너, 업데이트 알림, 설치 섹션, 페이지 아래 링크를 빼고, 흰 바탕에 검은 글자로 인쇄하며, 탭 패널을 모두 인쇄하고, 링크 뒤에 주소를 붙이고, 그림·코드·표가 페이지 사이에서 끊기지 않게 합니다. `details`, 아코디언, FAQ 항목은 독자가 먼저 열지 않으면 요약만 인쇄됩니다. **1.21** 맵 `{size: A4|Letter, footer: "..."}`(`size` 기본값 `A4`, 줄바꿈 없는 한 줄 `footer`)를 지정하면 쪽 나눔 확장을 켭니다. 페이지 `print: workbook`·`paper`(`paper`는 `author:`/`authors:`와 함께 선택형 `affiliations:`·`keywords:` 지원), 섹션 `print: false`(화면 전용)·`only`(인쇄 전용, HTML과 Markdown 사본에 남으므로 비밀 금지)·`{break: none}`·`{page: landscape}`, 펼쳐진 `details`/FAQ 인쇄, 양식 지정 페이지의 `---` 쪽 자르기를 지원하며 기존 `print: true` 출력은 바뀌지 않습니다. **1.22** `print`가 켜져 있으면(`true` 또는 맵) `page-actions` 메뉴에 "인쇄 / PDF로 저장" 버튼도 나타납니다(`print.js`, `data-mt-print-act`, Markdown 버전이 없어도 동작, JS나 `window.print`가 없으면 숨김). **1.23** 맵은 한 줄 `header: "..."`(표지에서는 숨김, `footer`와 같은 이스케이프 규칙)와 `pdf: true`(`>= 1.23.0` 스타터 워크플로 2패스 PDF 빌드 활성화)도 받으며, 페이지는 `tables: [{index, caption}]`(`mt-t` 카운터 시맨틱 `<caption>`)와 `print: workbook` 표지 메타데이터(`edition:`, `date:`, `author:`/`authors:`)를 지원합니다. [인쇄 및 PDF 마이그레이션](../recipes/print-migration.ko.md)을 참고하세요. |
| `back_to_top` | `false` | `true`면 모든 페이지 끝에 맨 위로 링크를 더합니다. |
| `backlinks` | `false` | **1.24** `true`면 `site.pages`와 `site.posts`에서 빌드 시점 내부 역링크 목록을 출력합니다(JS 없음, 엄격한 CSP 준수). |
| `backlinks_graph` | `false` | **2.9** `true`면 선택형 방사형 SVG 역링크 그래프를 렌더링합니다(최대 24노드, `createElementNS`, `innerHTML`·인라인 스타일 없음, `backlinks: true` 필요). **2.13** `"global"`은 동적 import `backlinks-global.js`로 상한 120노드의 전체 사이트 그래프(실시간 필터, 시맨틱 폴백 목록)를 출력합니다. |
| `link_preview` | `false` | **2.9** `true`면 `search*.json`을 재사용해 `doc` 페이지 내부 링크의 지연 호버/포커스 팝오버를 표시합니다(네이티브 `popover="manual"`, CSS 전용 위치, `innerHTML`·인라인 스타일 없음). |
| `doc_reading_time` | `false` | **2.8** `true`면 `doc` 페이지에 읽기 시간을 표시합니다(한국어 분당 400자 보정 포함, `post`·`news-article` 헤더와 중복 표시되지 않음). **2.12** `sections.html` 실행 뒤(`.mt-summary`가 있으면 바로 뒤, 없으면 `</h1>` 바로 뒤)에 삽입해 `.mt-hero-lead`, `.mt-hero-plain`, `<h1>` -> `.mt-summary` 인접성을 보존합니다. |
| `reading_progress` | `false` | **1.13** `true`면 창 위쪽에 스크롤할수록 채워지는 가는 막대를 더합니다. CSS만으로 그리고 스크린 리더에는 보이지 않습니다. front matter `reading_progress: false`로 한 페이지에서 끕니다. [읽기 진행 표시](accessibility.ko.md#읽기-진행-표시)를 보세요. |
| `content_visibility` | `false` | **1.13** `true`면 긴 페이지에서 화면 밖 섹션은 독자가 근처까지 스크롤할 때까지 브라우저가 그리지 않습니다. [긴 페이지](performance.ko.md#긴-페이지)를 보세요. |
| `loading` | `false` | `true`면 직접 만든 스크립트를 위해 스피너·스켈레톤 스타일을 모든 페이지에서 불러옵니다. |
| `showcase` | 꺼짐 | `{enabled: true, style: bar, starter:, docs_url:, use_url:}`: 스타터의 데모 빌드에 테마 문서로 돌아가는 막대(`style: pill`이면 떠 있는 알약)를 표시합니다. 데모 전용 설정 파일에 넣습니다. [스타터 데모 쇼케이스](../reference/showcase.ko.md) 참고. |
| `chart` | 꺼짐 | `{enabled: true, src:, integrity:}`: 표 바로 앞에 `chart:<type>`만 있는 줄을 두면 그 표가 차트 figure가 되고, 사이트의 Chart.js(`src`)가 그립니다. [차트](../recipes/figures/charts.ko.md) 참고. |
| `subscribe` | 없음 | `{action: https://…}`: `c: subscribe` 이메일 양식이 신청을 보내는 주소입니다. |

`modootoday-check`가 모든 키를 검사합니다. 안정 이름 전체 목록은 [공개 API](../reference/api.ko.md)에 있습니다.

### 몇몇 키 자세히

- `color_scheme`: `auto-dark`·`auto-light`는 전환 버튼을 두고 독자의 선택을 기억합니다. `light`·`dark`에는 전환 버튼이 없습니다. 시작 색은 HTML에 들어가므로 깜빡임이 없습니다.
- `components`: `lists`, `bleed`, `terminal`, `visual`, `filter`, `table`, `table-stack`, `showcase`는 항상 포함됩니다. 그 시트는 `lists:` 또는 `hero: {checks: true}`, `bleed:`, `chrome: terminal`, `script:` 또는 `poster:`, `filter:` 또는 `filter_text:`, `modootoday.showcase`로 켜거나 본문에 표가 있는 페이지에만 연결됩니다. 목록을 줄일 때 SVG 그림 스타일(다크 톤, 가로 스크롤, 정적 수식을 감싸는 영역 포함)을 유지하려면 `figure` 옆에 `figure-svg`를, 정적 다이어그램의 밝은 모드·다크 모드 전환을 유지하려면 `diagram`을 함께 넣으세요.
- `nav`: 이전·다음 링크는 이 파일 순서(그룹 자체 페이지, 그다음 하위 항목)를 따릅니다. 이 파일이 없으면 헤더는 `_data/navigation.yml`의 `main`, 그다음 `header_pages`(minima처럼 페이지 경로 목록), 그다음 HTML 페이지가 100개 이하인 사이트에서는 `title`이 있는 최상위 페이지(`/about/` 같은)를 모두 읽습니다(`nav_order` 먼저, 그다음 제목순. `nav: false`나 `nav_exclude: true`인 페이지는 빠짐). `nav: false`는 마지막 목록을 끕니다.
- `sidebar`: 64rem보다 좁으면 본문 위의 접이식 메뉴가 됩니다. front matter의 `sidebar: false`로 한 페이지에서만 숨깁니다.
- `page_actions`: Markdown 버전이 있는 페이지에 Markdown으로 보기, 페이지 복사, AI용으로 복사(출처 URL 뒤에 Markdown) 메뉴가 나옵니다. `modootoday.print`가 켜져 있으면 Markdown 버전이 없는 페이지에서도 "인쇄 / PDF로 저장" 항목을 보여 줍니다. `site.data.shortlinks[page.url]` 항목이 있으면(**2.14**, `modootoday-stubs --shortlinks`와 선택형 front matter `short_id:`로 생성) "단축 링크 복사" 항목도 보여 줍니다. front matter의 `page_actions: false`는 그 페이지에서만 끄고, 아예 빼려면 `components`에서 `page-actions`를 제외합니다.
- `search.palette`, `schema.strict`, `layout: speculation-rules`: 이 문서 사이트(`docs/_config.yml`, `docs/speculation-rules.json`)에서 실제로 켜 둔 **1.17**/**1.19** 선택 기능입니다.
- `tokens`, `tokens_dark`: 값은 인라인 `<style>`에 들어갑니다.
- `site_css`, `preload`: `site_css` 시트에는 테마 시트와 같은 `?v=` 쿼리가 붙습니다. `preload`의 `href`는 사이트 경로, `as`는 `font`, `image`, `style`, `script`, `fetch` 중 하나입니다. 글꼴과 fetch에는 `crossorigin`이 붙고 `?v=` 쿼리는 붙지 않습니다. front matter의 `site_css:`와 `preload:`는 그 페이지에만 더합니다.
- `scripts`: 항목마다 사이트 경로로 쓴 `{src, css, preload, element}`입니다. `src`는 `.js` 파일, `css`는 시트, `preload`는 `modulepreload`할 모듈, `element`는 모듈이 정의하는 사용자 정의 요소(하이픈이 들어간 소문자, `mt-`로 시작하지 않음, 요소마다 항목 하나)로, `c: widget`과 `widget:`이 페이지에 놓습니다.
- `aliases`: 스텁 파일은 `modootoday-stubs --aliases`가 쓰고 `modootoday-check --aliases`가 확인합니다. `twins: source`와는 `md`를 함께 쓸 수 없습니다.
- `records`: 세트마다 `{data, key, dir, permalink, layout, title, description, facts, labels, body, lang}`를 받습니다. 페이지는 `modootoday-stubs --records`가 쓰고 `modootoday-check`가 확인합니다.
- `schema`: 그래프 설정은 `publisher`, `search_url`, `layouts`, `faq`입니다.
- `languages`: 헤더의 사이트 제목은 해당 언어의 홈(`/<lang>/`)이 있으면 그곳으로 연결됩니다.
- `lists`: 일반 섹션과 페이지에서 링크만 있는 목록은 `ul.mt-chips`가 되고, `**제목**:`으로 시작하는 항목은 `strong.mt-item-title`을 받습니다. 선택 시트 `lists`가 이것과 `hero: {checks: true}`를 꾸미며, 사용하는 페이지에만 연결됩니다.
- `heading_anchors`: 링크는 제목 안, 텍스트 뒤에 붙는 `a.mt-anchor`이고, 이름은 페이지 언어로 된 "섹션 링크: [제목]"입니다. 스크립트는 필요 없습니다. 컴포넌트 섹션(`c:`)의 제목은 그대로 두며, 목차와 검색, Markdown 버전도 바뀌지 않습니다. `components` 목록을 쓰면 `anchor`를 넣어야 유지됩니다. 선택 시트 `anchor`가 링크를 꾸미며, 사용하는 페이지에만 연결됩니다.
- `language_switcher`: 각 링크는 이 페이지의 번역본, 없으면 그 언어의 첫 페이지로 갑니다. 헤더 메뉴의 지구본 버튼은 현재 언어 코드(`EN`, 목록의 두 언어가 같은 기본 코드를 쓰면 `ZH-CN`과 `ZH-TW`)를 보여 주고, 언어 수와 상관없이 폭이 같으며, 언어가 둘 미만이면 표시하지 않습니다. 메뉴는 JavaScript 없이 열리고, `menu.js`가 Esc, 화살표 키, 바깥 클릭 시 닫기를 더합니다.
- `logo`, `favicon`: `brand` 마크는 `currentColor`(`brand` 토큰이라 라이트·다크를 따라감)로 그립니다. `brand` 로고는 글자를 읽을 수 없는 48 px 미만에서 글자 없는 육각형으로 그립니다. 직접 지정한 로고 이미지는 장식용(`alt=""`)입니다. 다른 로고를 그리려면 `modootoday/brand/logo.html`을 덮어쓰세요. `brand` 파비콘은 SVG, 32px PNG, Apple 터치 아이콘을 연결합니다.
- `header`: 화면 너비가 30rem(480px)보다 좁으면 `logo`가 있는 사이트는 헤더에 로고만 보여 줍니다. 스크린 리더는 사이트 이름을 그대로 읽습니다. `logo`가 없으면 이름이 항상 보입니다.
- `diagrams`: 페이지는 front matter `diagrams:`에 ```` ```mermaid ```` 펜스마다 항목을 하나씩 나열합니다. `dir`는 사이트 경로입니다. `dark: false`면 다이어그램마다 SVG 하나를 쓰고 다른 `.svg` 그림처럼 어둡게 바꿉니다. `source: none`이면 펜스가 HTML에서 빠집니다.
- `mermaid`, `math`: 설정은 `{enabled: true, src:, integrity:, theme: auto}`와 `{enabled: true, engine: katex, src:, css:, integrity: {js:, css:}, auto_render_src:, auto_render_integrity:, inline: false}`이고, 블록이 있는 페이지에서만 불러옵니다. `src`는 버전을 고정한 https URL과 SRI `integrity` 해시, 또는 사이트 안의 경로입니다. `inline: true`면 `$…$`도 렌더링합니다. `base: /assets/vendor/katex/`는 KaTeX `dist/` 폴더를 직접 호스팅할 때 `src`, `css`, `auto_render_src`를 대신합니다. `mode: static`(기본값 `client`)은 스크립트를 로드하지 않고 각 블록(**2.13**: 코드·`$$` 블록·`\$`·통화 표기 밖의 한 줄 `$…$` 인라인 수식 포함)을 `_data/math/<key>.yml`의 대응 항목으로 바꿉니다. 이 파일은 `modootoday-check SRC --math`가 목록을 만들고 `script/figures/math.mjs`가 씁니다. `enabled`, `src`, `integrity`가 필요 없고, `enabled: false`면 꺼집니다. CDN을 쓰면 `script-src`(수식은 `style-src`, `font-src`도)에 그 출처가 추가되고 방문자 IP 주소가 CDN에 전달됩니다.
- `chart`: `src`는 Chart.js 4(`dist/chart.umd.min.js`)이고 URL과 `integrity` 규칙은 같습니다. Chart.js와 테마의 차트 모듈은 차트가 있는 페이지에서만 불러옵니다. `src`가 없으면 차트는 표로 남습니다.
- `banner`: 막대는 건너뛰기 링크 아래에 놓입니다.
- `loading`: Markdown에서 스피너나 스켈레톤을 쓰는 페이지는 알아서 시트를 불러옵니다.

## 새 창으로 여는 링크

새 창으로 여는 건 직접 켤 때만 동작합니다. 링크마다 켜거나, 외부 링크(사이트의 `url:`로 시작하지 않는 링크) 전체에 켤 수 있습니다.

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

이런 링크에는 `target="_blank"`, `rel="noopener noreferrer"`, CSS로 그린 작은 화살표, 그리고 스크린 리더가 `aria-describedby`로 읽는 숨은 안내("새 창에서 열림", 페이지 언어로 번역)가 붙습니다. 스크립트를 쓰지 않아서 엄격한 콘텐츠 보안 정책(CSP)에서도 그대로 동작합니다. 사이트 설정을 켰더라도 링크에 `new_window: false`를 쓰면 그 링크는 같은 창에서 열립니다.

## 헤드와 SEO

`url:`을 설정하면 모든 페이지에 canonical 링크와 Open Graph 태그가 들어가며 플러그인이 필요 없습니다. 홈 페이지와 제목이 사이트 제목과 같은 페이지는 `<title>`, `og:title`, JSON-LD 페이지 이름에 사이트 제목을 한 번만 씁니다. 다른 페이지는 "페이지 · 사이트"입니다. `languages:`와 `url:`을 설정하면 여러 언어로 있는 페이지끼리 `hreflang`으로 연결됩니다. `hreflang` 링크는 전체 주소가 필요하므로 `url:`이 없으면 만들어지지 않습니다. 글(post)은 같은 `ref:`나 `translation_key:`로 짝을 짓고, 없으면 파일 이름으로 짓습니다. 사이트 언어의 `2026-10-01-release.md`와 `lang: ko`인 `2026-10-02-release-ko.md`가 한 쌍입니다. `og:locale`은 지역까지 씁니다(`en_US`, `ko_KR`, `pt-BR`처럼 지역이 있는 코드는 그대로). `og:locale:alternate`는 페이지의 다른 언어를 나열합니다. `_config.yml`에 `url`이 없으면 GitHub Pages가 채워 주고, 다른 빌드에서는 직접 설정합니다. 사이트맵은 GitHub Pages가 허용하는 플러그인(`jekyll-sitemap`, 1.x 기본 유지)으로 직접 켭니다. 플러그인 없이 상호 `xhtml:link` hreflang, `<image:image>`, `noindex`·다국어 오류 페이지 자동 제외가 필요하면 `layout: sitemap` 스텁(`sitemap.xml`)을 쓰세요. Atom 피드는 플러그인이 필요 없습니다(위의 `feed` 키).

```yaml
url: https://example.github.io
modootoday:
  languages: [en, ko]
  edit_url: https://github.com/OWNER/REPO/edit/main/docs/
plugins: [jekyll-remote-theme, jekyll-sitemap]
```

피드백 줄은 맵을 받고, 모든 키는 선택입니다.

```yaml
modootoday:
  feedback:
    issues: auto        # 또는 https://github.com/OWNER/REPO/issues, 또는 false
    helpful: true       # true 또는 false; issues가 필요합니다
    discuss: https://github.com/OWNER/REPO/discussions
    labels: [docs, feedback]
```

피드백 링크는 미리 채운 GitHub 양식을 엽니다. 이슈 제목은 페이지 제목이고(두 답에는 앞에 "Helpful: "나 "Not helpful: "가 붙습니다), 본문은 페이지 URL입니다. 테마는 스크립트를 넣지 않고 아무것도 보내지 않습니다. 독자가 누르기 전에는 브라우저가 요청을 하지 않고, 이슈를 올리기 전에 GitHub이 로그인을 요구합니다. 레이블은 독자가 그 저장소에서 레이블을 달 수 있을 때만 붙고, 없는 레이블은 무시됩니다.

`edit_url: auto`, `build_link: true`, `feedback.issues: auto`는 `site.github`를 읽습니다. GitHub Pages는 빌드하는 저장소에서 이 값을 채우고, 저장소나 커밋을 모르면 링크를 빼고 만듭니다. 다른 곳에서는 `jekyll-github-metadata` 플러그인을 쓰거나, `_config.yml`에 `repository_url`, `source: {branch, path}`, `build_revision`을 담은 `github:` 맵을 두면 그 값을 대신합니다. 이 중 아무것도 없으면 `modootoday-check`가 경고합니다. `edit_url`에 URL을 직접 쓰면 언제나 `auto`보다 앞섭니다. GitHub Pages가 저장소의 Pages 설정을 읽지 못하면(GitHub 밖의 빌드나 토큰 없는 빌드) `source`는 루트의 `gh-pages`나 `master` 브랜치로 돌아가므로, 그때는 URL을 직접 쓰세요.

GitHub Pages 밖에서는 `github:` 맵을 다음처럼 씁니다. `source.path`는 저장소 안에서 사이트가 있는 폴더이고, 앞에는 슬래시를 붙이고 끝에는 붙이지 않습니다. 루트는 `/`, `docs` 폴더는 `/docs`입니다. 키는 모두 선택이며, 값이 없는 링크는 빠집니다.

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

`jekyll-seo-tag`를 쓰려면 `seo: false`로 두고 `_includes/head-custom.html`에 jekyll-seo-tag의 `seo` 태그를 넣으세요. front matter의 `last_modified_at:`으로 수정일을 표시할 수 있으며, [`modootoday-stubs --last-modified`](#git으로-마지막-수정일-기록)가 git에서 이 값을 써 줍니다. 이동 경로의 첫 항목은 홈 페이지 front matter에 `short_title:`이 있으면 그것을, 없으면 `title`을 보여 줍니다. 엄격한 콘텐츠 보안 정책은 [CSP](../recipes/csp.ko.md)를 보세요.

### 스니펫 제어

페이지는 front matter의 `robots:`로 검색 결과가 자신을 어떻게 인용할지 정합니다. 테마는 이 값과 `noindex: true`를 합쳐 `<meta name="robots">` 하나를 출력하며, 둘 다 없으면 태그를 넣지 않습니다. 검색 엔진이 문서로 밝힌 지시어만 출력합니다. `noindex`(또는 `index: false`), `nofollow`, `noimageindex`, `notranslate`, `indexifembedded`, `none`, `all`(각각 `true`일 때 출력), `nosnippet`, `max_snippet`(글자 수, `0`은 스니펫 없음, `-1`은 제한 없음), `max_image_preview`(`none`, `standard`, `large`), `max_video_preview`(초, `-1`은 제한 없음), `noarchive`, `unavailable_after`(날짜)입니다. Google의 AI 개요와 AI 모드도 같은 제어를 따릅니다. `noai`처럼 어느 검색 엔진도 문서로 밝히지 않은 키나 값은 `modootoday-check`가 알려 줍니다(adr:modootoday/20261217004808).

```yaml
---
title: Release notes
robots: {max_snippet: 160, max_image_preview: large, unavailable_after: 2027-06-30}
---
```

폴더의 모든 페이지에 적용하려면 이 맵을 `defaults:`에 넣으세요. 사이트 전체에는 `modootoday.robots.image_preview`(`none`, `standard`, `large`, 기본값은 미설정)를 두면 페이지가 `robots.max_image_preview`로 덮어쓰거나 `false`로 끄지 않는 한 `max-image-preview:<값>`을 출력합니다. 페이지 일부만 스니펫에서 빼려면 `sections:` 항목에 `nosnippet: true`를 적으세요. 그러면 해당 `<section>`에 `data-nosnippet`이 붙습니다. 본문 밖의 테마 UI(번역 안내, 쇼케이스 배너, 페이지 도구와 피드백, 사이드바, 목차)도 `<span>`, `<div>`, `<section>` 요소에 `data-nosnippet`을 붙입니다. 페이지 본문은 순수 Markdown이므로 이 속성을 직접 쓸 수 없습니다.

### 요약과 출처

답변 엔진과 훑어 읽는 독자를 돕는 front matter 키가 두 개 있습니다. `summary:`는 한 줄짜리 답으로, 지원하는 모든 콘텐츠 레이아웃(**2.13**: `doc`, `project`·`case-study`·`job`·`event`·`episode`·`record`를 포함하는 `detail`, `directory`, `reference`, `course`, `book`, `changelog`, `glossary`, `roadmap`, `feature`, `download`, `pricing`, `legal`; `answer.rb` `SUPPORTED`에는 `status` 포함)의 헤더 아래에 "요약"이라는 레이블이 붙은 블록으로 나옵니다. `sources:`는 페이지가 근거로 삼은 자료 목록으로, 페이지 끝(상세·기능 CTA 앞)에 번호가 매겨진 출처 섹션으로 나옵니다. 항목은 `{title, url}` 맵(URL이 `http(s)` 주소나 사이트 경로이면 제목에 링크가 걸립니다)이거나 일반 문자열입니다. 본문에 이미 `mt_mark_summary`나 `mt_mark_sources`가 있으면 중복 출력하지 않습니다. 둘 다 이스케이프되어 텍스트로 나옵니다. 요약은 JSON-LD의 `abstract`, 출처는 `citation`이 되고, 페이지의 Markdown 버전과 `llms-full.txt`는 요약을 인용 줄로 시작해 출처 목록으로 끝납니다. 뉴스 기사는 지금처럼 끝 메모에 `sources:`를 보여 주고, 이제 `citation`으로도 내보냅니다. `modootoday-check`는 텍스트가 아닌 요약을 보고하고(300자를 넘으면 경고), 문자열이나 올바른 `url`이 있는 맵의 목록이 아닌 출처를 보고합니다(adr:modootoday/20261217053059).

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

검색 엔진이 페이지를 보여 주는 데 이 키가 꼭 필요하지는 않으며, Google은 AI 기능에 특별한 마크업이 필요 없다고 말합니다. 생성형 엔진 연구에서는 출처 인용, 인용문, 수치가 AI 답변에서 페이지가 더 잘 보이게 했으므로, 이 키는 그렇게 쓰도록 돕습니다.

### robots.txt와 AI 크롤러

사이트 루트의 `robots.txt` 스텁에 `layout: robots`를 두면 front matter로 파일을 만듭니다. `ai:`는 AI 크롤러 정책을 고릅니다.

| `ai:` 정책 | 막는 크롤러 |
| --- | --- |
| `allow-all`(기본값) | AI 크롤러를 따로 적지 않습니다. |
| `block-training` | 학습 데이터를 모으는 크롤러: `GPTBot`, `ClaudeBot`, `Google-Extended`, `Applebot-Extended`, `CCBot`, `meta-externalagent`, `Amazonbot`, `Bytespider`, `AI2Bot`, `Webzio-Extended`. |
| `block-all-ai` | 위 크롤러에 더해 AI 검색과 답변 크롤러, 사용자가 시작하는 가져오기: `OAI-SearchBot`, `ChatGPT-User`, `Claude-SearchBot`, `Claude-User`, `PerplexityBot`, `Perplexity-User`, `meta-externalfetcher`, `Amzn-SearchBot`, `Amzn-User`. |

`ChatGPT-User`, `Perplexity-User`, `meta-externalfetcher`, `Amzn-User`처럼 사용자가 시작하는 가져오기는 운영사 스스로 밝히듯 robots.txt를 따르지 않을 수 있습니다. robots.txt는 요청일 뿐 강제하지 않습니다. 어느 프리셋도 Googlebot과 Applebot은 막지 않으므로 검색 결과는 그대로입니다. AI 검색 크롤러를 막으면 그 서비스의 답변에 사이트가 나오지 않을 수 있습니다. `disallow:`에는 어떤 크롤러도 가져가면 안 되는 경로를, `sitemaps:`에는 사이트맵 경로나 URL을 적습니다(`jekyll-sitemap` 플러그인이 있으면 기본값은 `/sitemap.xml`, 없애려면 `false`. 경로에는 `url:`이 필요하며, 그 때문에 줄이 빠지면 `modootoday-check`가 경고합니다). 본문에 쓴 내용은 끝에 덧붙습니다(adr:modootoday/20261217005009).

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

**1.14 AI 사용 선호 설정(`adr:modootoday/20261219144502`):** `modootoday.robots`는 Bing의 2027년 2~3월 `NOARCHIVE` 전환에 대비해 `bing_grounding`(`allow`, `disallow`, `disallowextended`)과 `bing_training`(`disallow`)도 지원합니다(페이지별 front matter `robots:`로 덮어쓰거나 `false`로 끌 수 있음). `layout: robots`는 `block-training`과 `block-all-ai`에서 기본적으로 `User-agent: __usage_ai-training`을 출력하며(`usage_ai_training: true|false`로 제어), 선택적으로 IETF `aipref` `content_usage:`(`train_ai`, `ai_use`, `search`에 `"y"`/`"n"`)와 NLWeb 스키마 피드용 `schemamap:`을 지원합니다. HTTP `Content-Usage` 응답 헤더는 순수 GitHub Pages 밖의 엣지 프록시가 필요합니다.

크롤러는 `https://example.com/robots.txt`처럼 호스트 루트에 있는 robots.txt만 읽습니다. `https://OWNER.github.io/REPO/`의 프로젝트 사이트에는 자기 호스트 루트가 없어서 robots.txt가 무시되며, `baseurl`이 있으면 `modootoday-check`가 경고합니다. 이런 사이트에서 정책을 정하려면 프로젝트에 사용자 지정 도메인을 쓰거나, `OWNER.github.io` 사용자 또는 조직 사이트에 robots.txt를 두고 `sitemaps:`에 각 프로젝트의 사이트맵을 적으세요. 어느 쪽이든 사이트맵을 Google Search Console과 Bing 웹마스터 도구에도 제출하세요.

### IndexNow

[IndexNow](https://www.indexnow.org/documentation)를 쓰면 사이트가 크롤링을 기다리지 않고 Bing, Yandex, Seznam, Naver 등 참여 검색 엔진(Google은 아님)에 바뀐 URL을 알릴 수 있습니다. 한 번 알리면 모두에게 전달됩니다. 엔진은 먼저 호스트의 키 파일을 확인합니다. 키 파일을 만들려면 영문자, 숫자, `-`로 된 8~128자 키를 정하고(무작위 16진수 문자열이면 됩니다) 그 이름으로 된 빈 스텁을 사이트 루트에 `layout: indexnow`로 추가합니다. 예를 들면 `3f9c2a7e5b1d4c8a.txt`입니다. 레이아웃은 파일 이름에서 키를 가져와 파일에 쓰므로 둘이 어긋날 일이 없습니다. 키는 원래 공개되는 값입니다. 누구나 읽을 수 있고, 그 키로 알림을 보낼 수도 있습니다. 파일은 호스트를 관리하는 사람이 이 키를 허락했다는 것만 증명하며, 엔진은 받은 URL을 여전히 직접 크롤링합니다. `modootoday-check`는 올바른 키가 아닌 이름을 보고하고, 폴더 안의 키 파일, 두 번째 키 파일, 그리고 `keyLocation` 없이는 엔진이 찾지 않는 `baseurl`을 경고합니다(adr:modootoday/20261217053444).

```yaml
---
layout: indexnow
---
```

GitHub Pages는 알림을 직접 보낼 수 없습니다. 사이트를 GitHub Actions로 배포한다면 배포 작업 다음에 푸시로 바뀐 페이지를 보내는 작업을 추가하세요. 이 작업은 푸시에 든 커밋을 모두 읽고(첫 푸시, 강제 푸시, 수동 실행에서는 마지막 커밋만), 각 페이지의 `permalink:`를 씁니다. `start.ko.md` 같은 번역은 이 값을 둡니다. 값이 없으면 `permalink: pretty` 규칙에 따라 경로에서 URL을 만들고, `_` 폴더 안의 파일, `README`, `:` 자리표시자가 든 permalink는 건너뜁니다. 이름이 바뀐 페이지는 옛 URL도 보내 엔진이 지우게 합니다. 사이트의 `permalink:` 설정이나 `defaults:`에서만 오는 permalink는 읽지 않으며, `/guides/start/` 같은 pretty URL을 가정합니다. URL이 `.html`로 끝나거나 다른 규칙을 따른다면 `url_of`에서 경로로 URL을 만드는 줄을 고치거나, 그 페이지에 `permalink:`를 두세요. 비밀 값은 필요 없습니다.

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

응답이 `200`이나 `202`이면 URL이 접수된 것이고, 다른 응답이면 엔진의 메시지를 남기고 작업이 실패합니다. `403`은 키 파일을 찾지 못했거나 키가 맞지 않는다는 뜻이고, `422`는 URL이 그 호스트에 속하지 않는다는 뜻입니다. `baseurl` 아래의 프로젝트 사이트는 키 파일을 호스트 루트보다 아래에 두므로, JSON에 파일의 전체 URL을 담은 `"keyLocation"`을 더하세요. 그러면 IndexNow는 그 폴더 아래의 URL만 받습니다.

### git으로 마지막 수정일 기록

front matter의 `last_modified_at:`은 페이지 메타 줄의 "마지막 수정" 날짜, 글 바이라인, `article:modified_time`, JSON-LD의 `dateModified`, 그리고 `jekyll-sitemap`이 있으면 사이트맵의 `lastmod`에 쓰입니다. GitHub Pages는 git을 실행하지 않으므로 테마가 날짜를 직접 읽을 수 없고, 대신 `modootoday-stubs`가 소스에 써 줍니다(adr:modootoday/20261217005305).

```sh
bundle exec modootoday-stubs . --last-modified --write
git commit -am "chore: stamp last_modified_at"
```

front matter가 있는 모든 페이지, 모든 글, `output: true`인 컬렉션의 모든 문서에 `last_modified_at:`을 씁니다. 값은 그 파일의 다른 줄을 바꾼 가장 최근 커밋의 작성 날짜이므로, 이 값을 담은 커밋이 날짜를 옮기지 않습니다. 변경을 커밋한 뒤에 실행하세요. git이 아직 추적하지 않는 파일의 front matter는 그대로 둡니다. `last_modified_at: false`인 페이지는 건드리지 않고 날짜도 보여 주지 않으며, `layout: redirect` 페이지도 건드리지 않습니다. CI에서 `--last-modified --check`는 값이 없거나 오래되면 실패합니다. 전체 기록이 필요하며(`actions/checkout`의 `fetch-depth: 0`), 얕은 클론에서는 실행을 거부합니다.

## 언어

순서대로 따라 할 단계는 [사이트 번역하기](translate-site.ko.md)에 있고, 이 절은 전체 레퍼런스입니다.

인터페이스 문자열은 `_data/i18n/<lang>.yml`에 둡니다. 번역 페이지는 원문 옆이나 `<lang>/`에 둡니다(아래 참고).

```yaml
language: 한국어
site_title: 모두의오늘 테마   # 헤더, <title>, og:site_name, JSON-LD 이름. 없으면 site.title
callout: {note: 참고, tip: 팁, important: 중요, warning: 경고, caution: 주의}
tabs: {label: 설치 방법}
status: {available: 사용 가능, partial: 일부 구현, planned: 계획}
skip: 본문으로 건너뛰기
```

`lang:`만 지정하면 테마가 표시하는 문구(본문 바로가기, 내비게이션, 알림 상자, 상태 배지, 목차, 이전/다음 페이지, 코드 복사, 검색, 언어 메뉴)가 23개 언어로 바로 현지화됩니다. 지원 언어는 en, zh-CN, zh-TW, ja, ko, tr, ru, vi, th, de, es, fr, uk, pl, pt-BR, ar, fa, id, it, el, ml, ur-Latn, ro입니다. GitHub Pages에서도, Jekyll 4에서도 아무것도 복사할 필요가 없습니다. 테마에 없는 지역 코드는 기본 언어를 따르고(`pt` → pt-BR, `zh` → zh-CN), 그 밖의 언어는 영어로 표시됩니다.

각 문구는 다음 순서로 정해집니다.

1. 사이트의 `_data/i18n/<lang>.yml` (키 단위)
2. 테마에 들어 있는 해당 언어 카탈로그
3. 영어

그래서 사이트 카탈로그에는 바꾸고 싶은 키와 직접 만든 컴포넌트가 쓰는 키만 넣으면 됩니다. 확장자는 `.yml`을 쓰세요. 검사기는 `.yaml`을 오류로 처리합니다. 테마 문구에서 시작하고 싶다면 카탈로그를 복사한 뒤 검사하세요.

```sh
modootoday-check . _site --i18n-init=ko   # optional: copy the theme's ko.yml to edit
modootoday-check . _site --i18n           # unknown keys and placeholder mismatches
```

테마가 제공하지 않는 언어는 영어 카탈로그와 같은 키로 `_data/i18n/<code>.yml`을 만들고 `languages`에 코드를 추가하세요. 아랍어, 페르시아어, 히브리어, 우르두어 같은 RTL 언어 페이지에는 `dir="rtl"`이 붙습니다(`ur-Latn`은 왼쪽에서 오른쪽). 카탈로그나 front matter의 `direction: rtl` 또는 `ltr`로 바꿀 수 있습니다. 페이지 본문은 카탈로그가 아니라 Markdown으로 번역하며, 배치는 두 가지입니다. 원문 옆에 두려면 `guides/start.md` 옆에 `guides/start.ko.md`를 만들고 front matter에 `lang: ko`와 `permalink: /ko/guides/start/`를 씁니다. Jekyll은 이 파일 이름에서 그 URL을 만들 수 없기 때문입니다. 폴더에 두려면 `ko/guides/start.md`를 만들고 `defaults` 범위(`path: ko`, `lang: ko`)를 둡니다. 홈 페이지만 번역하는 언어는 `home/index.<lang>.md`(`permalink: /<lang>/`)로 둘 수 있습니다.

`languages`에 있는 언어 가운데 사이트의 `lang`이 아닌 언어는 모두 `/<lang>/`에 홈 페이지가 있어야 합니다. 언어 메뉴(`language_switcher`)는 그 언어로 번역되지 않은 페이지에서 독자를 그곳으로 보내므로, 홈 페이지가 없으면 그런 페이지마다 링크가 깨지고 `modootoday-check --links`가 이를 보고합니다. `index.md` 옆에 `index.<lang>.md`를 만들고 front matter에 `lang: <lang>`과 `permalink: /<lang>/`을 쓰세요(폴더 배치라면 `<lang>/index.md`). 제목과, 번역한 페이지로 가는 링크 한 줄만 있어도 됩니다.

경로가 다른 번역 페이지끼리는 front matter에 같은 `ref:`를 둡니다. 예를 들어 `guides/start.md`와 `ko/guides/sijak.md`에 모두 `ref: guide`를 씁니다. 그러면 `hreflang` 링크와 언어 선택기가 그 페이지를 사용합니다. `ref:`가 있는데 번역이 없는 페이지는 `hreflang`에서 빠지고, 언어 선택기는 그 언어의 홈으로 보냅니다. include와 레이아웃에서 `modootoday/link.html`에 `ref="guide"`를 주면 현재 언어의 `ref: guide` 페이지 URL을, 없으면 기본 언어 페이지 URL을 얻습니다(대체하지 않으려면 `exact=true`, 전체 URL은 `absolute=true`). 어떤 페이지에도 없는 `ref=`는 `modootoday-check`가 오류로 알립니다. `full_languages`를 설정하면 `modootoday-check . _site --i18n-pages`가 그 언어의 번역(같은 `ref:`, 페이지 옆의 `<name>.<lang>.md`, 또는 `<lang>/` 아래 같은 경로)이 없는 기본 언어 페이지를 경고로 보여 줍니다. `--strict`를 함께 쓰면 실패합니다. 글, 레코드 페이지, 레코드 목록, `/404.html`처럼 파일 URL에 있는 페이지는 페이지마다 번역하지 않으므로 빠집니다. 같은 옵션은 각 번역의 `source_rev:`도 읽습니다. 이 값은 번역의 바탕이 된 원문 리비전입니다(원문의 `title`, `description`, `nav_title`과 본문으로 만든 `sha256:`와 16진수 12자리). 이 값이 없거나 그 뒤로 원문이 바뀐 번역은 경고로 알리며, 경고에 현재 값이 함께 나옵니다. `modootoday-stubs --pwa`가 언어마다 쓰는 오프라인 페이지는 번역할 내용이 없으므로 `source_rev`가 필요 없습니다. 원문 옆에 둔 번역의 `permalink`가 원문 URL 앞에 `/<lang>`을 붙인 값과 다르면 오류입니다.

테마가 아니라 사이트가 정하는 문구도 있습니다. `tabs.label`은 탭을 쓰는 페이지에서 탭 목록의 이름입니다(예: `tabs: {label: 설치 방법}`). 스크린 리더가 무엇을 고르는 탭인지 읽어 주니, 언어별 카탈로그마다 넣어 주세요.

직접 만든 include에서는 `modootoday/t.html`에 `key="nav.label"`을 넘기면 같은 순서를 따르는 문구를 출력할 수 있습니다.

## 컴포넌트 레지스트리

선택 파일 `_data/components.yml`이 있으면 검사기가 `sections:` 매개변수를 검증합니다.

```yaml
features: {params: {cols: {allowed: [2, 3, 4], required: false}, badge: {allowed: [bottom], required: false}}}
tabs: {i18n: [tabs.label]}
cta: {}
```
