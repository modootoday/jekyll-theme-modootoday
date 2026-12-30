---
lang: ko
permalink: /ko/recipes/system/bot-auth-and-mcp-apps/
source_rev: sha256:094bee86379e
translation_of: true
nav_order: 130
title: Web Bot Auth, 에지 헤더, MCP Apps
description: RFC 9421 공개 키 전용 JWKS 디렉터리를 발행하고, 선언형 에지 응답 헤더와 선택형 MCP Apps ui:// 리소스를 노출합니다.
last_modified_at: 2026-12-30T11:01:25+00:00
---
# Web Bot Auth, 에지 헤더, MCP Apps

`v2.15.0`은 기본 빌드 출력이나 기본 GitHub Pages 호환성을 깨뜨리지 않으면서 2026년 웹·에이전트 표준용 선택형 확장 3종을 추가합니다. `v2.17.0`은 A2A 에이전트 카드 오프라인 OpenSSL JWS 검증과 엄격한 MCP 에지 `Origin`·프로토콜 버전·세션 ID 검증을 추가합니다. `v2.18.0`은 런타임 독립 MCP `2026-07-28` 캐시 힌트와 HTTP 약한 `ETag`/`304` 처리를 추가합니다.

## 1. Web Bot Auth 키 디렉터리(`layout: bot-auth`)

`_config.yml`의 `include:`에 `.well-known`을 넣고 `.well-known/http-message-signatures-directory` 스텁을 작성합니다.

```yaml
# _config.yml
include: [.well-known]
```

```yaml
# .well-known/http-message-signatures-directory
---
layout: bot-auth
keys:
  - kty: OKP
    crv: Ed25519
    x: "11qYAYKxCrfVS_7TyWQHOg7hcvPapiMlrwIaaPcHURo"
    kid: "bot-2026-01"
---
```

레이아웃은 `jsonify`로 이스케이프한 `{"keys": [...]}`를 출력합니다. 개인 키는 절대 커밋하지 마세요. `modootoday-check`(`WellKnown::BotAuth`)는 스텁과 빌드 결과를 모두 검증하며 다음 경우 즉시 실패합니다.

- `keys:`가 없거나 비어 있을 때
- `kty`가 `OKP`, `EC`, `RSA` 중 하나가 아니거나 필수 공개 필드(`n`/`e` 또는 `crv`/`x`)가 없을 때
- 개인 키 멤버(`d`, `p`, `q`, `dp`, `dq`, `qi`, `oth`)가 하나라도 포함될 때
- `_config.yml`의 `include:`에 `.well-known`이 빠졌을 때

## 2. 선언형 에지 응답 헤더(`script/edge/headers.mjs`)

기본 GitHub Pages는 커스텀 HTTP 응답 헤더를 내보내지 않습니다. `script/edge/worker-markdown.mjs`(`env.EDGE_HEADERS`), `script/edge/deno-markdown.mjs`(`options.headers`), `script/edge/vercel-markdown.mjs`(`options.headers`)에 선언형 옵션을 넘기거나 `buildEdgeHeaders` / `applyEdgeHeaders`를 직접 호출합니다.

```js
import { applyEdgeHeaders } from "./script/edge/headers.mjs";

const edgeHeaders = {
  contentUsage: "train-ai=n, search=y",
  contentSignal: "ai-train=no, search=yes, ai-input=yes",
  speculationRules: '"/speculation-rules.json"',
  describedby: "/llms.txt",
  apiCatalog: "/.well-known/api-catalog",
  markdownAlt: "/guides/install/index.md",
};

const response = applyEdgeHeaders(upstreamResponse, edgeHeaders);
```

모든 헤더 이름·값은 CRLF 및 제어 문자 검사를 거치며(`assertSafeHeader`), `Link` 대상은 동일 출처 상대 경로(`//` 제외) 또는 사용자 정보가 없는 `http:`/`https:` URL이어야 합니다.

## 3. MCP Apps `ui://` 메타데이터(`script/mcp/lib/apps.mjs`)

테마 MCP 브리지(`script/mcp/lib/protocol.mjs`)에서 선택형 대화형 UI 리소스를 노출하려면 `/mcp-apps.json` 또는 `/_data/mcp_apps.json`을 발행합니다.

```json
{
  "apps": [
    {
      "uri": "ui://docs/search-widget",
      "name": "Search widget",
      "description": "Compact documentation search view.",
      "mimeType": "text/html; charset=utf-8",
      "tool": "search_docs",
      "html": "<section><p>Docs search UI</p></section>"
    }
  ]
}
```

유효한 매니페스트(최대 100개 항목)가 있으면 다음과 같이 동작합니다.

- `server/discover`가 `capabilities.ui: {}`를 알립니다.
- `resources/list`가 검증된 `ui://` 리소스를 추가하고 `resources/read`가 본문을 반환합니다.
- `tools/list`가 `tool` 이름이 일치하는 도구에 `_meta.ui.resourceUri`를 붙입니다.

URI는 `ui://`로 시작해 256자 이하여야 하며, 제어 문자·역슬래시·공백·쿼리·프래그먼트·`//`·`.`·`..` 없이 `[A-Za-z0-9._-]` 경로 세그먼트만 허용합니다.

## 4. 오프라인 A2A JWS 검증(`well_known/jcs/verify.rb`)

**2.17** `modootoday-check`는 `lib/modootoday/check/layouts/well_known/jcs/verify.rb`에서 Ruby 표준 라이브러리 `OpenSSL`만으로(`base64` require·외부 gem 없음) 빌드된 A2A 에이전트 카드의 분리형 RFC 8785 JCS/JWS 서명을 오프라인 검증합니다.

- `EdDSA`(DER SPKI 기반 Ed25519 OKP JWK), `ES256`(P-256 EC JWK, 64바이트 IEEE P1363 `r||s` → DER), `ES384`(P-384 EC JWK, 96바이트 `r||s` → DER), `RS256`, `PS256`(`salt_length: :digest`, `mgf1_hash: "SHA256"`)을 지원합니다.
- 공개 키는 `protected["jwk"]` 또는 `kid`가 일치하는 동일 사이트 `bot-auth` JWKS 디렉터리(`/.well-known/http-message-signatures-directory`)에서 찾습니다. 개인 키 멤버(`d`, `p`, `q`, `dp`, `dq`, `qi`, `oth`, `k`), 알고리즘 불일치, 유효하지 않은 서명을 거부합니다.
- `protected_b64.b64url(JCS.canonicalize(card_without_signatures))` 입력으로 서명을 검증해 실패 시 오류로 보고하며, 오프라인에 일치하는 공개 키가 없을 때는 구조 검사 통과 상태를 유지합니다.

## 5. 엄격한 MCP 에지 검증(`script/mcp/lib/origin.mjs`)

**2.17** `script/mcp/lib/origin.mjs`(`script/mcp/lib/http.mjs`에서 사용)는 DNS 리바인딩, 프로토콜 다운그레이드, 헤더 인젝션으로부터 Streamable HTTP `/mcp` 엔드포인트를 보호합니다.

- **`Origin`**: 형식 오류 출처, 비-`http(s)` 스킴, 사용자 정보, 제어 문자, `null`, `ALLOWED_ORIGINS` 내 와일드카드 `*` 항목을 거부하고 `ALLOWED_ORIGINS` 또는 요청 출처와의 정확한 일치를 요구합니다.
- **`MCP-Protocol-Version`**: HTTP `POST /mcp`에서 명시적으로 보낸 미지원 프로토콜 버전을 조용히 낮추는 대신 HTTP `400` JSON-RPC 오류(`-32600`)로 거부합니다.
- **`MCP-Session-Id`**: 선택형 세션 헤더에서 제어 문자, 비-ASCII 바이트, `128`바이트 초과 값을 HTTP `400`으로 거부합니다.

## 6. MCP `2026-07-28` 캐시 힌트와 약한 `ETag`/`304`(`script/mcp/lib/cache.mjs`)

**2.18** `script/mcp/lib/cache.mjs`는 Node 전용 import 없이 Node, Cloudflare Workers, Deno, Vercel에서 공유하는 런타임 독립 모듈로, JSON-RPC 캐시 힌트와 HTTP 조건부 요청을 처리합니다.

- **`_meta` 힌트**: `protocolVersion >= "2026-07-28"`일 때 `server/discover`, `tools/list`, `prompts/list`, `resources/list`, `resources/read`, `skills/list`, `skills/get` 응답에 `{ttlMs, cacheScope: "public"}`(기본 `DEFAULT_CACHE_TTL_MS = 300000`)을 붙입니다(`2025-03-26` 응답은 변경 없음).
- **약한 `ETag`와 `304`**: `computeWeakEtag(body)`가 이중 FNV-1a로 결정론적 약한 태그(`W/"<16 hex>"`)를 만들고, `script/mcp/lib/http.mjs`가 `ETag`, `Cache-Control: public, max-age=300`, `Vary: Origin, MCP-Protocol-Version`을 설정하며 `If-None-Match`가 일치하면(`ifNoneMatchHit`) 빈 본문 `304 Not Modified`를 반환합니다.

관련 문서: [AI 에이전트 가이드](../../guides/agents.ko.md), [공개 API](../../reference/api.ko.md).
