---
lang: ko
permalink: /ko/recipes/media/indieweb-slides-and-charts/
source_rev: sha256:42467a8ae374
translation_of: true
nav_order: 40
title: IndieWeb, 슬라이드, 대화형 차트
description: 선택형 Fediverse·Webmention 메타데이터 설정, layout slides Markdown 발표 자료 작성, 클릭형 SVG 차트 툴팁과 30개 로캘 사용법입니다.
last_modified_at: 2026-12-25T03:15:00+00:00
---
# IndieWeb, 슬라이드, 대화형 차트

세 기능 모두 기본값은 꺼짐이며 런타임 플러그인, 인라인 스크립트, 외부 CDN 의존성 없이 엄격한 CSP를 지킵니다.

## 1. 선택형 IndieWeb·Fediverse 메타데이터

`_config.yml`에 `modootoday.indieweb`을 지정합니다.

```yaml
modootoday:
  indieweb:
    fediverse_creator: "@docs@example.org"
    webmention: "https://webmention.example.org/receive"
    h_card: true
```

- `modootoday-check`는 `fediverse_creator`(`@user@host`)와 HTTPS 전용 `webmention` URL을 검증합니다(서버 프로세스 미포함).
- `_includes/modootoday/head/indieweb.html`은 설정되었을 때만 `<meta name="fediverse:creator">`와 `<link rel="webmention">`을 출력합니다.

## 2. Markdown 발표 자료 (`layout: slides`)

`layout: slides`와 `---` 구분자로 슬라이드를 작성합니다.

- `assets/js/modootoday/doc/slides.js`가 키보드 탐색(`ArrowLeft`, `ArrowRight`, `Space`, `Home`, `End`, `Escape`), `aria-live` 슬라이드 상태 알림, `innerHTML` 없는 엄격 CSP 동작을 제공합니다.
- 인쇄 시 모든 슬라이드가 유인물 형태로 깔끔하게 출력됩니다(`@media print`).

## 3. 대화형 차트 파사드와 30개 테마 로캘

- **대화형 차트**: `assets/js/modootoday/data/chart-interactive.js`가 클릭 시 정적 차트 데이터 위에 순수 SVG/DOM 툴팁과 계열 토글을 더합니다(CDN·`eval`·`innerHTML` 없음).
- **30개 내장 테마 로캘**: `nl`, `sv`, `cs`, `hu`, `he`(RTL), `bn`, `hi`를 추가했으며 `ruby script/i18n-build --check`로 100% 키·자리 표시자 일치를 검증합니다.

자세한 내용은 [설정](../../guides/configuration.ko.md), [차트](../charts.ko.md), [사이트 번역하기](../../guides/translate-site.ko.md)를 참고하세요.
