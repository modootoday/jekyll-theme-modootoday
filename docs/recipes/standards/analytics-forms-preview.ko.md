---
lang: ko
permalink: /ko/recipes/standards/analytics-forms-preview/
source_rev: sha256:50df30dc77fb
translation_of: true
nav_order: 60
title: 분석, 폼, 코드 미리보기
description: 쿠키 없는 선택형 분석의 정확한 CSP 헤더 설정, BYO 정적 폼 HTTPS 검증과 속도 제한, 샌드박스 클릭 실행 코드 미리보기 사용법입니다.
last_modified_at: 2026-12-24T09:48:19+00:00
---
# 분석, 폼, 코드 미리보기

세 기능 모두 기본값은 꺼짐이며, 초기 페이지 로드 시 쿠키, 추적 스크립트, iframe을 전혀 만들지 않습니다.

## 1. 쿠키 없는 선택형 분석

`_config.yml`의 `modootoday.analytics`에 `plausible`, `umami`, `cloudflare` 중 하나를 지정합니다.

```yaml
modootoday:
  analytics:
    provider: plausible          # plausible | umami | cloudflare
    domain: example.org          # plausible
    src: "https://analytics.example.org/js/script.js"
    integrity: "sha384-..."      # 엄격한 SRI 규칙에서 필수
```

제공자별 필수 키와 정확한 CSP 허용 범위:

| 제공자 | 필수 키 | `script-src` | `connect-src` |
| --- | --- | --- | --- |
| `plausible` | `domain` (선택 `src`; 외부 `https://`는 `integrity` 필수) | `https://plausible.io` (또는 사용자 출처) | `https://plausible.io` (또는 사용자 출처) |
| `umami` | `website_id`, `src` (외부 `https://`는 `integrity` 필수) | 사용자 출처 | 사용자 출처 |
| `cloudflare` | `token` (선택 `src`; 외부 `https://`는 `integrity` 필수) | `https://static.cloudflareinsights.com` (또는 사용자 출처) | `https://cloudflareinsights.com` (또는 사용자 출처) |

출력 태그는 항상 `data-*` 속성만 쓰는 `<script defer>`입니다(인라인 JavaScript 없음). 외부 `https://` 스크립트는 `crossorigin="anonymous"`와 SRI `integrity`를 요구하며, 자체 호스팅 `/...` 경로는 `relative_url`로 렌더링하고 `crossorigin`을 생략합니다. `modootoday-check`는 알 수 없는 제공자, `https://`가 아닌 `src`, 필수 키 누락, 외부 스크립트의 `integrity` 누락을 거부합니다.

## 2. 정적 폼 엔드포인트 보안 위생

`modootoday.subscribe.action`, `contact` `form.action`, `c: subscribe` `sections[].action` URL은 자격 증명(`user:pass@`) 없는 유효한 `https://` 호스트여야 합니다. `modootoday-check`는 `http://`, `javascript:`, `data:`, 제어 문자를 거부합니다.

BYO 폼 백엔드 권장 사항:

1. CORS `Access-Control-Allow-Origin`을 실제 배포 출처로만 제한하세요.
2. 서버 측 속도 제한, 요청 크기 상한, 스팸 차단을 적용하세요.
3. 개인 정보를 정적 저장소 파일에 저장하지 마세요.

## 3. 샌드박스 클릭 실행 코드 미리보기

`assets/js/modootoday/content/code-preview.js`는 `[data-code-preview]` 컨테이너에서 활성화됩니다(`data-title`, `data-label-run`, `data-label-close`, `data-code-preview-src` 또는 하위 `<template data-code-preview-src>`, `[data-code-preview-source]`, `<pre><code>` 지원). 독자가 실행을 누르기 전까지 `<iframe>`과 네트워크 요청을 만들지 않습니다. 클릭 시 `referrerPolicy="no-referrer"`, `srcdoc`, `<iframe sandbox="allow-scripts">`(`allow-same-origin`과 절대 병용하지 않음)를 마운트해 호스트 페이지의 엄격한 CSP와 Trusted Types를 유지합니다(강제 적용 시 `modootoday-preview` Trusted Types 정책 사용).

닫기 버튼이나 `Escape` 키는 iframe을 제거하고 키보드 포커스를 돌려놓습니다.

자세한 내용은 [CSP](../csp.ko.md)와 [설정](../../guides/configuration.ko.md)을 참고하세요.
