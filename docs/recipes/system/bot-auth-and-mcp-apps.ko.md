---
lang: ko
permalink: /ko/recipes/system/bot-auth-and-mcp-apps/
source_rev: sha256:5f8688a509f7
translation_of: true
nav_order: 130
title: Web Bot Auth, 에지 헤더, MCP Apps
description: RFC 9421 공개 키 전용 JWKS 디렉터리를 발행하고, 선언형 에지 응답 헤더와 선택형 MCP Apps ui:// 리소스를 노출합니다.
last_modified_at: 2026-12-28T19:51:55+00:00
---
# Web Bot Auth, 에지 헤더, MCP Apps

`v2.15.0`은 기본 빌드 출력이나 기본 GitHub Pages 호환성을 깨뜨리지 않으면서 2026년 웹·에이전트 표준용 선택형 확장 3종을 추가합니다.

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

관련 문서: [AI 에이전트 가이드](../../guides/agents.ko.md), [공개 API](../../reference/api.ko.md).
