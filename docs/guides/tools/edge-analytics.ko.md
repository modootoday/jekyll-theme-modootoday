---
lang: ko
permalink: /ko/guides/tools/edge-analytics/
translation_of: true
source_rev: sha256:2962d75275c5
nav_order: 30
title: 에지 분석 보고서 뷰어
description: 쿠키 없는 modootoday.edge-analytics.v1 JSON 스냅샷을 브라우저에서 로컬로 확인하고 CSV 또는 Markdown 보고서로 내보냅니다.
sections:
  - c: widget
    name: edge_report
    widget: edge-analytics-report
    props: {lang: ko}
  - how
last_modified_at: 2027-01-01T01:17:18+00:00
---
# 에지 분석 보고서 뷰어

엄격한 콘텐츠 보안 정책 아래에서 `modootoday.edge-analytics.v1` 스냅샷을 브라우저만으로 확인합니다. 막대 너비는 인라인 스타일 속성, 네트워크 호출, 쿠키, 로컬 저장소 없이 CSSOM `--bar-pct` 속성으로만 갱신됩니다.

## 대화형 보고서 뷰어

로컬 스냅샷을 열거나 내장 샘플 데이터를 살펴보고 Markdown/CSV로 내보내려면 JavaScript를 켜 주세요. CSV 내보내기는 수식 주입 접두사(`=`, `+`, `-`, `@`, 탭, 캐리지 리턴)를 무력화합니다. JavaScript 없이도 [에지 AI, MCP, 무결과 검색 분석](../../recipes/system/edge-ai-analytics.ko.md) 레시피를 따라 CLI 도구로 `report.json`을 내려받아 확인할 수 있습니다.

## 스냅샷 불러오기 및 내보내기

1. `REPORT_TOKEN` Bearer 헤더로 `/_analytics/report.json`을 내려받습니다.
2. JSON을 붙여넣거나 파일을 선택해 핵심 지표, 에이전트 분류, 에지 표면, 상태 코드 구간, 상위 무결과 검색어를 확인합니다.
3. 검토 및 문서 개선에 활용할 수 있도록 Markdown 요약이나 수식 안전 CSV를 복사합니다.
