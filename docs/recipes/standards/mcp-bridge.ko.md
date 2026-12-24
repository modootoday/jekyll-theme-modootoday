---
lang: ko
permalink: /ko/recipes/standards/mcp-bridge/
source_rev: sha256:313bb3e281cc
translation_of: true
nav_order: 30
title: Docs MCP 브리지
description: 정적 llms.txt와 검색 샤드를 재사용해 로컬 stdio JSON-RPC 또는 무상태 Cloudflare Worker 엔드포인트로 코딩 에이전트에 문서를 제공합니다.
last_modified_at: 2026-12-24T13:59:07+00:00
---
# Docs MCP 브리지

정적 GitHub Pages 사이트에는 상시 서버 프로세스가 없지만, 코딩 에이전트는 MCP(Model Context Protocol) 엔드포인트를 기대합니다. 무의존성 stdio 서버나 무상태 에지 브리지로 이미 빌드된 `llms.txt`, Markdown 사본, Search v2 JSON 샤드를 그대로 재사용하세요.

## 1. 로컬 stdio 서버

`_site`를 빌드한 뒤 무의존성 Node 서버(`script/mcp/docs-mcp.mjs`)를 실행합니다.

```sh
node script/mcp/docs-mcp.mjs --site _site
```

추가 `package.json` 의존성 없이 stdio JSON-RPC 2.0(`initialize`, `tools/list`, `tools/call`)을 처리하며 `--site` 경로 밖 접근을 차단합니다.

- `search_docs`: `/search.json`과 `/<lang>/search.json`에서 키워드를 검색해 URL, 제목, 스니펫을 반환합니다.
- `list_pages`: 언어 또는 URL 접두사로 색인된 페이지 목록을 반환합니다.
- `get_page`: 바이트 상한 안에서 해당 Markdown 사본이나 발췌문을 안전하게 읽습니다.

## 2. 배포 가능한 Cloudflare Worker `/mcp` 브리지

원격 에이전트에는 저장소에 포함된 무의존성 Worker 템플릿 `script/mcp/worker-mcp.mjs`와 `script/mcp/wrangler.toml.example`을 복사해 배포하세요.

```sh
cp script/mcp/worker-mcp.mjs worker-mcp.mjs
cp script/mcp/wrangler.toml.example wrangler.toml
# wrangler.toml에 SITE_ORIGIN(및 선택 ALLOWED_ORIGINS) 설정
npx wrangler deploy
```

`worker-mcp.mjs`가 기본으로 제공하는 기능:

- **`POST /mcp` Streamable HTTP MCP(`2025-03-26`)**: 공개된 `llms.txt`, Search v2 JSON 샤드, Markdown 사본 위에서 JSON-RPC 2.0 `initialize`, `notifications/initialized`, `tools/list`, `tools/call`(`search_docs`, `list_pages`, `get_page`)을 처리합니다.
- **요청 가드**: 허용 HTTP 메서드 제한(`POST`/`OPTIONS` 외 `405`), `POST` 대상 `ALLOWED_ORIGINS` 허용 목록(`403`), `Content-Type: application/json`(`415`), `16 KiB` 본문 상한(`413`), 그리고 `..`·`%2e%2e`·`\`·`\0`·`//`를 거부하는 동일 출처 경로 검증.
- **Markdown 협상**: `/mcp` 외 `GET`/`HEAD` 요청이 `Accept: text/markdown`을 보내면 대응하는 `.md` 사본을 `Content-Type: text/markdown; charset=utf-8`, `Vary: Accept`, RFC 8288 `Link` 검색 헤더(`rel="alternate"`, `/llms.txt` 대상 `rel="describedby"`)와 함께 반환합니다.
- **실패 시 안전 차단**: 스택 트레이스나 원본 출처 세부 정보를 노출하지 않고 정제된 오류만 반환합니다.

## 3. 호환성

- 기본 GitHub Pages(`remote_theme`)와 Jekyll 4(`actions`)에서 그대로 동작합니다.
- 문서 사이트 자체는 엄격한 CSP와 무의존성을 유지합니다.

자세한 내용은 [AI 에이전트](../../guides/agents.ko.md)와 [검색](../search.ko.md)을 참고하세요.
