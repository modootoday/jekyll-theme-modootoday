---
lang: ko
permalink: /ko/recipes/standards/ai-search-and-playground/
source_rev: sha256:9ea4c58569d3
translation_of: true
nav_order: 90
title: AI 검색과 API 플레이그라운드
description: 빌드 타임 검색 청크 기반의 선택형 BYO Ask-AI 파사드 설정과 세션 전용 인증을 지원하는 API 플레이그라운드 v2 사용 방법입니다.
last_modified_at: 2026-12-26T08:41:38+00:00
---
# AI 검색과 API 플레이그라운드

두 기능 모두 기본값은 꺼짐이며, 독자가 질문이나 요청을 직접 보내기 전까지 런타임 바이트, 쿠키, 추적 스크립트, 외부 네트워크 요청이 전혀 없습니다.

## 1. 선택형 BYO Ask-AI 파사드

유료 AI 서비스나 공급사 키를 내장하지 않고 자체 HTTPS 백엔드에 질문·답변 UI를 연결할 수 있습니다.

```yaml
modootoday:
  ai_search:
    endpoint: "https://ai.example.org/ask"
    max_chunks: 6
    model: "your-model-name"
```

- `modootoday-check`는 `modootoday.ai_search`를 검증합니다(기본 꺼짐; 자격 증명과 제어 문자가 없는 유효한 `https://` `endpoint` 필수, `max_chunks`·`model` 검증).
- `_layouts/search-chunks.html`은 안전한 Liquid 이스케이프만 사용해 결정론적 빌드 타임 JSON 청크 색인(`title`, `url`, `heading`, `snippet`, `lang`)을 생성합니다(JavaScript 없음).
- `assets/js/modootoday/ai/ask.js`는 제출 시에만 요청을 보내고 인용 URL(동일 출처 또는 `https://` 전용)을 검증하며 DOM 텍스트 노드만으로 렌더링해(`innerHTML` 없음) 엄격한 CSP와 Trusted Types를 지킵니다. `connect-src`에는 `endpoint` 출처만 추가하세요.

## 2. API 플레이그라운드 v2

`assets/js/modootoday/api/`의 대화형 API 모듈이 생성된 OpenAPI·GraphQL 참조 페이지를 확장합니다.

- **접이식 JSON 트리 뷰어**: `innerHTML` 없는 DOM 전용 렌더링으로 상태 코드, 헤더, 응답 시간을 표시하며 엄격한 HTTPS·스트리밍 바이트 상한을 적용합니다.
- **세션 전용 인증**: 선택형 Bearer·API-Key 값은 메모리 또는 `sessionStorage`에만 유지되고 전환·언로드 시 지워집니다(`localStorage` 미사용).
- **확장 코드 샘플**: `lib/modootoday/stubs/openapi/`가 cURL·JavaScript·Python과 함께 **Go**, **Ruby**, **HTTPie** `c: tabs` 샘플을 생성합니다.
- **GraphQL 쿼리 실행기**: `assets/js/modootoday/api/graphql-try.js`가 HTTPS 전용 `POST` JSON(`query`, `variables`)을 바이트 상한 안에서 전송하고 DOM 전용 JSON 트리 뷰어를 재사용합니다.

자세한 내용은 [CSP](../csp.ko.md), [설정](../../guides/configuration.ko.md), [다중 프로토콜 API 명세](api-specs.ko.md)를 참고하세요.
