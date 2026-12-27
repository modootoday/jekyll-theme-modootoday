---
lang: ko
permalink: /ko/recipes/standards/
source_rev: sha256:8fc403b3c426
translation_of: true
nav_order: 40
title: 표준과 출처 증명
description: 정적 GitHub Pages 출력을 확장하는 AIPREF Content-Usage 에지 헤더 레시피와 외부 GitHub Actions 기반 C2PA 콘텐츠 자격 증명 안내입니다.
last_modified_at: 2026-12-27T20:47:40+00:00
---
# 표준과 출처 증명

이 레시피는 정적 GitHub Pages 출력에 선택형 리버스 프록시 헤더와 외부 빌드 시점 서명 절차를 결합하는 방법을 다룹니다.

<!-- spec:docs-index:begin -->
- [에지 헤더와 AIPREF](edge-headers.ko.md) — 정적 GitHub Pages 사이트 앞단의 CDN이나 리버스 프록시에서 layout robots AIPREF 설정과 일치하는 HTTP Content-Usage 헤더를 보내는 방법입니다.
- [C2PA 콘텐츠 자격 증명](c2pa.ko.md) — Ruby 의존성을 추가하지 않고 외부 GitHub Actions 워크플로에서 정적 미디어의 C2PA 콘텐츠 자격 증명을 서명하고 검증하는 가이드입니다.
- [Docs MCP 브리지](mcp-bridge.ko.md) — 정적 llms.txt와 검색 샤드를 재사용해 로컬 stdio JSON-RPC 또는 무상태 Cloudflare Worker 엔드포인트로 코딩 에이전트에 문서를 제공합니다.
- [Sveltia CMS 설정](sveltia-cms.ko.md) — Jekyll 컬렉션, 언어, front matter 계약에서 결정론적인 Sveltia CMS 정적 관리자 config.yml과 HTML 진입 페이지를 생성합니다.
- [Pagefind와 자산 해싱](pagefind-and-hashing.ko.md) — 대규모 Track B 사이트에서 선택형 Pagefind 검색을 켜고 콜로케이션 컴포넌트와 CSS 스타일시트 해시 매니페스트를 함께 운영하는 방법입니다.
- [분석, 폼, 코드 미리보기](analytics-forms-preview.ko.md) — 쿠키 없는 선택형 분석의 정확한 CSP 헤더 설정, BYO 정적 폼 HTTPS 검증과 속도 제한, 샌드박스 클릭 실행 코드 미리보기 사용법입니다.
- [다중 프로토콜 API 명세](api-specs.ko.md) — 표준 라이브러리 Ruby만으로 OpenAPI 3.1 웹훅과 스키마, GraphQL SDL, AsyncAPI 문서에서 정적 md-components v1 참조 페이지를 생성하는 방법입니다.
- [감사 리포트와 번역 지연 추적](audit-and-localization.ko.md) — 결정론적 AEO 감사 리포트 생성, SSRF 방어 기반 선택형 외부 HTTP 링크 검사, BYOK·Sveltia 연계 번역 지연 JSON 출력 방법입니다.
- [AI 검색과 API 플레이그라운드](ai-search-and-playground.ko.md) — 빌드 타임 검색 청크 기반의 선택형 BYO Ask-AI 파사드 설정과 세션 전용 인증을 지원하는 API 플레이그라운드 v2 사용 방법입니다.
- [스키마, 개발 오버레이, 다중 저장소 연합](authoring-dx-and-federation.ko.md) — JSON Schema 2020-12로 설정을 검증하고 루프백 개발 오버레이, 다중 저장소 문서 연합, 버전별 문서 스냅샷 도구를 쓰는 방법입니다.
- [인쇄, 학술 변환, 대규모 벤치마크](print-academic-and-scale.ko.md) — 제본 여백과 2단 논문 인쇄, 표준 라이브러리 SVG QR 코드, Marimo 노트북, APA/IEEE 인용, 1,000페이지 규모 벤치마크 사용 방법입니다.
- [단축 링크와 유지보수 워크플로](maintenance-workflow.ko.md) — --shortlinks로 결정론적 /s/<id>/ 정적 리디렉션 스텁을 생성하고 이미지 크기, 수정 시각, AAA 품질 드리프트를 주간 워크플로로 점검합니다.
<!-- spec:docs-index:end -->
