---
lang: ko
permalink: /ko/recipes/standards/audit-and-localization/
source_rev: sha256:c367663c1a80
translation_of: true
nav_order: 80
title: 감사 리포트와 번역 지연 추적
description: 결정론적 AEO 감사 리포트 생성, SSRF 방어 기반 선택형 외부 HTTP 링크 검사, BYOK·Sveltia 연계 번역 지연 JSON 출력 방법입니다.
last_modified_at: 2026-12-24T14:52:46+00:00
---
# 감사 리포트와 번역 지연 추적

`modootoday-check`와 `modootoday-stubs`는 외부 의존성과 기본 네트워크 호출 없이 기계 판독 가능 감사 리포트와 번역 지연 추적 기능을 제공합니다.

## 1. 통합 AEO 감사 리포트

Schema.org, `llms.txt`와 Markdown 사본, Static Agent Marketplace(`0.1.0`/`0.2.0`), Trusted Types/CSP 준비 상태, 링크 검사 결과, 오류·경고 수를 결정론적으로 요약합니다.

```sh
modootoday-check . _site --report=json
modootoday-check . _site --report=md
```

타임스탬프와 호스트 경로를 넣지 않아 CI에서 재현 가능한 결과를 냅니다. `--report`를 생략하면 기본 텍스트 출력과 종료 코드(`--strict` 포함)는 그대로 유지됩니다.

## 2. 선택형 외부 HTTP 링크 검사

`--links`는 기본값에서 완전히 오프라인으로 동작합니다. 외부 `http://`·`https://` 링크를 검사할 때만 `--external`을 명시하세요.

```sh
modootoday-check . _site --links --external
```

`lib/modootoday/check/report/links.rb`에 내장된 안전 장치:

- 표준 라이브러리 `Net::HTTP`(`HEAD` 요청, `405`/`501` 시 제한된 `GET` 폴백), `5초` 연결·읽기 타임아웃, URL 중복 제거(최대 `100`개), 리다이렉트 최대 홉 수(`3`) 제한.
- 모든 초기 요청과 리다이렉트 대상에서 DNS를 해석해 루프백, 링크-로컬, RFC 1918 사설 IPv4, IPv6 루프백·링크-로컬·고유 로컬, 멀티캐스트, 클라우드 메타데이터(`169.254.169.254`) 주소를 차단하는 필수 SSRF 가드.
- `http://`/`https://` 외 스킴(`file://`, `javascript:`, `data:`), 내장 자격 증명, 제어 문자를 거부합니다.

## 3. BYOK·Sveltia 연계 번역 지연 CLI

설정된 언어별로 누락된 번역, 빠진 `source_rev`, 오래된 `source_rev` 항목을 출력합니다.

```sh
modootoday-stubs . --translation-lag
modootoday-stubs . --translation-lag --json
```

JSON 출력을 자체 BYOK 번역 스크립트나 Sveltia CMS 편집 대기열에 연결하면, 테마 코어에 유료 LLM 키나 서비스를 포함하지 않고도 오래된 번역을 관리할 수 있습니다.

자세한 내용은 [CLI 참조](../../reference/cli.ko.md), [Sveltia CMS 설정](sveltia-cms.ko.md), [사이트 번역하기](../../guides/translate-site.ko.md)를 참고하세요.
