---
lang: ko
permalink: /ko/recipes/standards/authoring-dx-and-federation/
source_rev: sha256:a998be278c03
translation_of: true
nav_order: 100
title: 스키마, 개발 오버레이, 다중 저장소 연합
description: JSON Schema 2020-12로 설정을 검증하고 루프백 개발 오버레이, 다중 저장소 문서 연합, 버전별 문서 스냅샷 도구를 쓰는 방법입니다.
last_modified_at: 2026-12-25T02:19:16+00:00
---
# 스키마, 개발 오버레이, 다중 저장소 연합

표준 라이브러리 전용 도구 네 가지로 프로덕션 런타임 비용 없이 편집기 검증, 로컬 진단, 다중 저장소 문서 통합, 버전 스냅샷을 자동화합니다.

## 1. JSON Schema `2020-12` 계약

저장소 규칙에서 결정론적인 JSON Schema `2020-12` 정의(`schemas/config.schema.json`, `schemas/frontmatter.schema.json`)를 생성하고 검사합니다.

```sh
ruby script/schema/generate.rb --write
ruby script/schema/generate.rb --check
```

편집기나 YAML 언어 서버를 두 스키마 파일에 연결하면 `modootoday-check`와 함께 자동 완성과 즉시 검증을 받을 수 있습니다.

## 2. 로컬 루프백 검사 오버레이

선택형 진단 오버레이와 함께 로컬 개발 서버를 실행합니다.

```sh
ruby script/dev/serve.rb --overlay
```

`script/dev/overlay.rb`는 루프백(`127.0.0.1`) 전용으로 동작하며 모든 텍스트를 이스케이프하고(`innerHTML` 없음) 프로덕션 `_site/` 빌드에는 아무것도 주입하지 않습니다.

## 3. 다중 저장소 연합과 버전 스냅샷

`modootoday-stubs`로 로컬 문서 체크아웃을 하나로 병합하거나 버전별 문서 스냅샷을 고정합니다.

```sh
modootoday-stubs . --federate
modootoday-stubs . --federate --check
modootoday-stubs . --snapshot-version 2.5
```

- **연합(`lib/modootoday/stubs/federation/runner.rb`)**: `_data/federation.yml`을 읽어 안전한 상대 경로·심볼릭 링크·경로 탐색을 차단하고 내부 링크를 결정론적으로 다시 쓰며 로컬 체크아웃 기반으로 `source_rev` 매니페스트를 기록합니다(빌드 타임 SSRF 없음).
- **버전 스냅샷(`lib/modootoday/stubs/versions/snapshot.rb`)**: 현재 문서 트리를 설정된 버전 접두사 경로로 복사하며 `version:`·`noindex` front matter를 갱신하고 심볼릭 링크·덮어쓰기 보호를 적용합니다.

자세한 내용은 [다중 저장소 문서](../media/multi-repo.ko.md), [Sveltia CMS 설정](sveltia-cms.ko.md), [CLI 참조](../../reference/cli.ko.md)를 참고하세요.
