---
lang: ko
permalink: /ko/guides/upgrade/
translation_of: true
source_rev: sha256:e5599ec880e5
nav_order: 30
title: 마이그레이션과 업그레이드
description: 다른 Jekyll 테마에서 사이트를 옮기는 방법, 기존 프로젝트에 테마를 도입하는 방법, 버전 사이에서 업그레이드할 때 바꿀 점을 단계별로 설명합니다.
last_modified_at: 2026-12-29T01:37:02+00:00
---
# 마이그레이션과 업그레이드

## 다른 테마에서

1. `theme:` 또는 `remote_theme:`을 이 테마로 바꾸고([설치](install.ko.md) 참고) 버전을 고정합니다.
2. `_config.yml`에서 `layout: doc`을 기본값으로 두거나, 기존 레이아웃을 유지하고 필요한 부분만 include로 불러옵니다.
3. 페이지 본문은 그대로 둡니다. GitHub 알림, 표, 코드 블록은 이미 동작합니다. 본문의 HTML과 Liquid는 가능한 만큼 빼세요. 이식성이 없는 부분은 `modootoday-check`가 알려 줍니다.
4. 색과 글꼴은 CSS 선택자를 덮어쓰는 대신 `modootoday.tokens`로 옮깁니다.
5. `jekyll build`와 `modootoday-check SRC _site`를 실행하고 보고된 내용을 고칩니다.

`jekyll new`로 만든 사이트(minima)는 두 곳을 바꿉니다. `_config.yml`의 테마 줄과 `Gemfile`의 테마 gem입니다. `gem "minima"`를 `gem "jekyll-theme-modootoday"`로 바꾸고 `bundle install`을 실행하세요. 바꾸지 않으면 Jekyll 4가 "The jekyll-theme-modootoday theme could not be found"라며 멈춥니다. GitHub Pages에서는 대신 [설치](install.ko.md)의 `remote_theme` 두 줄을 쓰세요. 설치의 `sass: silence_deprecations` 줄도 넣으세요. 넣지 않으면 Jekyll 4 빌드가 Sass 알림을 수백 개 출력합니다. 그 밖에는 고칠 것이 없습니다. `layout: page`는 이름만 다른 `doc` 레이아웃으로 본문에 제목이 없으면 `title:`을 페이지 제목으로 표시하고(About 페이지), 홈 페이지는 사이트 제목을 제목으로 두고 글 목록을 보여 주고, 헤더는 `header_pages`나 제목이 있는 최상위 페이지를 모두 보여 주고, 글에는 사이트의 `author:`가 나옵니다. `modootoday-check`는 `.md` 페이지만 읽고, `jekyll new`가 만든 `.markdown` 파일마다 경고합니다. 검사를 받으려면 이름을 `.md`로 바꾸세요. `modootoday-check`는 사이트와 테마 어디에도 없는 레이아웃을 보고하고, `single`(`doc` 또는 `post`)이나 `splash` 같은 Minimal Mistakes 레이아웃에는 대신 쓸 레이아웃을 알려 줍니다.

흔한 대응: just-the-docs의 `layout: default`는 `layout: doc`이 됩니다. `include note.html` 태그로 만든 알림은 `> [!NOTE]`가 되고, HTML로 쓴 배지는 `` `status:available` `` 코드 스팬이 됩니다.

## 기존 프로젝트에 도입하기

| 방법 | 쓸 때 | 업데이트 |
|---|---|---|
| gem (`theme:`) | 사이트에 `Gemfile`이 있을 때 (Jekyll 4 또는 `github-pages` gem) | `bundle update jekyll-theme-modootoday` |
| `remote_theme:` | `Gemfile` 없는 기본 GitHub Pages | `@vX.Y.Z` 태그 변경 |
| 복사해 넣기 | 레이아웃을 고쳐 써야 하거나 의존성을 추가할 수 없을 때 | 릴리스 태그에서 `_layouts`, `_includes`, `_sass`, `assets`를 복사하고, 업데이트는 직접 병합 |

태그로 고정한 gem이나 `remote_theme:`을 권합니다. 복사해 넣었다면 어떤 버전을 복사했는지 기록해 두세요. 복사해 넣기는 고친 파일에 대해 업그레이드와 검사기 보장을 잃습니다.

## Markdown 버전

Markdown 버전은 스텁 파일, 플러그인, 소스 모드 중 하나로 만들고, 방법을 바꿔도 페이지 본문은 바뀌지 않습니다. 세 방법의 비교는 [AI 에이전트](agents.ko.md)에 있습니다.

## jekyll-seo-tag에서 옮기기

`jekyll-seo-tag` 대신 킷이 SEO 태그를 쓰게 하려면 다음과 같이 합니다.

1. `plugins:`와 `Gemfile`에서 `jekyll-seo-tag`를 지우고, `_includes/head-custom.html`에서 `seo` 태그를 지웁니다.
2. `modootoday:`에서 `seo: false`와 `hreflang: true`를 지웁니다. 킷이 canonical 링크, `hreflang` alternate 링크, Open Graph를 다시 씁니다. 직접 넣은 alternate 링크는 지워서 같은 링크가 두 번 나오지 않게 합니다.
3. 브라우저 막대 색은 `modootoday.theme_color`로 정합니다([설정](configuration.ko.md) 참고). 킷은 기본으로 라이트용과 다크용 `theme-color` 태그 두 개를 씁니다. 직접 넣은 `theme-color` 태그가 있으면 지웁니다. 남겨 두면 한 페이지에 세 개가 됩니다.
4. 킷은 `twitter:card`만 씁니다(페이지에 이미지가 있으면 `summary_large_image`). `twitter:` 설정은 읽지 않으므로 `twitter:site`가 필요하면 `_includes/head-custom.html`에 meta 태그로 넣습니다.
5. 다시 빌드하고 `modootoday-check SRC _site`를 실행합니다. jekyll-seo-tag JSON-LD에 관한 경고가 없어야 합니다.

## 업그레이드

건너뛰는 모든 버전의 `CHANGELOG.md`를 읽으세요. 문서화된 이름은 [공개 API](../reference/api.ko.md)에 있습니다. 업그레이드한 뒤 사이트를 빌드하고 `modootoday-check . _site --strict`를 실행하세요(소스 폴더, 빌드한 사이트 순서).

| 이전 | 이후 | 할 일 |
|---|---|---|
| 1.0.0 이전에 저장소에서 빌드 | 1.0 | `~> 1.0` 또는 `@v1.0.0`으로 고정합니다. |
| 1.0 또는 1.1 | 1.2 | `~> 1.2`로 고정합니다(`remote_theme`은 최신 `v1.2.x` 태그). |
| 1.2 | 1.3 | `~> 1.3`으로 고정합니다(`remote_theme`은 `@v1.3.0`). |
| 1.3 | 1.4 | `~> 1.4`로 고정합니다(`remote_theme`은 `@v1.4.1`). |
| 1.4 | 1.5 | `~> 1.5`로 고정합니다(`remote_theme`은 `@v1.5.0`). |
| 1.5 | 1.6 | `~> 1.6`으로 고정합니다(`remote_theme`은 `@v1.6.0`). |
| 1.6 | 1.7 | `~> 1.7`로 고정합니다(`remote_theme`은 `@v1.7.1`). |
| 1.7 | 1.8 | `~> 1.8`로 고정합니다(`remote_theme`은 `@v1.8.2`). |
| 1.8 | 1.9 | `~> 1.9`로 고정합니다(`remote_theme`은 `@v1.9.0`). |
| 1.9 | 1.10 | `~> 1.10`으로 고정합니다(`remote_theme`은 `@v1.10.0`). |
| 1.10 | 1.11 | `~> 1.11`로 고정합니다(`remote_theme`은 `@v1.11.0`). |
| 1.11 | 1.12 | `~> 1.12`로 고정합니다(`remote_theme`은 `@v1.12.0`). |
| 1.12 | 1.13 | `~> 1.13`으로 고정합니다(`remote_theme`은 `@v1.13.0`). `--mt-hero-title-size`로 마케팅 페이지 제목 크기를 정하던 사이트는 대신 자체 스타일시트에서 `.mt-mk-head h1`을 지정합니다. |
| 1.13 | 1.14 | `~> 1.14`로 고정합니다(`remote_theme`은 `@v1.14.0`). |
| 1.14 | 1.15 | `~> 1.15`로 고정합니다(`remote_theme`은 `@v1.15.0`). |
| 1.15 | 1.16 | `~> 1.16`으로 고정합니다(`remote_theme`은 `@v1.16.0`). |
| 1.16 | 1.17 | `~> 1.17`로 고정합니다(`remote_theme`은 `@v1.17.0`). |
| 1.17 | 1.18 | `~> 1.18`로 고정합니다(`remote_theme`은 `@v1.18.0`). 페이지 수정은 필요 없습니다. |
| 1.18 | 1.19 | `~> 1.19`로 고정합니다(`remote_theme`은 `@v1.19.0`). 페이지 수정은 필요 없습니다. |
| 1.19 | 1.20 | `~> 1.20`으로 고정합니다(`remote_theme`은 `@v1.20.0`). 페이지 수정은 필요 없습니다. |
| 1.20 | 1.21 | `~> 1.21`로 고정합니다(`remote_theme`은 `@v1.21.0`). 페이지 수정은 필요 없습니다. |
| 1.21 | 1.22 | `~> 1.22`로 고정합니다(`remote_theme`은 `@v1.22.0`). 페이지 수정은 필요 없습니다. |
| 1.22 | 1.23 | `~> 1.23`으로 고정합니다(`remote_theme`은 `@v1.23.0`). 페이지 수정은 필요 없습니다. |
| 1.23 | 1.24 | `~> 1.24`로 고정합니다(`remote_theme`은 `@v1.24.0`). 페이지 수정은 필요 없습니다. |
| 1.24 | 2.0 | `~> 2.0`으로 고정합니다(`remote_theme`은 `@v2.0.0`). 아래 호환성 변경 체크리스트를 확인하세요. |
| 2.0 | 2.1 | `~> 2.1`로 고정합니다(`remote_theme`은 `@v2.1.0`). 페이지 수정은 필요 없습니다. |
| 2.1 | 2.2 | `~> 2.2`로 고정합니다(`remote_theme`은 `@v2.2.0`). 페이지 수정은 필요 없습니다. |
| 2.2 | 2.3 | `~> 2.3`으로 고정합니다(`remote_theme`은 `@v2.3.0`). 페이지 수정은 필요 없습니다. |
| 2.3 | 2.4 | `~> 2.4`로 고정합니다(`remote_theme`은 `@v2.4.0`). 페이지 수정은 필요 없습니다. |
| 2.4 | 2.5 | `~> 2.5`로 고정합니다(`remote_theme`은 `@v2.5.0`). 페이지 수정은 필요 없습니다. |
| 2.5 | 2.6 | `~> 2.6`으로 고정합니다(`remote_theme`은 `@v2.6.0`). 페이지 수정은 필요 없습니다. |
| 2.6 | 2.7 | `~> 2.7`로 고정합니다(`remote_theme`은 `@v2.7.0`). 페이지 수정은 필요 없습니다. |
| 2.7 | 2.8 | `~> 2.8`로 고정합니다(`remote_theme`은 `@v2.8.0`). 페이지 수정은 필요 없습니다. |
| 2.8 | 2.9 | `~> 2.9`로 고정합니다(`remote_theme`은 `@v2.9.0`). 페이지 수정은 필요 없으며 `.well-known/` 스텁을 쓸 때는 `.github/workflows/pages.yml`의 `include-hidden-files: true` 경고 검사를 확인하세요. |
| 2.9 | 2.10 | `~> 2.10`으로 고정합니다(`remote_theme`은 `@v2.10.0`). 비파괴 선택형 추가이며 페이지 수정은 필요 없습니다. |
| 2.10 | 2.11 | `~> 2.11`로 고정합니다(`remote_theme`은 `@v2.11.0`). 단독 패리티·표준·프런트엔드 보안·문서 개선이며 페이지 수정은 필요 없습니다. |
| 2.11 | 2.12 | `~> 2.12`로 고정합니다(`remote_theme`은 `@v2.12.0`). 비파괴 수정(`doc_reading_time` 순서, 기본 Pages 호환 `SKILL.md.txt`, Track A PDF 권한 가드)과 AAA 스타터 점수표·템플릿 추가이며 페이지 수정은 필요 없습니다. |
| 2.12 | 2.13 | `~> 2.13`으로 고정합니다(`remote_theme`은 `@v2.13.0`). 비파괴 추가(`--image-dims`, `css: compact`, 범용 `summary:`/`sources:`, MCP `2026-07-28` + SEP-2640, WebMCP 이중 바인딩, 접이식 `c: filetree`, `backlinks_graph: global`, 인라인 정적 MathML, Rust 네이티브 `c:` 섹션, `parse_security_txt` 따옴표 제거)이며 페이지 수정은 필요 없습니다. |
| 2.13 | 2.14 | `~> 2.14`로 고정합니다(`remote_theme`은 `@v2.14.0`). 비파괴 추가(Rust `_data/image_dims.yml` 및 네이티브 `c:` 섹션 연결, 32개 로캘 `backlinks-global` i18n, `math.html`/`figures.rb` 보강, OpenAPI 3.2 `QUERY`/`itemSchema`/태그 계층, A2A Agent Card v1.0 `supportedInterfaces`·JWS `signatures`, 무스크립트 Bluesky/Mastodon 댓글, 결정론적 `--shortlinks` `/s/<id>/` + 유지보수 워크플로)이며 페이지 수정은 필요 없습니다. |
| 2.14 | 2.15 | `~> 2.15`로 고정합니다(`remote_theme`은 `@v2.15.0`). 비파괴 추가(Track B `TransformBridge` `image_dims`/`baseurl`/`page_url` 패리티 및 8개 JS 상한 조정, Rust 단독 `c:` 섹션 5종과 `/s/<id>/` 단축 링크 리디렉션, 선택형 `modootoday.code_annotations: true`, 선언형 `script/edge/headers.mjs`, 선택형 `layout: bot-auth` RFC 9421 JWKS 디렉터리, MCP Apps `ui://` 메타데이터)이며 페이지 수정은 필요 없습니다. |
| 2.15 | 2.16 | `~> 2.16`으로 고정합니다(`remote_theme`은 `@v2.16.0`). 비파괴 추가(v2.15 P2 마감, 무스크립트 `code_line_numbers`·`[!code title:...]`·`[!code word:...]`, Rust 단독 `code_annotations`·단축 링크 정리/다국어·`c:` 섹션 4종, RFC 9842 `Use-As-Dictionary`, A2A RFC 8785 JCS/JWS 검증, `modootoday-stubs --ide`, 점진적 CSS 캐러셀, `--csl=chicago`, 안전한 `ipynb` 출력)이며 페이지 수정은 필요 없습니다. |
| 2.16 | 2.17 | `~> 2.17`으로 고정합니다(`remote_theme`은 `@v2.17.0`). 비파괴 추가(`c: tabs` + `[!code title:...]`, `[!code start:N]`, `open_in` `gemini`/`grok`, 선택형 `modootoday.doc_feedback`, Rust 단독 마지막 정적 `c:` 섹션 5종, 오프라인 OpenSSL A2A JWS 검증, MCP `origin.mjs` 엄격 `Origin`/`MCP-Protocol-Version`/`MCP-Session-Id` 검증)이며 페이지 수정은 필요 없습니다. |

어느 업그레이드도 페이지를 고칠 필요가 없습니다. 버전마다 더해진 것:

- 1.2: 새 섹션·히어로 옵션(`bleed:`, `reveal:`, `visual:`과 함께 쓰는 `c: split`). 모두 선택 사항입니다.
- 1.3: `reference` 사이드바(`sidebar: true`)와 패키지 표(`packages:`). 모두 선택 사항입니다.
- 1.4: `packages_compact`와 `packages_position`(선택 사항). `reference` 페이지도 이제 `doc`처럼 알림을 변환합니다.
- 1.5: 기본 모습과 페이지가 테마 CSS·JavaScript를 불러오는 방식이 바뀝니다(아래 참고).
- 1.6: 정적 다이어그램(front matter `diagrams:`, [수식과 다이어그램](../recipes/figures/math-diagrams.ko.md#정적-다이어그램) 참고), 정적 수식(`modootoday.math.mode: static`, `_data/math`의 MathML, [정적 수식](../recipes/figures/math-diagrams.ko.md#정적-수식) 참고), Markdown 표로 만드는 차트(`modootoday.chart`, `c: chart`, `modootoday.chart.src`에 지정한 사이트의 Chart.js가 그림, [차트](../recipes/figures/charts.ko.md) 참고), `c: widget`이나 `widget:`으로 놓는 직접 만든 custom element인 위젯(`modootoday.scripts`의 `element:`, [위젯](../recipes/figures/widgets.ko.md) 참고), 모두 선택 사항. `modootoday.math.base`는 로더가 쓰는 직접 호스팅 KaTeX 경로를 줄여 줍니다. `modootoday-check`는 이제 JSON-LD 안에 하나만 들어 있는 객체(`offers`, `organizer` 등)도 검사하고, 문제는 경고로 알려 줍니다. 다음 메이저 버전부터는 오류입니다([검사](structured-data.ko.md#검사) 참고). 빌드는 그대로 통과하지만 `--strict`에서는 실패합니다. 스타터의 데모 빌드에는 쇼케이스 막대나 알약을 표시할 수 있습니다(`modootoday.showcase`, 데모 전용 설정 파일에 넣음. [스타터 데모 쇼케이스](../reference/showcase.ko.md) 참고). 이때 모든 페이지에 `noindex`가 붙습니다.
- 1.7: 행사의 `tickets:`에 `{url, price, currency}` 맵도 쓸 수 있어 판매 정보에 가격이 들어가고 정보 목록에 가격 행이 생깁니다([상세 페이지](../layouts/detail/index.ko.md#행사) 참고). `schema.offers` 없이 `tickets:`에 URL만 적으면 `modootoday-check`가 맵 형식을 알려 주는 경고를 냅니다. URL만 적은 페이지도 이전과 똑같이 빌드됩니다. `modootoday.pwa`(기본값 꺼짐)로 사이트를 설치할 수 있습니다. `enabled: true`와 `modootoday-stubs . --pwa --write`로 사이트 제목, `theme_color`, 브랜드 마크나 직접 지정한 아이콘으로 만든 웹 앱 매니페스트를 연결합니다([설치할 수 있는 사이트](../recipes/pwa.ko.md) 참고). `enabled: true`면 서비스 워커가 테마 파일과 방문한 페이지를 보관해 오프라인에서 읽을 수 있고(스텁 작성기가 `sw.js`와 오프라인 페이지도 씁니다), `enabled: kill`은 방문자 기기에서 워커를 제거합니다. 테마 파일이 바뀌는 배포는 독자에게 새로고침 버튼이 있는 알림을 띄우고, 페이지만 바뀐 배포는 알림 없이 적용됩니다. 이 키가 없는 사이트는 같은 HTML로 빌드되며, gem에는 `assets/modootoday/` 아래 아이콘 파일 세 개가 더해집니다.
  - 1.7에서 직접 켜는 기능은 이 밖에도 있습니다([설정](configuration.ko.md)의 키). 설치한 앱을 위한 `c: install` 섹션과 `pwa.shortcuts`, `pwa.screenshots`, 각 `##`·`###` 제목 끝에 자기 링크를 다는 `modootoday.heading_anchors: true`, `diagrams:` 항목의 `min_width`와 번역 페이지 자신의 다이어그램 쌍([수식과 다이어그램](../recipes/figures/math-diagrams.ko.md#정적-다이어그램) 참고), `modootoday-check --links`, 피드를 위한 블로그·작성자·아카이브·문서 확장 페이지의 front matter `feed:`와 `author:`, `feed_source:`, `releases_feed:`([작성자와 피드](../layouts/blog-news/index.ko.md#작성자와-피드) 참고), `edit_url: auto`와 `build_link: true`, 피드백 링크 줄인 `modootoday.feedback`, `modootoday.banner: {release: latest}`, `modootoday.print: true`입니다. 설정하기 전에는 아무것도 바뀌지 않으며, 피드백 줄과 제목 앵커도 켰을 때만 나타납니다.
  - 다음은 새 설정 없이도 기존 사이트의 출력을 바꿉니다. `modootoday.feed: true`인 사이트에서는 `category`나 `tag`가 없는 블로그 목록의 소개 아래에 피드 구독 링크가 생깁니다(front matter `feed: false`로 뺄 수 있습니다). `image:` 없이 히어로 이미지나 포스터가 있는 페이지는 이제 `og_image`보다 그 그림을 `og:image`로 쓰고, 알 수 있으면 `og:image:alt`와 이미지 크기도 더합니다. 목차 목록은 지금 읽는 섹션을 표시하며, 목록이 있는 페이지에서 작은 스크립트를 불러옵니다. 사이드바가 있는 문서 페이지에는 body 클래스 `mt-body-sidebar`가 붙습니다. `_layouts/default.html`을 덮어쓴 사이트는 넓은 문서 틀을 그대로 유지하고, 이 클래스를 출력하면 첫 화면도 같아집니다.
- 1.8: `llms.txt`를 위한 `modootoday.llms`(`group_by: nav`와 `optional:` 링크). 선택 사항입니다. 설정이 없어도 `llms.txt`는 Markdown 버전이 있을 때만 그 버전을 링크하고(없으면 페이지 URL), `/search.json`은 오류·리디렉션·Markdown 버전·llms·피드 페이지를 빼며, `llms-full.txt`는 제목으로 시작하고 페이지마다 출처를 표시합니다. `modootoday-check --twins`는 `llms.txt`의 같은 사이트 링크가 모두 열리는지 확인합니다. 1.8.1: `/search/?q=` 링크로 검색 페이지에 결과가 채워지고, 행이 많은 가로 차트는 모든 행 이름이 보이도록 높아집니다.
- 1.9와 1.10: 새 키는 없습니다. saas·help-center 스타터(1.9)와 마지막 여덟 개(1.10)가 라이브 데모가 있는 템플릿 저장소가 되었습니다([스타터 사이트](install.ko.md#스타터-사이트) 참고). 기존 사이트에는 레이아웃 수정만 들어갑니다.
- 1.11: 선택 사항인 `modootoday.color`(색 입력 세 가지, [브랜드 토큰](../recipes/brand-tokens.ko.md#색-입력-세-가지) 참고), `modootoday.preset`(다섯 가지 모습, [프리셋](customize.ko.md#프리셋) 참고), `modootoday.embed_consent`, `c: details`와 `c: faq`의 `exclusive: true`. 포커스 링은 `--mt-focus-color`, `--mt-focus-width`, `--mt-focus-offset`으로 정하는 윤곽선 하나입니다.
  - 다음은 새 설정 없이도 기존 사이트의 출력을 바꿉니다. 지원하는 브라우저에서는 페이지가 문서 간 뷰 전환으로 서서히 바뀝니다(동작 줄이기를 요청한 독자에게는 없고, `modootoday.view_transitions: false`로 끕니다). 모든 사이트가 독자의 대비 높이기 설정을 따라 더 강한 색 구성을 쓰고, 그때 포커스 링은 3px로 넓어집니다. 브라우저가 자동 높이로 애니메이션할 수 있으면 세부 정보와 FAQ 패널이 부드럽게 열립니다.
- 1.12: `modootoday.color.accent`를 설정하면 차트 계열 색이 그 색을 따르고, `accent_foreground` 때문에 계열 1의 대비가 3:1보다 낮으면 `modootoday-check`가 경고합니다. 프리셋을 쓰면 studio, editorial, product, stage가 홈 페이지와 최소 셸의 첫 동작도 꾸밉니다.
- 1.13: `radius-pill`과 `radius-mark` 토큰이 알약 모양 요소, 칩, 태그, 배지, 브랜드 마크의 모서리를 정합니다. `layout: podcast-feed`가 팟캐스트 RSS 피드를 씁니다([팟캐스트 피드](../layouts/detail/index.ko.md#팟캐스트-피드) 참고). JSON-LD가 페이지 내용을 더 많이 담습니다([구조화 데이터](structured-data.ko.md) 참고).
  - 다음은 새 설정 없이도 기존 사이트의 출력을 바꿉니다. 프리셋을 쓰면 버튼 줄의 첫 링크만이 아니라 모든 주요 동작이 프리셋을 따릅니다. 마케팅 페이지 제목은 h1 크기와 프리셋의 굵기를 씁니다. `layout: wide` 페이지의 본문은 읽기 폭에서 줄바꿈됩니다. 가격 그리드는 추천 요금제의 버튼만 채우고 그 요금제에 테두리를 두릅니다. 모든 레이아웃의 열이 헤더 로고에서 시작하고, 크롬이 없는 페이지는 푸터를 뺍니다. `modootoday.feed`가 `false`가 아니면 `/feed.xml` 페이지가 있을 때마다 head가 그 피드를 링크합니다. `og:locale`은 지역 형식(`ko_KR`)을 쓰고 페이지의 다른 언어를 `og:locale:alternate`로 적으며, 번역한 글은 `hreflang`으로 서로 링크하고, `layout: error` 페이지는 `noindex`입니다.
- 1.14: 선택 사항인 Search v2 언어별 샤드와 제목 앵커, `modootoday.webmcp`(`document.modelContext` 전용), `modootoday.robots`(`image_preview`, `bing_grounding`, `bing_training`), `sections:`의 `nosnippet: true`, `llms-<section>.txt` 샤드, Liquid 전용 `layout: sitemap`, `modootoday.translation_lag`와 `modootoday-stubs --source-revs`, `layout: robots`의 `usage_ai_training:`·`content_usage:`·`schemamap:`, `layout: schemamap`과 `layout: schema-feed`(`.jsonl`), Static Agent Marketplace `0.1.0-draft`용 `modootoday-marketplace`([AI 에이전트](agents.ko.md#static-agent-marketplace) 참고).
  - 다음은 새 설정 없이도 기존 사이트의 출력을 바꿉니다. `layout: author`와 `layout: profile`이 `Person` `mainEntity`가 포함된 `ProfilePage`를 내보내고 기사는 저자 `@id` 노드를 연결합니다. 비본문 크롬의 허용 태그에 `data-nosnippet`이 붙고, `/llms.txt`가 있을 때 페이지가 `rel="describedby"`로 연결합니다. `modootoday-check`는 Schema.org v30 `Quantity` 하위 타입 규칙을 검사합니다.
- 1.15: `modootoday.records.<set>`에 맵 형식 데이터용 `list:` 키가 추가되고, `data: agent_marketplace`일 때 `key:`·`title:` 기본값이 `name`이 되며 `marketplace_plugin:`·`marketplace_skill:` front matter가 자동 생성됩니다([생성 페이지](../recipes/generated-pages.ko.md) 참고). 레코드 정보 목록은 `{name, url}` 맵을 안전한 URL 검증과 함께 표시합니다. `modootoday.marketplace`가 설정된 스타터 워크플로는 CI에서 `modootoday-marketplace . --check`를 실행합니다.
- 1.16: `modootoday.pwa`가 켜져 있을 때 페이지 동작 메뉴에 "오프라인에서 보기" / "오프라인 저장 삭제" 버튼이 추가됩니다(Cache API로 현재 페이지와 동일 출처 하위 리소스를 저장·제거하며 JS/SW 미지원 시 숨김, [설치할 수 있는 사이트](../recipes/pwa.ko.md#오프라인에서-읽기) 참고). `_data/contributors.{yml,json}`이나 `site.github`를 읽는 Liquid 전용 `c: contributors` 섹션과 빌드 타임 저장소 수치(JS·런타임 네트워크 호출 없음, `modootoday-check`가 필수 필드·URL 스킴 검증), 초기 로드 시 서드파티 요청이 없는 선택형 클릭-투-로드 `modootoday.comments`(`provider: giscus`) 파사드와 CSP 예외 문서([CSP](../recipes/csp.ko.md#댓글)), 자동 로드 댓글 스크립트·iframe 차단 검사 규칙이 추가됩니다.
- 1.17: 다음 메이저 버전을 대비한 비파괴 브리지(`modootoday-check --strict-schema` / `modootoday.schema.strict: true`, 구 Sass 파셜 경로 섀도잉 경고와 [커스터마이즈](customize.ko.md) 매핑표, diff 가독성과 Jekyll 4 라인 마크 훅 문서, `c: details`·`c: faq`·`c: accordion`의 선택형 `exclusive: true | false | <group>`), 기계 판독 가능 표준 레지스트리(`lib/modootoday/schema/standards.yml`), SRI·PWA·WCAG·DTCG·피드·Schema.org v30·WebMCP·RFC 8615 검사 강화, 바이트 동등성을 유지하는 Liquid/Sass 배선 최적화와 병렬 CI, README·CONTRIBUTING·변경 이력·`AGENTS.md`·그룹화 `llms.txt` 가독성 개선이 추가됩니다.
- 1.18: 기존 사이트를 깨뜨리지 않는 빌드·CI 속도 개선입니다. Track A 스타터 워크플로용 결정론적 무의존성 `modootoday-cli` GitHub Release 타볼(`SHA256SUMS`와 오프라인 Sigstore 번들, `permissions: contents: read`, `--links`용 `nokogiri` 선택 사항), Track B Actions 워크플로용 엄격한 키의 `.jekyll-cache` 캐시(`--incremental` 미사용), 병렬 `docs site QA` 샤딩(`QA_SHARD`)과 320px 표 리플로우 반올림 수정, `1.x` 호환 스타일시트 연결 정리, 히어로 `fetchpriority="high"` 및 무스크립트 `reading_progress` 회귀 검사가 추가됩니다. [성능](performance.ko.md#빌드와-ci-성능)을 참고하세요.
- 1.19: 선택형 `layout: security-txt`(RFC 9116, `/.well-known/security.txt`)와 `layout: speculation-rules`(WICG JSON, CSP 안전) 및 `modootoday-check` 검증(TDMRep은 코어 제외), 점진적 `view-transition-class: mt-chrome`, WCAG 2.2 SC 2.5.8 터치 대상 크기 감사, 테마 스크립트의 Trusted Types DOM 싱크 정리(원시 HTML 싱크 제거), 검색 샤드와 제목 앵커를 재사용하는 선택형 `modootoday.search.palette: true` 네이티브 `<dialog>` 명령 팔레트, 에지 `Accept: text/markdown`과 RFC 8288 `Link` / `Speculation-Rules` 레시피([AI 에이전트](agents.ko.md#에지-콘텐츠-협상), [CSP](../recipes/csp.ko.md#speculation-rules와-trusted-types))가 추가됩니다.
- 1.20: Liquid 경로 매칭, 헤더·사이드바 전환기, 버전별 내비게이션(`nav:`), 구버전·미리보기 `data-nosnippet` 안내, 기본 `noindex_older` robots·사이트맵 제외, `search.json` 범위 제한을 갖춘 선택형 버전별 문서(`modootoday.versions`)와, 조건부 `push-worker.js`, 클릭 전용 권한 요청, POST 실패 롤백, RFC 8292 P-256 공개키 검증, 동일 출처·스코프 알림 URL 검사를 포함한 선택형 BYO 웹 푸시(`modootoday.pwa.push`, `c: push`)가 추가됩니다.
- 1.21: 교재·논문용 선택형 인쇄 확장(`modootoday.print: {size: A4|Letter, footer: "..."}`, `author`/`authors`와 선택형 `affiliations`/`keywords`를 쓰는 페이지 `print: workbook|paper`, 섹션 `print: false|only|{break: none, page: landscape}`, 양식 지정 페이지의 `---` 쪽 자르기 및 `details`/FAQ 펼침 인쇄, `.mt-math`를 제외한 화면·인쇄 자동 번호), `modootoday-check` 인쇄 검증, 헤드리스 Chromium 실제 PDF QA 검사, 비공개 `print` 스타터 초안(`example/print/`)이 추가됩니다. 기존 `print: true` 출력은 바뀌지 않습니다.
- 1.22: `modootoday.print`가 켜져 있을 때 페이지 도구 메뉴에 나타나는 "인쇄 / PDF로 저장" 버튼(`print.js`, `data-mt-print-act`, `page_actions.print`, Markdown 버전이 없어도 동작, 엄격한 CSP 준수, `menu.js`의 표시 버튼 화살표·Home·End 키보드 탐색), 테마 버전 `>= 1.22.0` 스타터 발행 시 `modootoday-marketplace --write` 자동 동기화, 집계 검사 이름을 유지하는 병렬 CI(`github-pages`, `jekyll39`) 및 Lighthouse 예산 샤딩, 그리고 `docs/` 사이트의 `modootoday.search.palette: true`·`modootoday.schema.strict: true`·`docs/speculation-rules.json` 적용이 추가됩니다. `modootoday.print`를 쓰지 않는 사이트의 마크업은 바뀌지 않습니다.
- 1.23: 선택형 2패스 헤드리스 Chromium PDF 빌드(`script/pdf/build-pdf.mjs`, `script/pdf/outline.mjs`, 북마크 불일치 차단 및 `textContent` 전용 `[data-mt-pdf-toc]` 목차 채우기), 조건부 스타터 워크플로 PDF 단계(`>= 1.23.0` 및 `modootoday.print.pdf: true`, 조건부 `fonts-noto-cjk`), 비파괴 front matter 표 캡션(`tables: [{index, caption}]`, `mt-t` 카운터, 23개 언어 `print.table`), 머리글(`modootoday.print.header`), 교재 표지 메타데이터(`edition`, `date`, `author`/`authors`), 쪽 나눔·북마크 다듬기, 자체 완결형 [인쇄 및 PDF 마이그레이션](../recipes/print-migration.ko.md) 체크리스트와 `test/fixtures/sites/print-guide/` 픽스처가 추가됩니다. 기존 `print: true` 출력과 `md-components v1`은 바뀌지 않습니다.
- 1.24: 선택형 Search v2 확장(`fuzzy`, `synonyms`, 가중 랭킹, `facets`, `assets/js/modootoday/chrome/search/` 지연 로드), 표준 라이브러리 전용 OpenAPI 3.x 정적 생성기(`modootoday-stubs --openapi=SPEC`), 선택형 `script/media/{images,og-cards}.mjs`, 빌드 시점 `modootoday.backlinks: true`, `layout: feed`를 감싼 얇은 `layout: changelog-feed`, 선택형 SAM `0.2.0-draft` / Agent Skills Discovery `0.2.0`(`lib/modootoday/marketplace/v02/`), `modootoday.marketplace`의 `aipref` / `c2pa` 사이드카 검증, `QA_TT=1` Trusted Types 강제 감사, `webmcp.js` `AbortSignal` 검사, `docs/recipes/standards/`·`docs/recipes/media/` 레시피가 추가됩니다. 기존 기본값(`0.1.0-draft`, `backlinks: false`)은 바뀌지 않습니다.
- 2.0 (**호환성 변경**): 구 Sass 파셜 경로 37개(`core/chrome/`, `core/inline/`, `section/showcase/`, `section/structure/`)를 제거해 섀도잉 시 오류로 보고합니다([구 Sass 파셜 경로](customize.ko.md#구-sass-파셜-경로-다음-메이저-마이그레이션-매핑표) 참고). `modootoday-check`의 중첩 JSON-LD `strict-schema` 기본값을 `true`로(`--no-strict-schema` / `modootoday.schema.strict: false`로 해제 가능), `script/tokens-json` 기본 형식을 `$schema`가 포함된 DTCG `2025.10`으로(`--format=legacy` 지원) 전환합니다. `search.js`를 `chrome/search/{loader,query,fuzzy,rank,facets}.js`로 분리하고, 선택형 해시 기반 ESM 매니페스트(`modootoday.asset_version: hash`, `_data/esm_manifest.json`), 콜로케이션 컴포넌트 투영 시범(`src/components/content/callout/`, `script/components/components-build --check`), 점진적 CSS Anchor Positioning(`@supports (position-anchor: --mt-zoom)`)을 도입하며 ```` ```diff ```` 블록과 점진적 `tabs.js`를 유지합니다(`adr:modootoday/20261216141824`). 잔여 `md-*` / `--md-*` CSS 별칭은 없습니다.
- 2.1: 결정론적 Sveltia CMS 스키마 생성기(`modootoday-stubs --cms=sveltia [--out=admin]`, [Sveltia CMS 설정](../recipes/standards/sveltia-cms.ko.md)), 다국어 OpenAPI `c: tabs` 샘플(`cURL`/`JavaScript`/`Python`) 및 선택형 클릭 실행 `openapi-try.js` 파사드(엄격한 CSP, HTTPS 전용, 초기 네트워크 없음), 무의존성 stdio Docs MCP 서버(`script/mcp/docs-mcp.mjs`)와 Cloudflare Worker `/mcp` 레시피([Docs MCP 브리지](../recipes/standards/mcp-bridge.ko.md)), `docs/guides/tools/` 아래 순수 정적 엄격 CSP 테마 커스터마이저를 추가합니다. 기존 `2.0` 기본값은 바뀌지 않습니다.
- 2.2: 선택형 Track B Pagefind 색인(`modootoday.search.engine: pagefind`, `!remote?`·`>= 2.2.0` 워크플로 게이트, Track A는 Search v2 유지), 2차 `src/components/content/` 콜로케이션 확장, CSS 자산 해싱(`script/assets/css-manifest.mjs`, `_data/css_manifest.json`, `_includes/modootoday/assets/css-hashes.html`, [Pagefind와 자산 해싱](../recipes/standards/pagefind-and-hashing.ko.md)), 쿠키 없는 선택형 분석(`modootoday.analytics`: `plausible` | `umami` | `cloudflare`), 정적 폼 HTTPS 검증(`c: subscribe` / `contact`), 샌드박스 클릭 실행 `code-preview.js`([분석, 폼, 코드 미리보기](../recipes/standards/analytics-forms-preview.ko.md))를 추가합니다. 기존 기본값은 바뀌지 않습니다.
- 2.3: 배포 가능한 무의존성 Cloudflare Worker `/mcp` 템플릿(`script/mcp/worker-mcp.mjs`, `wrangler.toml.example`, Streamable HTTP MCP `2025-03-26`, `Accept: text/markdown` 협상, RFC 8288 `Link` 헤더, [Docs MCP 브리지](../recipes/standards/mcp-bridge.ko.md)), OpenAPI 3.1 `webhooks`·상한 있는 로컬 `$ref`·응답 예시와 GraphQL SDL·AsyncAPI 생성기(`modootoday-stubs --spec=graphql:PATH|asyncapi:PATH`, [다중 프로토콜 API 명세](../recipes/standards/api-specs.ko.md)), 표준 라이브러리 BibTeX/CSL-JSON·`.ipynb` 변환기(`modootoday-stubs --academic=bib:FILE|ipynb:PATH`, [학술 출판과 노트북](../recipes/media/academic-publishing.ko.md)), 로컬 개발 래퍼(`script/dev/serve.rb`, [Sveltia CMS 설정](../recipes/standards/sveltia-cms.ko.md))를 추가합니다. 기존 기본값은 바뀌지 않습니다.
- 2.4: 3·4차 콜로케이션(`src/components/` 총 `26/56` 컴포넌트, `components-build` 투영), 점진적 `commandfor` 폴백(`assets/js/modootoday/chrome/invoker.js`)과 Ruby Sass 3.7 호환 CSS `::scroll-marker`(`@supports selector(...)` 미사용), 결정론적 통합 감사 리포트(`modootoday-check --report=json|md`), SSRF 방어 선택형 외부 HTTP 링크 검사(`--links --external`), 번역 지연 추적 CLI(`modootoday-stubs --translation-lag [--json]`, [감사 리포트와 번역 지연 추적](../recipes/standards/audit-and-localization.ko.md))를 추가합니다. 기존 기본값은 바뀌지 않습니다.
- 2.7: 순수 안전 Rouge 호환 Rust 구문 강조기, 선택형 `flat_urls` 디렉터리 샤딩(`--shard-depth=1|2`), 언어별 Search v2 샤드 출력(`search.json`/`search-<lang>.json`, `--no-search`), `jekyll-modootoday watch`, 표준 라이브러리 `jekyll-modootoday-native` CLI(`install`/`doctor`/`path`), 병렬 `push` 테스트를 포함한 4타깃 릴리스 매트릭스(`+ windows-x86_64`), `script/dev/serve.rb --native`, 셸 프롬프트 제거 복사·줄 바꿈 전환·`.mt-code-terminal`·구문 대비 테스트, 선택형 `modootoday-check --freshness[=DAYS]`, `modootoday-stubs --eject=<ns>/<id>|list`, MCP Skills(`skills/list`, `skill://`), 확장된 선언형 WebMCP 폼(`filter_items`, `subscribe_updates`, `api_request`), 명령 팔레트 `<mark>` 스니펫과 빠른 동작을 추가합니다. 기존 `2.6` 기본값은 바뀌지 않습니다.
- 2.8: 선택형 `layout: rsl`(RSL 1.0 `rsl.xml`) + `robots.html` `license:` 지시어, `layout: json-feed`(JSON Feed 1.1), `layout: mcp-card`(`.well-known/mcp.json`), `modootoday.page_actions.open_in`(`claude`/`chatgpt`/`perplexity`), 추적 없는 `modootoday.feedback.endpoint`(`https://`) + `comment:`(`feedback.js`), `doc` `series:`/`series_order:` + `doc_reading_time`(`ko` 분당 400자), 25개 언어 순수 안전 Rust 하이라이터, Tier-3 `--theme-shell` 엄격 CSP HTML 셸, `/__mt_reload` SSE 라이브 리로드를 갖춘 루프백 전용 `jekyll-modootoday serve`를 추가합니다. 기존 `2.7` 기본값은 바뀌지 않습니다.
- 2.9: 선택형 `layout: api-catalog`(RFC 9727 `/.well-known/api-catalog`), `layout: agent-card`(A2A `/.well-known/agent-card.json`), MCP SEP-1649 `/.well-known/mcp/server-card.json`, `pages.yml` `include-hidden-files: true` 경고 가드, `modootoday-check --llms-budget[=TOKENS]`(기본 `100000`), 배포 가능한 에지 Markdown 협상(`script/edge/markdown-negotiate.mjs` + Worker/Vercel/Deno 어댑터), 선택형 `modootoday.link_preview`·`modootoday.backlinks_graph`, Rust 네이티브 `_config.yml` 기본값(`--title`/`--lang`/`--preset`)·전체 `--theme-shell` 크롬·루프백 `/__mt_reload.js` 자동 리로드를 추가합니다. 기존 `2.8` 기본값은 바뀌지 않습니다.
- 2.10: 선택형 오프라인 하이브리드 검색(`modootoday.search.hybrid`, `chrome/search/hybrid.js` BM25F + 선택형 `search-vec.json` 코사인 및 바이그램 폴백), 선택형 샌드박스 JS 콘솔 실행기(`modootoday.code_run`, `src/components/content/code-run/`, Trusted Types `modootoday-code-run`, `sandbox="allow-scripts"`), `layout: mcp-card`의 `format: sep-1649`(기존 평면 JSON 호환 유지), `modootoday-check --code-lint`·`--doc-drift[=MANIFEST]`, Rust 네이티브 `--theme-root=DIR`·`--emit-feeds`·`--no-feeds`(단독 `feed.xml`/`feed.json`/`robots.txt` 및 증분 테마·사이트 자산 복사), JS 자산 상한 최적화(`59`개 컴포넌트)를 추가합니다. 기존 `2.9` 기본값은 바뀌지 않습니다.
- 2.11: Cloudflare `Content-Signal`(`layout: robots`의 `content_signal: {ai_train, search, ai_input}`), 선택형 W3C `layout: tdmrep`(`/.well-known/tdmrep.json`), SARIF 2.1.0 감사 출력(`modootoday-check --report=sarif --output=PATH` 및 네이티브 `--report=sarif`), 오프라인 Int8 벡터 생성기(`modootoday-stubs --search-vectors`, `jekyll-modootoday --emit-vectors`), 공식 테마 스킬 생성기(`modootoday-stubs --agent-skill`), 사전 컴파일 CSS 번들(`script/assets/css-bundle.rb`, `--css-dir`), 네이티브 단독 패리티(`--site-url`, `--no-twins`, `--no-diff-cache`, `--llms-budget`, `--freshness`), CI `QA_TT=1` 강제 감사, 누락된 기능 CSS 시트 9개, 30개 언어 JS 레이블을 추가합니다. 기존 `2.10` 기본값은 바뀌지 않습니다.
- 2.12: `_layouts/doc.html`의 `doc_reading_time` 삽입을 `sections.html` 실행 뒤(`.mt-summary`가 있으면 바로 뒤, 없으면 `</h1>` 바로 뒤)로 옮겨 `.mt-hero-lead`, `.mt-hero-plain`, `<h1>` -> `.mt-summary` 인접성을 보존합니다(`adr:modootoday/20261226220001`). `ThemeSkill`(`--agent-skill`)이 기본 Pages 호환 `SKILL.md.txt`(`layout: null`, `index.json` SHA-256과 일치하는 원문 Markdown 바이트)를 출력하며 `modootoday-check` 바이트 해시 검증과 `script/release-prep` 자동 동기화를 더합니다. Track A `pages-pdf.yml.erb` `_site/` 소유권 가드를 유지하고, AAA 스타터 엔진(`adr:modootoday/20261226220002`: `modootoday-check --aaa` 텍스트/JSON/SARIF 점수표, 기본 권고·`AAA_STRICT=1` 실패 `rake starters:aaa`, `>= 2.12.0` 조건 스타터 `pwa`/`search-vectors`/`agent-skill` 스텁 동기화, AAA 온보딩 `README.md.erb` `<=150L`, `pages.yml.erb`의 `search-vectors --check`, `csp: true` 스타터 `QA_TT=1` 검사)을 추가합니다. 기존 `2.11` 기본값은 바뀌지 않습니다.
- 2.13: 빌드 시점 `modootoday-stubs SRC --image-dims [--write|--check]`(AVIF `ispe` 박스 파싱이 추가된 공용 `Modootoday::ImageSize`, 정렬된 `_data/image_dims.yml`, Liquid·`jekyll-modootoday-transform` 자동 `width`/`height`/`decoding="async"` 주입, `ABI_VERSION = 1`), 선택형 `modootoday.css: compact` 모드(`modootoday-components.css` + 조건부 `modootoday-sections.css`), `print/paper.css` gzip 상한 상향(`768 B`)(`adr:modootoday/20261227073001`); 13개 콘텐츠 레이아웃 파일 전체에 대한 범용 `summary:`/`sources:` 렌더링(`detail`은 `project`, `case-study`, `job`, `event`, `episode`, `record` 포함, 그 외 `directory`, `reference`, `course`, `book`, `changelog`, `glossary`, `roadmap`, `feature`, `download`, `pricing`, `legal`; `answer.rb` `SUPPORTED`에는 `status` 포함)과 중복 출력 가드(`adr:modootoday/20261227073002`); MCP `2026-07-28` 무상태 코어(`server/discover`, `MCP-Protocol-Version` 헤더 협상, `2025-03-26` 호환), SEP-2640 `skills/list`·`skills/get` RPC, `layout: mcp-card`의 추가형 `protocolVersions`, WebMCP 이중 바인딩(`document.modelContext ?? navigator.modelContext` + 선택형 `waitForToolsUntil`, `search.js` 지연 import 가드 확장)(`adr:modootoday/20261227073003`); 선택형 무스크립트 접이식 `c: filetree`(`collapse: true`, 선택형 `open: true`), 선택형 `modootoday.backlinks_graph: global`(최대 120노드, `backlinks-global.js` 동적 import, 시맨틱 폴백 목록), `modootoday.math.mode: static`의 인라인 정적 MathML(`$...$`, `kind: "inline"`, `<span class="mt-math-inline">`)(`adr:modootoday/20261227073004`); `parse_security_txt` 바깥 따옴표 제거, 빈 `url:` `robots.txt` Sitemap 안내 개선, Rust 네이티브 `c:` 섹션 렌더링(`crates/jekyll-modootoday-render/src/standalone/sections.rs`: `callout`, `cards`/`features`, `steps`, `faq`)(`adr:modootoday/20261227073005`)을 추가합니다. 기존 `2.12` 기본값은 바뀌지 않습니다.
- 2.14: `v2.13` 후속 과제를 마무리합니다. `backlinks-global.test.js`를 `test/js/doc/`으로 옮겨 CI에서 실행되게 하고, `backlinks-global.js`의 현지화 `data-label-filter-placeholder`/`data-label-filter-aria` 연결과 30개 언어 파일(`i18n/` 총 32개 파일)의 7개 신규 키 추가, `math.html`의 `<pre>`/`<code>` 태그 매칭·후행 태그 계수 및 `figures.rb`의 역슬래시 홀짝 스캔(`\\$x$`), 단독 Rust 파이프라인의 `_data/image_dims.yml`(심볼릭 링크 안전 `standalone/image_dims.rs`) 및 네이티브 `c:` 섹션(`callout`, `cards`/`features`, `steps`, `faq`) 연결을 완료합니다(`ABI_VERSION = 1`, `adr:modootoday/20261227203501`). 또한 OpenAPI 3.2 `QUERY` 메서드·`itemSchema` 스트리밍 미디어 유형(`text/event-stream`, `application/x-ndjson`, `application/jsonl`, `application/json-seq`)·순환 안전 계층형 `tags` 이동 경로(`parent`, `kind`, `summary`)를 `lib/modootoday/stubs/openapi/v32.rb`에 추가하고(`adr:modootoday/20261227203502`), A2A Agent Card v1.0 지원(`protocolVersion: "1.0"`, 추가형 `supportedInterfaces` 및 RFC 7515/8785 JWS `signatures`, 기본 `"0.3.0"` 유지, `adr:modootoday/20261227203503`), 무스크립트 클릭-투-로드 `modootoday.comments` `provider: bluesky | mastodon`(`bluesky_handle`, `mastodon_host`, 페이지별 `comments_url`/`bluesky_uri`/`mastodon_url`, 초기 스크립트·네트워크 0건, `textContent` 전용 DOM, `adr:modootoday/20261227203504`), 결정론적 `modootoday-stubs SRC --shortlinks [--write|--check|--json|--quiet]`(`/s/<id>/` 정적 리디렉션, `_data/shortlinks.yml`, `short_id:` front matter, `page-actions`의 "단축 링크 복사" 버튼)와 주간 `maintenance.yml.erb` 템플릿([단축 링크와 유지보수 워크플로](../recipes/system/maintenance-workflow.ko.md), `adr:modootoday/20261227203505`)을 추가합니다. 기존 `2.13` 기본값은 바뀌지 않습니다.
- 2.14.1: `c: filetree` `<details><summary>`의 터치 대상 크기(`min-block-size: 1.5rem`, `line-height: 1.75`, WCAG 2.2 SC 2.5.8)를 바로잡고, Kramdown HTML의 한 줄 인라인 `$...$` 정적 수식을 선형 순수 Liquid 패스로 렌더링하며, Liquid `image-dims.html`과 Rust `transform_image_dims` 양쪽에서 `page.url` 기준으로 상대 `../` 이미지 경로를 해석합니다.
- 2.15: Track B `TransformBridge`가 `<img `가 있을 때 `_data/image_dims.yml` 기준으로 변환을 실행하고 `image_dims`·`baseurl`·`page_url`·`code_annotations`를 전달하도록 수정하며, `_includes/modootoday/assets/registry.html`의 상한 근접 JS gzip 예산 8개를 조정합니다(`webmcp` 896, `backlinks-graph` 1920, `menu` 896, `chart-interactive` 2304, `search-hybrid` 3968, `push` 1792, `palette` 2944, `chips` 896; `adr:modootoday/20261228194501`). 단독 Rust 엔진(`ABI_VERSION = 1`, 신규 의존성 없음)에 `c:` 섹션 5종(`filetree`, `details`, `quote`, `cta`, `timeline`)과 `_data/shortlinks.yml` 기반 결정론적 `/s/<id>/index.html` 리디렉션(`global_digest` 포함)을 추가합니다(`adr:modootoday/20261228194502`). 선택형 `modootoday.code_annotations: true`(기본 `false`)로 JS 없이 구문을 보존하는 `[!code ++]`, `[!code --]`, `[!code highlight]`, `[!code focus]` 후행 주석 마커(Liquid/Rust 패리티)를 추가하고([코드 주석](../recipes/docs/code-annotations.ko.md), `adr:modootoday/20261228194503`), 선언형 에지 응답 헤더(`script/edge/headers.mjs`: `Content-Usage`, `Content-Signal`, `Speculation-Rules`, RFC 8288 `Link`), 선택형 `layout: bot-auth`(`/.well-known/http-message-signatures-directory`, RFC 9421 공개 전용 JWKS 디렉터리), 선택형 MCP Apps `ui://` 메타데이터(`script/mcp/lib/apps.mjs`, `/mcp-apps.json` 또는 `/_data/mcp_apps.json`)를 추가합니다([Web Bot Auth와 MCP Apps](../recipes/system/bot-auth-and-mcp-apps.ko.md), `adr:modootoday/20261228194504`). 기존 `2.14` 기본값은 바뀌지 않습니다.
- 2.16: `v2.15` P2 항목을 마감하고(MCP Apps `initialize` `capabilities.ui: {}`, `mimeType` 허용 목록, HTML `resources/read` 기본 `_meta.ui.csp`, `css-manifest.mjs` Liquid `imports.html` 파셜 해싱, `registry.html` 150줄 이내 정리, AAA 탐색 점검에 `http-message-signatures-directory`·`mcp-apps.json` 추가; `adr:modootoday/20261229011501`), 무스크립트 Expressive Code DX(`modootoday.code_line_numbers: true`, `[!code title:...]`, `[!code word:...]`; `adr:modootoday/20261229011502`), 단독 Rust 패리티(`code_annotations`/`code_line_numbers` 설정·캐시 지원, `prune_shortlinks`, 재귀 `%252e%252e` 디코딩 차단, 9개 로캘 단축 링크 리디렉션, 네이티브 `pricing`/`linkcards`/`params`/`gallery` `c:` 섹션; `adr:modootoday/20261229011503`), RFC 9842 `Use-As-Dictionary`(`script/edge/dictionary.mjs`), A2A v1.0 RFC 8785 JCS/JWS 검증(`agent_card_jcs.rb`), `modootoday-stubs SRC --ide`([압축 사전과 IDE 스키마](../recipes/system/compression-dictionaries-and-ide.ko.md), `adr:modootoday/20261229011504`), 점진적 CSS 캐러셀(`@supports (scroll-marker-group: after)`), `--csl=chicago`, 안전한 `ipynb` 출력(`text/markdown`, `text/latex`, 정제된 정적 `image/svg+xml`; `adr:modootoday/20261229011505`)을 추가합니다. 기존 기본값은 바뀌지 않습니다.
- 2.17: `c: tabs` + `[!code title:...]` 호환성(`tabs.js` 안전 DOM 래핑), 무스크립트 시작 줄 번호 `[!code start:N]`(`1..999999`, `data-mt-ln` + CSS `attr(data-mt-ln)`), `registry.html` 압축 정리(`adr:modootoday/20261229104501`), `modootoday.page_actions.open_in`의 `gemini`/`grok` 확장과 선택형 무스크립트·무추적 `modootoday.doc_feedback`(`adr:modootoday/20261229104502`), 단독 Rust `sections/` 모듈 재구성과 마지막 정적 `c:` 섹션 5종(`install`, `subscribe`, `tabs`, `accordion`, `split`) 완전 패리티(`adr:modootoday/20261229104503`), 오프라인 표준 라이브러리 OpenSSL A2A JWS 서명 검증(`well_known/jcs/verify.rb`) 및 엄격한 MCP 에지 `Origin`·`MCP-Protocol-Version`·`MCP-Session-Id` 검증(`script/mcp/lib/origin.mjs`; `adr:modootoday/20261229104504`)을 추가합니다. 기존 기본값은 바뀌지 않습니다.
- 2.5: 엄격한 SemVer 2.0.0 및 무잔여 완성 정책(`adr:modootoday/20261225014501`)에 따른 통합 마일스톤 릴리스입니다. **56/56** 컴포넌트 콜로케이션(`components-build --check` 100% 강제), 에지 MCP UTF-8 안전 잘라내기·`resources/*`·`prompts/*`·추가 도구·Deno/Vercel 어댑터([Docs MCP 브리지](../recipes/standards/mcp-bridge.ko.md)), 선택형 BYO `modootoday.ai_search`(`search-chunks`, `ask.js`)와 API 플레이그라운드 v2(DOM JSON 트리, 세션 전용 인증, Go/Ruby/HTTPie 샘플, `graphql-try.js`, [AI 검색과 API 플레이그라운드](../recipes/standards/ai-search-and-playground.ko.md)), JSON Schema `2020-12`·루프백 개발 오버레이·`--federate`·`--snapshot-version`([스키마, 개발 오버레이, 다중 저장소 연합](../recipes/standards/authoring-dx-and-federation.ko.md)), 제본 여백·2단 논문·SVG QR·Marimo `.py`·APA/IEEE CSL·`scale.rb`([인쇄, 학술 변환, 대규모 벤치마크](../recipes/standards/print-academic-and-scale.ko.md)), 선택형 `modootoday.indieweb`·`layout: slides`·대화형 차트·30개 테마 로캘([IndieWeb, 슬라이드, 대화형 차트](../recipes/media/indieweb-slides-and-charts.ko.md))을 추가합니다. 기존 기본값은 바뀌지 않습니다.
- 2.6: 선택형 `modootoday.build` 이중 트랙 빌드 엔진(`modootoday-stubs --precompute` 기반 `_data/build_index.json`, `baseurl` 지원 `NavCache`, `DiffCache`, 페이지·포스트/컬렉션 문서 `OutputCache`, `TransformBridge` 네이티브 컴포넌트 변환, 파일 샤딩 `modootoday-check --jobs=N`)과 3타깃(`linux-x86_64`, `linux-arm64`, `macos-arm64`) Sigstore 증명 네이티브 FFI/CLI 번들(`baseurl`·`--flat-urls` 지원). `modootoday.build`를 켜지 않은 기존 사이트의 Track A 출력은 그대로 유지됩니다.

`sections:` 항목이 `##` 제목보다 적어도 되던 1.0 이전 초안을 쓰고 있었다면, 남은 제목마다 `notes` 같은 이름만 추가하세요. 이제 개수가 같아야 하고, `modootoday-check`가 페이지와 두 개수를 알려 줍니다.

`name:`을 쓴 `resume`이나 `links` 페이지는 사람 이름 대신 파일 이름(`resume.md`)을 보여 주었습니다. Jekyll이 페이지의 `name:`을 파일 이름으로 바꾸기 때문입니다. 키 이름을 `display_name:`으로 바꾸세요. 바꾸기 전에는 페이지 제목이 보이고 `modootoday-check`가 경고합니다.

### 1.x에서 2.0으로 마이그레이션

본문 Markdown 규칙(`RULES.md`의 `md-components v1`)은 그대로 유지됩니다. `1.24`에서 `2.0`으로 옮길 때 아래의 호환성 변경 및 기본값 전환을 확인하세요.

1. **구 Sass 파셜 섀도잉 제거**: `core/chrome/`, `core/inline/`, `section/showcase/`, `section/structure/` 아래에 섀도잉한 파일은 [커스터마이즈](customize.ko.md#구-sass-파셜-경로-다음-메이저-마이그레이션-매핑표)의 37개 파셜 매핑표를 따라 `components/<ns>/_<id>.scss`로 옮기세요. 이제 `modootoday-check`가 구 경로 섀도잉을 오류로 보고합니다.
2. **중첩 JSON-LD `strict-schema` 기본값 `true`**: 보고되는 중첩 객체 오류를 수정하거나, 마이그레이션 중 임시로 `--no-strict-schema`(또는 `modootoday.schema.strict: false`)를 사용하세요.
3. **DTCG `script/tokens-json` 기본 형식 `2025.10`**: 이전 형식이 필요한 소비자는 `--format=legacy`를 넘기세요.
4. **검색 모듈 분리와 해시 ESM 매니페스트**: `search.js`가 `registry.html` `deps`를 통해 `chrome/search/{loader,query,fuzzy,rank,facets}.js`를 불러옵니다. `modootoday.asset_version: hash`(`_data/esm_manifest.json`, 인라인 `importmap` 없음)로 모듈별 콘텐츠 해시를 선택할 수 있습니다.
5. **콜로케이션 컴포넌트 작성 시범**: `src/components/content/callout/`가 `script/components/components-build --write` / `--check`(`rakelib/fix.rake`, CI)로 결정론적 투영을 수행합니다.
6. **코드 줄 표시와 스크립트 없는 탭**: `adr:modootoday/20261216141824`에서 재검토한 결과, 기본 GitHub Pages 호환성과 WAI-ARIA 동작을 위해 ```` ```diff ```` 블록과 점진적 `tabs.js`를 유지합니다.
7. **`md-*` CSS 별칭**: 잔여 `md-*` / `--md-*` CSS 별칭은 없습니다(`adr:modootoday/20261029224200`).

### 1.5의 모습

1.5는 기본 스타일을 평면적이고 중립적으로 바꿉니다. 중립 회색 단계, 불투명한 4rem 헤더, 메뉴와 검색 결과 말고는 그림자 없음, 테두리만 있는 알림, 떠오르지 않는 버튼과 카드, 굵기 600의 제목, 줄 높이 1.75의 본문입니다. 제목은 더 작고 줄이 고르게 나뉘며(모든 너비에서 h1 2rem, h2 1.5rem, h3 1.25rem), 한국어·일본어·중국어 페이지는 언어별 글꼴 목록을 쓰고, 일본어는 브라우저가 지원하면 구절 단위로 줄을 바꿉니다. 토큰 이름은 그대로이고 값만 바뀝니다. `modootoday.theme_color`의 다크 모드 기본값도 새 페이지 배경인 `#0a0a0a`가 됩니다. 1.4의 색, 크기, 그림자를 유지하려면 토큰 브리지에 이전 값을 넣으세요.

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

`modootoday.theme_color: {light: "#ffffff", dark: "#0d1117"}`도 함께 설정하세요. 헤더의 흐림 효과, 알림의 줄무늬와 배경색, 버튼이 떠오르는 효과는 없어졌으며, 직접 만든 `site_css`로만 되살릴 수 있습니다.

헤더는 모든 너비에서 4rem 높이의 한 줄로 유지됩니다. 64rem보다 좁으면 헤더 링크가 메뉴 버튼(`.mt-nav-sheet`) 안으로 들어가고, 그룹 링크를 줄 안에 다시 늘어놓던 `.mt-nav-flat`은 없어졌습니다. `.mt-nav-flat`에 쓴 규칙은 이제 `.mt-nav-sheet`를 대상으로 바꾸세요. 제목에는 더 이상 `scroll-margin-top`이 없고, 앵커로 이동하면 페이지의 `scroll-padding-top` 덕분에 헤더 아래에 자리 잡습니다. 사이트 이름은 이제 `.mt-site-title` 안의 `span.mt-site-name`입니다. 긴 이름은 줄 안에서 두 번째 줄을 쓰고(64rem보다 좁으면 한 단계 작은 글자), 자리보다 긴 단어는 점 뒤에서("modoo." 다음 줄에 "today") 나뉘며 그래도 안 되면 아무 곳에서나 나뉩니다. 두 번째 줄을 넘는 부분은 글자가 잘리는 대신 말줄임표로 끝납니다. 제목의 `white-space`나 `text-overflow`에 쓴 규칙은 이제 `.mt-site-name`을 대상으로 바꾸세요.

콜아웃, 인용, 그림도 같은 평면 스타일을 따릅니다. 콜아웃은 안쪽 여백 1rem인 가는 테두리 상자이고, 종류 색은 16px 아이콘과 제목에만 들어갑니다. 본문 인용은 시작 쪽에 2px 선이 있고(이전 3px), `c: quote` 섹션은 배경을 채운 카드 대신 같은 선이 있는 큰 인용이 됩니다. 그림, SVG 그림 틀, 임베드의 모서리는 8px(`radius`, 이전 `radius-lg`)이고, 캡션은 14/20이며, `.mt-illustration-tag` 배지는 그림 위를 덮지 않고 그림 위쪽에 놓입니다. 콜아웃 규칙은 핵심 시트에서 빠져 `content/inline.css`로, 그림과 임베드 규칙은 `media/figure.css`로 옮겨 갔고, 이 시트들은 그중 하나가 있는 페이지만 불러옵니다. 부분 파일은 `components/core/inline/` 경로에 그대로 있으므로, 사이트에서 덮어쓴 파일도 계속 적용됩니다. `modootoday.css: bundle`에서는 핵심 시트에 그대로 들어 있습니다.

버튼, 배지, 탭, 카드도 같은 평면 스타일을 따릅니다. 버튼은 높이 40px(히어로에서는 48px)에 14/20 글자, 굵기 500이고, 주요 동작(히어로나 `c: cta` 버튼 줄의 첫 링크, 마케팅 페이지·상세 페이지 레이아웃의 첫 버튼)은 무채색입니다. 전경색으로 채우고 글자는 배경색입니다. 이제 강조색은 기본으로 아무것도 채우지 않습니다. 강조색으로 채운 버튼을 유지하려면 사이트 스타일시트에서 새 훅을 설정하세요: `:root { --mt-button-primary-bg: var(--mt-primary); --mt-button-primary-fg: var(--mt-primary-foreground); }`. 배지는 `accent` 채움 위의 20px 칩이고, 상태 배지는 색을 6px 점으로 보여 주며, 링크인 배지에는 더 이상 밑줄이 없습니다. 탭은 40px이고 선택한 탭 아래에 2px 전경색 막대가 있습니다. 기능 카드와 링크 카드는 섹션에 들어가는 만큼 16rem 열을 채우고(`cols-<n>`은 이제 창이 아니라 섹션의 너비를 기준으로 합니다), 링크 카드는 포커스 링을 카드 전체에 그립니다. 이동 경로에서는 각 화살표가 앞 항목의 끝에 붙습니다.

히어로, 요금제, `c: cta` 섹션도 평면 스타일입니다. 행동 유도 섹션에는 색을 입힌 패널이 없고, 제목과 버튼은 문서 페이지에서는 본문 열의 시작 쪽에, 그 밖의 페이지에서는 가운데에 놓입니다. 히어로 제목 크기는 새 훅 `--mt-hero-title-size`(기본값 `clamp(2.5rem, 1.5rem + 3vw, 3.5rem)`)이고 굵기는 600이며, 라틴 문자에는 -0.04em 자간을 주고 한국어, 일본어, 중국어에는 주지 않습니다. 리드 문단은 18/28이고 너비는 최대 36rem입니다. 쇼케이스 히어로는 같은 너비의 두 열로 나뉘고, 글 뒤에 그라데이션 대신 단색 패널을 두며, 두 번째 동작을 텍스트 링크로 보여 주고, 48rem 미만에서는 장면을 전체 너비 16:9 띠로 보여 줍니다. 강제 색상 모드에서는 사진과 패널을 숨깁니다. 요금제(`c: pricing`과 `pricing` 레이아웃)는 가는 구분선이 있는 하나의 테두리 격자입니다. 추천 요금제는 더 밝은 칸이고 위쪽 모서리에 레이블이 있으며(2px 테두리 없음), 모든 요금제의 버튼은 요금제 너비만큼 넓고 맨 아래에 있습니다. 44rem보다 좁은 격자에서는 요금제가 세로로 쌓입니다. 월간/연간 선택은 고른 쪽을 전경색으로 채웁니다.

글은 `narrow` 너비(40rem)에서 18/28(한국어, 일본어, 중국어는 18/32)로 읽히고, 제목은 `clamp(2.5rem, 2rem + 2vw, 3rem)`이며, 태그 푸터는 페이지 메타 줄 아래에 두 번째 선을 더하지 않습니다. 표지와 본문 이미지는 모서리 8px에 가는 테두리가 있습니다. 글 카드는 상자가 없어집니다. 16:9 표지에 모서리와 테두리가 있고, 제목은 18/28 굵기 600이며 마우스를 올리면 밑줄이 생기고, 요약은 두 줄에서 끝나며, 격자와 매거진 목록은 18rem 열과 2rem 간격을 씁니다. 블로그 목록에도 이제 글과 같은 이동 경로가 보입니다.

푸터는 채움이 없고 여백이 넓어졌으며(위 3rem, 아래 2rem), 이제 테마가 `_data/nav/footer.yml`로 푸터를 그릴 수 있습니다([커스터마이즈](customize.ko.md#푸터) 참고). 검색 결과는 일치한 단어를 표시하고, 오류 레이아웃은 링크만 있는 본문 문단을 칩 줄로 보여 줍니다. 상태 코드는 굵기 600의 전경색입니다(이전에는 굵기 800의 강조색).

모든 레이아웃은 세 가지 너비 중 하나를 씁니다. 본문 글은 `measure`(45rem), 격자는 `container`(75rem), 법적 고지 페이지·링크 페이지·이력서·검색 양식은 `narrow`(40rem)입니다. 상세 페이지, 디렉터리 레이아웃, 마케팅 페이지, 문서 확장의 페이지와 `search` 페이지의 문단과 일반 목록은 이제 컨테이너 전체로 이어지지 않고 `measure`에서 멈춥니다. 열이 넷 이상인 표에서는 첫 열 다음의 코드가 줄바꿈될 수 있어, 그런 표가 스크롤되지 않고 본문 열에 맞습니다.

### 1.5에서 페이지가 테마를 불러오는 방식

핵심 시트에는 토큰, 기본 요소 규칙, 헤더, 내비게이션, 테마 전환 버튼만 남습니다. 나머지 컴포넌트는 그것을 쓰는 페이지만 핵심 시트 바로 뒤에 연결하는 시트로 옮겨 갔고(코드, 콜아웃과 배지, 그림, 페이지 아래쪽 내비게이션, 히어로, 배너), 맥락 시트는 `assets/css/modootoday/<group>/<name>.css`로 옮겨 갔습니다. 규칙과 순서는 같으므로 페이지 모습은 바뀌지 않습니다. 테마 스크립트는 `assets/js/modootoday/<group>/<name>.js`의 ES 모듈(`<script type="module">`)이 되었고, 헤더 검색은 처음 쓸 때 불러옵니다.

- `assets/css/modootoday.scss`를 섀도잉했다면 1.5 버전을 복사하거나 사이트의 사본을 지우세요. 예전 사본도 빌드는 되지만 옮겨 간 컴포넌트가 핵심 시트에도 남아서, 페이지가 그 규칙을 두 번 불러옵니다.
- 테마 시트나 스크립트를 직접 연결했다면(예: `head-custom.html`) 새 경로를 쓰고, 스크립트에는 `type="module"`을 붙이세요.
- 사이트 스타일시트가 테마 컴포넌트를 덮어쓴다면 `site_css`로 연결하세요. 언제나 모든 테마 시트 뒤에 옵니다.
