---
lang: ko
permalink: /ko/layouts/documents/accessibility/
translation_of: true
source_rev: sha256:b44316b8b8f5
nav_order: 3
title: 접근성 선언문
description: "accessibility 레이아웃으로 만든 이 문서 사이트의 접근성 선언문입니다. 표준, 준수 상태, 알려진 제한 사항, 이용 장벽을 알리는 방법을 담습니다."
layout: accessibility
twin: true
date: 2026-12-17
conformance: {standard: WCAG 2.2, level: AA, status: partial}
assessment: [self]
technologies: [HTML, CSS, WAI-ARIA, JavaScript, SVG]
compatible: [Chrome 등 Chromium 기반 브라우저, Safari]
limitations:
  - {content: 다이어그램, reason: "짧은 대체 텍스트가 있는 이미지라 세부 내용이 빠질 수 있습니다", alternative: "각 페이지의 Markdown 버전에 다이어그램의 원본 텍스트가 있습니다", plan: "복잡한 다이어그램에 더 긴 설명을 붙일 예정입니다"}
  - {content: 임베드한 동영상, reason: "플레이어와 자막을 다른 사이트가 제공합니다", alternative: "각 임베드에 원본 링크가 있습니다"}
contact: {url: "https://github.com/modootoday/jekyll-theme-modootoday/issues"}
last_modified_at: 2026-12-17T05:42:25+00:00
---
이 페이지는 이 문서 사이트의 선언문이자 `accessibility` 레이아웃의 데모입니다. front matter는 [문서](index.ko.md)에 정리되어 있습니다.

키보드, 스크린 리더, 확대한 화면, 고대비 모드 등 어떤 방법으로든 누구나 이 문서를 읽을 수 있기를 바랍니다. 모든 변경은 배포 전에 검사합니다. 라이트 모드와 다크 모드에서 모든 페이지에 axe를 실행하고, 표본 페이지의 Lighthouse 접근성 점수 100을 확인하고, 키보드와 포커스, 색 토큰의 대비를 검사합니다. 검사는 자동화되어 있으며 테마를 만드는 사람들이 직접 합니다. 외부 감사는 받지 않았습니다.

이 사이트에서 막히는 부분이 있으면 이슈를 열어 페이지, 시도한 일, 사용하는 탐색 방법을 알려 주세요.
