---
lang: ko
permalink: /ko/guides/tools/section-builder/
translation_of: true
source_rev: sha256:aa87e92cbd9e
nav_order: 20
title: 섹션 빌더
description: md-components v1 랜딩·문서·제품 페이지를 시각적으로 구성하고 HTML/Liquid 없는 sections YAML과 Markdown을 복사합니다.
sections:
  - c: widget
    name: section_builder
    widget: section-builder
    props: {lang: ko}
  - how
last_modified_at: 2027-01-01T01:17:18+00:00
---
# 섹션 빌더

엄격한 콘텐츠 보안 정책 아래에서 브라우저만으로 `sections:` 프론트매터와 짝을 이루는 `## Heading` Markdown 블록을 구성합니다. 인라인 스타일, 네트워크 요청, 로컬 저장소 없이 DOM 노드만으로 갱신됩니다.

## 대화형 빌더

실시간 섹션 빌더 조작 도구를 쓰려면 JavaScript를 켜 주세요. JavaScript 없이도 `hero`, `cards`, `features`, `split`, `steps`, `stats`, `faq`, `cta`, `pricing`, `timeline`, `tabs`, `callout` 12종을 `sections:` 프론트매터로 직접 작성할 수 있습니다.

## 사용 순서

1. 시작 프리셋(`landing`, `docs`, `product`)을 불러오거나 섹션을 추가·복제·이동·편집합니다.
2. 구조 미리보기에서 제목, 슬러그, 항목 순서를 확인합니다.
3. `sections:` YAML 조각, 전체 페이지 Markdown(원시 HTML/Liquid 없음), 또는 검증된 `#hash` 공유 링크(최대 4096자)를 복사합니다. 프리셋과 색 토큰은 [테마 사용자 지정기](theme-customizer.ko.md)에서 조정할 수 있습니다.
