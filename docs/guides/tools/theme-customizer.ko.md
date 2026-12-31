---
lang: ko
permalink: /ko/guides/tools/theme-customizer/
translation_of: true
source_rev: sha256:f747622182f0
nav_order: 10
title: 테마 사용자 지정기
description: CSSOM으로 프리셋, 강조 색, 중립 톤, 대비, 모서리 반경, 글꼴을 실시간 미리 보고 검증된 _config.yml 및 Sass 토큰 설정 조각을 복사합니다.
sections:
  - c: widget
    name: customizer
    widget: theme-customizer
    props: {lang: ko}
  - how
last_modified_at: 2026-12-31T14:33:49+00:00
---
# 테마 사용자 지정기

엄격한 콘텐츠 보안 정책 아래에서 브라우저만으로 프리셋과 브랜드 토큰을 조정합니다. 모든 미리보기는 인라인 스타일 속성, 네트워크 요청, 로컬 저장소 없이 CSSOM 사용자 지정 속성으로만 갱신됩니다.

## 대화형 사용자 지정기

실시간 미리보기 조작 도구를 쓰려면 JavaScript를 켜 주세요. JavaScript 없이도 [브랜드 토큰](../../recipes/brand-tokens.md) 레시피를 따라 `_config.yml`의 `preset`, `color`, `tokens` 또는 `_sass/modootoday/_site.scss`의 `$mt-overrides`를 직접 설정할 수 있습니다.

## 조각 적용 방법

1. 헤더·검색 미리보기와 WCAG 2.2 대비 배지를 실시간으로 확인한 뒤 `#hash` 공유 링크(허용 키 전용, 서버 전송 없음)를 복사합니다.
2. `_config.yml` 조각, `_sass/modootoday/_site.scss` 덮어쓰기 맵, 또는 DTCG `2025.10` 토큰 JSON을 복사합니다.
3. 배포 전에 `modootoday-check`로 색 대비와 토큰 값을 검증합니다.
