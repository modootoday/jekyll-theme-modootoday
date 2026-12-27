---
lang: ko
permalink: /ko/recipes/standards/mcp-bridge/
source_rev: sha256:16d75beb1eb8
translation_of: true
nav_order: 30
title: Docs MCP 브리지
description: 정적 llms.txt와 검색 샤드를 재사용해 로컬 stdio JSON-RPC 또는 무상태 Cloudflare Worker 엔드포인트로 코딩 에이전트에 문서를 제공합니다.
last_modified_at: 2026-12-27T07:53:57+00:00
---
# Docs MCP 브리지

정적 GitHub Pages 사이트에는 상시 서버 프로세스가 없지만, 코딩 에이전트는 MCP(Model Context Protocol) 엔드포인트를 기대합니다. 무의존성 stdio 서버나 무상태 에지 브리지로 이미 빌드된 `llms.txt`, Markdown 사본, Search v2 JSON 샤드를 그대로 재사용하세요.

## 1. 로컬 stdio 서버

`_site`를 빌드한 뒤 무의존성 Node 서버(`script/mcp/docs-mcp.mjs`)를 실행합니다.

```sh
node script/mcp/docs-mcp.mjs --site _site
```

추가 `package.json` 의존성 없이 stdio JSON-RPC 2.0(`initialize`, `tools/list`, `tools/call`, `resources/list`, `resources/read`, `prompts/list`, `prompts/get`)과 UTF-8 바이트 경계 잘라내기를 처리하며 `--site` 경로 밖 접근을 차단합니다.

- 도구: `search_docs`(`/search.json`·`/<lang>/search.json` 키워드 검색), `list_pages`(언어·접두사 필터 목록), `get_page`(Markdown 사본·발췌), `get_outline`(제목 개요), `search_by_tag`(태그 필터 검색), `get_api_endpoint`(API 참조 조회).
- 리소스와 프롬프트: 동일 출처 격리와 바이트 상한이 적용된 읽기 전용 `resources/*`(`llms.txt`, `llms-full.txt`, Markdown 사본), MCP Skills(`script/mcp/lib/skills.mjs`가 엄격한 경로 격리·UTF-8 바이트 상한으로 `.well-known/agent-skills/index.json`과 선택 `SKILL.md`를 읽는 `skills/list`·`skill://<name>`), 검증된 문자열 인자를 쓰는 결정론적 `prompts/*` 템플릿.

## 2. 배포 가능한 에지 `/mcp` 브리지와 어댑터

저장소에 포함된 무의존성 Cloudflare Worker 템플릿 `script/mcp/worker-mcp.mjs`와 `script/mcp/wrangler.toml.example`을 복사해 배포하세요(공유 프로토콜 헬퍼는 `script/mcp/lib/`에 있습니다).

```sh
cp script/mcp/worker-mcp.mjs worker-mcp.mjs
cp script/mcp/wrangler.toml.example wrangler.toml
# wrangler.toml에 SITE_ORIGIN(및 선택 ALLOWED_ORIGINS) 설정
npx wrangler deploy
```

동일한 Streamable HTTP 핸들러와 요청 가드를 재사용하는 얇은 어댑터로 Deno Deploy(`script/mcp/deno-mcp.mjs`)와 Vercel Edge(`script/mcp/vercel-mcp.mjs`)도 함께 제공합니다.

공유 에지 핸들러가 기본으로 제공하는 기능:

- **`POST /mcp` Streamable HTTP MCP(`2026-07-28`, `2025-03-26` 폴백)**: `server/discover` 기능 탐색과 `MCP-Protocol-Version` 헤더 협상(무상태 요청은 사전 `initialize` 불필요)을 지원하는 무상태 코어로, 공개된 `llms.txt`, Search v2 JSON 샤드, Markdown 사본, `.well-known/agent-skills/index.json` 위에서 JSON-RPC 2.0 `initialize`, `notifications/initialized`, `tools/list`, `tools/call`(`search_docs`, `list_pages`, `get_page`, `get_outline`, `search_by_tag`, `get_api_endpoint`), `resources/list`, `resources/read`(`skill://<name>` 포함), SEP-2640 `skills/list`·`skills/get`(`params: { name }`, `isValidSkillName` 검증), `prompts/list`, `prompts/get`을 처리합니다.
- **UTF-8 안전 잘라내기**: UTF-8 `TextDecoder`로 본문을 디코딩하고 멀티바이트 한글·CJK·이모지를 깨뜨리지 않도록 UTF-8 바이트 경계(`<= MAX_PAGE_BYTES`)에서만 잘라냅니다.
- **요청 가드**: 허용 HTTP 메서드 제한(`POST`/`OPTIONS` 외 `405`), `POST` 대상 `ALLOWED_ORIGINS` 허용 목록(`403`, 미허용 출처 미반사), `Content-Type: application/json`(`415`), `16 KiB` 본문 상한(`413`), 그리고 `..`·`%2e%2e`·`\`·`\0`·`//`를 거부하는 동일 출처 경로 검증.
- **Markdown 협상**: `/mcp` 외 `GET`/`HEAD` 요청이 `Accept: text/markdown`을 보내면 대응하는 `.md` 사본을 `Content-Type: text/markdown; charset=utf-8`, `Vary: Accept`, RFC 8288 `Link` 검색 헤더(`rel="alternate"`, `/llms.txt` 대상 `rel="describedby"`)와 함께 반환합니다.
- **실패 시 안전 차단**: 스택 트레이스나 원본 출처 세부 정보를 노출하지 않고 정제된 오류만 반환합니다.

## 3. 선언형 WebMCP 폼

`modootoday.webmcp: true`를 설정하면 테마가 이중 바인딩(`document.modelContext ?? navigator.modelContext` 및 선택형 `waitForToolsUntil`, `search.js` 지연 import 가드 확장)으로 `search_site`를 등록하고, 헤더 검색(`search_site`) 외에 선택형 선언형 `toolname`·`tooldescription` 속성을 추가합니다.

- 목록 필터(`src/components/data/filter/template.html`): `filter_items`.
- 구독 폼(`src/components/showcase/subscribe/template.html`): `subscribe_updates`.
- API 플레이그라운드 폼: `api_request`.

`modootoday.webmcp`가 미설정이거나 `false`면 이 속성은 출력되지 않습니다.

## 4. 호환성

- 기본 GitHub Pages(`remote_theme`)와 Jekyll 4(`actions`)에서 그대로 동작합니다.
- 문서 사이트 자체는 엄격한 CSP와 무의존성을 유지합니다.

자세한 내용은 [AI 에이전트](../../guides/agents.ko.md)와 [검색](../search.ko.md)을 참고하세요.
