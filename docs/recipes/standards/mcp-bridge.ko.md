---
lang: ko
permalink: /ko/recipes/standards/mcp-bridge/
source_rev: sha256:9fdaaf14c4f1
translation_of: true
nav_order: 30
title: Docs MCP 브리지
description: 정적 llms.txt와 검색 샤드를 재사용해 로컬 stdio JSON-RPC 또는 무상태 Cloudflare Worker 엔드포인트로 코딩 에이전트에 문서를 제공합니다.
last_modified_at: 2026-12-24T08:51:46+00:00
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

## 2. 무상태 Cloudflare Worker `/mcp` 브리지

원격 에이전트에는 공개된 GitHub Pages 정적 파일을 읽어 `POST /mcp`에 응답하는 얇은 Worker를 앞단에 둘 수 있습니다.

```js
export default {
  async fetch(request, env) {
    if (request.method !== "POST" || new URL(request.url).pathname !== "/mcp") {
      return new Response("Not Found", { status: 404 });
    }
    const { id, method, params } = await request.json();
    const base = env.DOCS_ORIGIN.replace(/\/$/, "");
    if (method === "initialize") {
      return Response.json({
        jsonrpc: "2.0", id,
        result: { protocolVersion: "2025-03-26", capabilities: { tools: {} }, serverInfo: { name: "docs-mcp", version: "1.0.0" } }
      });
    }
    if (method === "tools/list") {
      return Response.json({
        jsonrpc: "2.0", id,
        result: {
          tools: [
            { name: "search_docs", description: "Search docs shards", inputSchema: { type: "object", properties: { query: { type: "string" }, lang: { type: "string" } }, required: ["query"] } },
            { name: "get_page", description: "Fetch Markdown twin", inputSchema: { type: "object", properties: { path: { type: "string" } }, required: ["path"] } }
          ]
        }
      });
    }
    if (method === "tools/call" && params?.name === "search_docs") {
      const lang = /^[a-z]{2}(-[A-Z]{2})?$/.test(params.arguments?.lang || "") ? `${params.arguments.lang}/` : "";
      const shard = await (await fetch(`${base}/${lang}search.json`)).json();
      const q = String(params.arguments?.query || "").toLowerCase();
      const hits = shard.filter((e) => `${e.title} ${e.text || ""}`.toLowerCase().includes(q)).slice(0, 8);
      return Response.json({ jsonrpc: "2.0", id, result: { content: [{ type: "text", text: JSON.stringify(hits) }] } });
    }
    return Response.json({ jsonrpc: "2.0", id, error: { code: -32601, message: "Method not found" } }, { status: 400 });
  }
};
```

Markdown 사본을 가져오기 전에 `params.arguments.path`가 허용된 상대 경로인지 확인하고 바이트 상한과 에지 캐시를 적용하세요.

## 3. 호환성

- 기본 GitHub Pages(`remote_theme`)와 Jekyll 4(`actions`)에서 그대로 동작합니다.
- 문서 사이트 자체는 엄격한 CSP와 무의존성을 유지합니다.

자세한 내용은 [AI 에이전트](../../guides/agents.ko.md)와 [검색](../search.ko.md)을 참고하세요.
