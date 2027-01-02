---
lang: ko
permalink: /ko/recipes/standards/api-specs/
source_rev: sha256:71adca82e106
translation_of: true
nav_order: 70
title: 다중 프로토콜 API 명세
description: 표준 라이브러리 Ruby만으로 OpenAPI 3.1 웹훅과 스키마, GraphQL SDL, AsyncAPI 문서에서 정적 md-components v1 참조 페이지를 생성하는 방법입니다.
last_modified_at: 2026-12-24T13:59:07+00:00
---
# 다중 프로토콜 API 명세

`modootoday-stubs`는 OpenAPI 3.1, GraphQL SDL, AsyncAPI 정의를 Track A(기본 GitHub Pages)와 Track B(GitHub Pages Actions) 모두에서 플러그인 없이 쓸 수 있는 결정론적 `md-components v1` Markdown 페이지로 변환합니다.

## 1. OpenAPI 3.1/3.2 확장

OpenAPI 생성(`modootoday-stubs . --openapi=SPEC`)은 다음을 지원합니다.

- **로컬 `$ref` 확장**: 순환 참조 감지와 깊이/노드 상한 안에서 `#/components/...` 포인터를 펼칩니다(외부 HTTP 또는 파일 `$ref`는 절대 가져오지 않습니다).
- **웹훅**: OpenAPI 3.2 `QUERY`를 포함한 `webhooks:` 오퍼레이션, 파라미터 표, 페이로드 스키마 트리, 명시적/생성 예시 페이로드, 스트리밍 `itemSchema`를 렌더링합니다. `paths:`가 없는 웹훅 전용 명세는 빈 `## Endpoints` 표를 생략합니다.
- **응답 예시**: `example` / `examples` 항목을 코드 블록(JSON)으로 출력합니다.
- **SDK 스니펫과 `openapi_try`**: `--samples`는 URL·쿼리·헤더·인증 플레이스홀더, Python 리터럴(`True`/`False`/`None`), Ruby `QUERY`용 `Net::HTTPGenericRequest`, 예시 본문을 생성합니다. `--try-it`은 비밀 값 없는 인증 메타데이터와 `summary`, 안전한 헤더 파라미터를 추가해 편집 가능한 요청 본문, 응답 복사, cURL 마스킹을 제공합니다.

## 2. OpenAPI 호환성 변경 비교

두 OpenAPI 3.x/3.2 명세를 CI에서 결정론적으로 비교합니다.

```sh
modootoday-stubs . --openapi-diff=v1.yml:v2.yml
modootoday-stubs . --openapi-diff=v1.yml:v2.yml --json --check
modootoday-stubs . --openapi-diff=v1.yml:v2.yml --out=api-diff --write
```

요청은 반공변, 응답(및 웹훅 페이로드)은 공변 규칙으로 검사해 삭제된 엔드포인트, 필수 파라미터 추가, 타입·포맷·enum·nullable 비호환 변경, 새로 추가된 인증 요구를 검출합니다. `--check`는 호환성 변경이나 파일 드리프트 발견 시 `1`로 종료합니다.

## 3. GraphQL SDL과 AsyncAPI

먼저 미리 보기로 확인한 뒤 파일을 쓰거나 CI에서 드리프트를 검사합니다.

```sh
modootoday-stubs . --spec=graphql:schema.graphql --out=docs/api/graphql
modootoday-stubs . --spec=graphql:schema.graphql --out=docs/api/graphql --write
modootoday-stubs . --spec=asyncapi:asyncapi.yaml --out=docs/api/events --write
modootoday-stubs . --spec=asyncapi:asyncapi.yaml --out=docs/api/events --check
```

| 명세 종류 | 입력 형식 | 출력 내용 |
| --- | --- | --- |
| `graphql` | `.graphql` / `.gql` SDL | `index.md`, `operations.md`, `types.md`(기본 `graphql-reference`) |
| `asyncapi` | AsyncAPI 2.x/3.x JSON 또는 YAML | `index.md`, `channels.md`(기본 `asyncapi-reference`) |

두 생성기 모두 표준 라이브러리 Ruby(`JSON.parse`, `YAML.safe_load_file`, 선형 스캐닝)만 쓰며, 알 수 없는 명세 종류와 안전하지 않은 `--out` 경로(`\0`, `\`, 선행 `/`, `..`)를 거부하고 원시 HTML 없는 `layout: doc` front matter를 출력합니다.

자세한 내용은 [Docs MCP 브리지](mcp-bridge.ko.md)와 [CLI 참조](../../reference/cli.ko.md)를 참고하세요.
