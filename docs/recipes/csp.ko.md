---
lang: ko
permalink: /ko/recipes/csp/
translation_of: true
source_rev: sha256:e4da4b27c8de
nav_order: 20
nav_title: CSP
title: 콘텐츠 보안 정책
description: unsafe-inline 없이 엄격한 콘텐츠 보안 정책에서 테마를 쓰는 방법입니다. 보낼 헤더와 모든 페이지가 제대로 동작하게 하는 설정을 설명합니다.
last_modified_at: 2026-12-22T23:34:15+00:00
---
# 콘텐츠 보안 정책

## 인라인 항목

테마는 CSS와 스크립트를 `assets/` 아래 파일에서 불러옵니다. 기본값에서 인라인인 것은 두 가지입니다.

| 인라인 항목 | 조건 | 엄격 옵션 |
|---|---|---|
| 사전 페인트 스크립트 (잘못된 색 모드나 숨긴 쇼케이스가 깜빡이는 것을 막음) | `theme-toggle`이 켜져 있고 `color_scheme: auto`, 또는 `modootoday.showcase`를 켬 | `modootoday.csp: strict`면 `assets/js/modootoday/chrome/theme-init.js`를 차단형 스크립트로 불러옴 |
| `<style id="mt-tokens">` | `modootoday.tokens` 또는 `tokens_dark` 설정 시 | 값을 [토큰 브리지](../guides/customize.ko.md#토큰-브리지)(`_sass/modootoday/_site.scss`, 예는 [브랜드 토큰](brand-tokens.ko.md))로 옮기고 키를 제거 |

## 정책

둘 다 처리하면 다음 정책으로 동작합니다.

```text
Content-Security-Policy: default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data:
```

## 정렬한 표 열

`:---`, `:---:`, `---:`로 정렬한 표 열은 예외입니다. kramdown은 정렬을 `style` 속성으로 쓰는데, 이 정책은 그 속성을 막습니다. 그래서 그 열은 기본 정렬로 돌아가고 브라우저는 위반을 보고합니다. 이 정책으로 보내는 페이지에서는 열 정렬을 쓰지 마세요.

## GitHub Pages에서

GitHub Pages는 응답 헤더를 보낼 수 없습니다. 이 지시어들은 `_includes/head-custom.html`의 `<meta http-equiv="Content-Security-Policy">` 태그로 쓸 수 있습니다. 인라인 스크립트를 유지하려면 해시로 허용하세요. 해시는 스크립트가 바뀔 때만 바뀌며 `CHANGELOG.md`에 공지합니다.

## 테마의 검사 방법

테마의 문서 QA는 [엄격한 CSP 데모](https://modootoday.github.io/jekyll-theme-modootoday-docs-starter/ "new-window")를 비롯한 예시 페이지를 이 정책을 응답 헤더로 붙여 보내고, 위반이 하나라도 있으면 실패합니다.

## 수식, 다이어그램, PWA

이 정책에서 수식이나 다이어그램을 넣으려면 [수식과 다이어그램](figures/math-diagrams.ko.md)을 보세요. [정적 다이어그램](figures/math-diagrams.ko.md#정적-다이어그램)과 MathML로 쓴 [정적 수식](figures/math-diagrams.ko.md#정적-수식)은 추가할 것이 없습니다. 페이지가 각 다이어그램을 사이트의 이미지로, 각 수식을 MathML로 보여 주므로 스크립트도 인라인 스타일도 없습니다. KaTeX HTML로 쓴 정적 수식은 KaTeX가 `style` 속성을 쓰므로 `style-src 'unsafe-inline'`이 필요합니다. [차트](figures/charts.ko.md)도 Chart.js가 사이트의 파일이면 추가할 것이 없습니다. Chart.js는 CSSOM으로 canvas 크기를 정하고 `style-src 'self'`는 이를 허용합니다. 문서 QA는 이 정책 아래에서 차트 페이지를 열고 차트에 마우스를 올리고 범례를 눌러 보며, 위반은 0건입니다.

[웹 앱 매니페스트와 서비스 워커](pwa.ko.md)(`modootoday.pwa`)도 더할 것이 없습니다. `manifest-src`와 `worker-src`는 `default-src 'self'`를 따르고, 워커는 인라인 스크립트를 더하지 않습니다. `default-src`가 그보다 좁은 정책이라면 `manifest-src 'self'`와 `worker-src 'self'`가 필요합니다. 외부 엔드포인트로 `modootoday.pwa.push`를 켤 때는 해당 출처를 `connect-src`에 추가하세요.

## 댓글

`modootoday.comments`(`provider: giscus`)를 켠 사이트는 정적 버튼과 `giscus.app`을 명시한 개인정보 안내만 렌더하므로, 초기 로드 시 서드파티 요청이 없고 엄격한 CSP가 그대로 유지됩니다. 독자가 버튼을 눌러 댓글을 불러올 때만 브라우저가 `https://giscus.app/client.js`를 가져오고 `giscus.app` 프레임을 엽니다. 기본 프리셋 밖에 아래 지시어를 명시적으로 추가하세요.

```text
Content-Security-Policy: default-src 'self'; script-src 'self' https://giscus.app; frame-src https://giscus.app; style-src 'self'; img-src 'self' data:
```

`modootoday-check`는 자동 로드 댓글 `<script>`(`giscus.app/client.js`, `utteranc.es/client.js`, `disqus.com/embed.js`)와 댓글 `<iframe>`을 차단해 클릭-투-로드 파사드를 우회하지 못하게 합니다.

## Speculation Rules와 Trusted Types

- **Speculation Rules**: `layout: speculation-rules`는 인라인 `<script type="speculationrules">` 대신 독립 JSON 파일을 내보내 `script-src 'self'`를 유지합니다. 호스트가 커스텀 응답 헤더를 지원하면 `Content-Type: application/speculationrules+json`과 함께 `Speculation-Rules: "/speculation-rules.json"`을 보내세요.
- **Trusted Types**: `assets/js/modootoday/` 모듈은 원시 HTML 및 HTML 파서 싱크(`innerHTML`, `outerHTML`, `insertAdjacentHTML`, `document.write`, `eval`, `new Function`, `DOMParser(..., "text/html")`)를 쓰지 않습니다. `require-trusted-types-for 'script'`를 강제하는 사이트는 해당 기능을 켤 때만 아래 선택 정책을 허용하면 됩니다.
  - 런타임 Mermaid 렌더링(`assets/js/modootoday-mermaid.js`, 삽입 전 `<script>`, `<foreignObject>`, `on*` 속성 제거)을 쓸 때의 `modootoday-mermaid` 정책.
  - `modootoday.pwa`를 켤 때의 `modootoday-sw` 정책(`assets/js/modootoday/pwa/register.js`, `createScriptURL`로 동일 출처 서비스 워커 URL 검증).
  - `modootoday.code_run`을 켤 때의 `modootoday-code-run` 정책(`assets/js/modootoday/content/code-run.js`, `allow-same-origin` 없는 `sandbox="allow-scripts"` `srcdoc`).
  - 샌드박스 코드 미리보기를 쓸 때의 `modootoday-preview` 정책(`assets/js/modootoday/content/code-preview.js`, 내부 엄격 CSP가 적용된 `srcdoc`).
  - 클릭-투-로드 `modootoday.comments`를 쓸 때 `https://giscus.app/client.js`(`GISCUS_ORIGIN`)를 허용하는 `TrustedScriptURL` 정책.
