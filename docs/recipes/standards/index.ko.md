---
lang: ko
permalink: /ko/recipes/standards/
source_rev: sha256:8fc403b3c426
translation_of: true
nav_order: 40
title: 표준과 출처 증명
description: 정적 GitHub Pages 출력을 확장하는 AIPREF Content-Usage 에지 헤더 레시피와 외부 GitHub Actions 기반 C2PA 콘텐츠 자격 증명 안내입니다.
last_modified_at: 2026-12-23T22:27:27+00:00
---
# 표준과 출처 증명

이 레시피는 정적 GitHub Pages 출력에 선택형 리버스 프록시 헤더와 외부 빌드 시점 서명 절차를 결합하는 방법을 다룹니다.

<!-- spec:docs-index:begin -->
- [에지 헤더와 AIPREF](edge-headers.ko.md) — 커스텀 Jekyll 플러그인 없이 에지나 리버스 프록시에서 HTTP `Content-Usage` 헤더를 `layout: robots` 지시문과 맞춥니다.
- [C2PA 콘텐츠 자격 증명](c2pa.ko.md) — 순수 정적 테마 빌드를 그대로 두고 외부 GitHub Actions 워크플로에서 미디어 출처 서명과 검증을 수행합니다.
<!-- spec:docs-index:end -->
