---
lang: ko
permalink: /ko/recipes/system/edge-ai-analytics/
translation_of: true
source_rev: sha256:53306a36143d
nav_order: 150
title: 에지 AI, MCP, 무결과 검색 분석
description: 쿠키, IP 로그, 개인정보 없이 Cloudflare 에지에서 AI 크롤러·MCP·Markdown 버전·무결과 검색 지표를 안전하게 수집하고 집계합니다.
last_modified_at: 2027-01-01T01:17:18+00:00
---
# 에지 AI, MCP, 무결과 검색 분석

`Accept: text/markdown` 협상이나 MCP 엔드포인트를 제공하는 정적 사이트는 추적 스크립트·쿠키·개인정보 로그 없이도 수요 흐름을 파악하고 싶을 때가 많습니다. `script/edge/analytics.mjs`와 `script/edge/worker-analytics.mjs`는 `modootoday.edge-analytics.v1` JSON 스냅샷을 만드는 선택형 무의존성 Cloudflare Worker 수집기입니다.

## 기존 에지 워커 감싸기

`wrapFetch`로 `worker-markdown.mjs`나 기존 fetch 핸들러를 감싸면 상위 HTML/Markdown 응답을 그대로 통과시킵니다.

```js
import markdownWorker from "./script/edge/worker-markdown.mjs";
import { wrapFetch } from "./script/edge/worker-analytics.mjs";

export default {
  fetch: wrapFetch(markdownWorker),
};
```

`env.ANALYTICS_KV`와 `env.ANALYTICS`가 모두 없으면 추가 헤더나 부하 없이 상위 요청을 그대로 반환합니다.

## 바인딩 및 환경 변수

| 바인딩 / 변수 | 역할 |
| --- | --- |
| `ANALYTICS_KV` | 집계된 `modootoday.edge-analytics.v1` JSON 스냅샷을 저장할 선택형 Cloudflare KV 네임스페이스 |
| `ANALYTICS` | 선택형 사용자 정의 싱크(`recordEvent`/`getReport`) 또는 Workers Analytics Engine 바인딩(`writeDataPoint`) |
| `ANALYTICS_KEY` | 선택형 KV 키 이름(기본값 `edge-analytics:v1`) |
| `ALLOWED_ORIGIN` | 선택형 쉼표 구분 CORS 허용 출처 목록. 미설정 또는 제한 시 와일드카드 `*`를 반환하지 않음 |
| `REPORT_TOKEN` | `GET /_analytics/report.json` 접근에 필요한 Bearer 토큰. 미설정 시 비활성화(`403`) |

## 엔드포인트

### `POST /_analytics/search-zero`

검색 결과가 없는 쿼리를 `{ "query": "검색어" }` 형식으로 기록합니다.

- 본문 크기는 `1024`바이트로 엄격히 제한합니다(`Content-Length`와 스트리밍 바이트 모두 검사, 초과 시 `413`).
- 저장 전에 제어 문자, 이메일 주소, `Bearer` 문자열, 자격 증명/쿼리 문자열 URL, 주요 API 토큰 패턴(`sk-`, `ghp_`, `AKIA`, JWT)을 제거합니다.
- 검색어는 앞뒤 공백 정리 및 연속 공백 축소 후 `80`자로 자릅니다.
- 응답에는 항상 `Cache-Control: no-store`, `X-Content-Type-Options: nosniff`만 설정하며 `Set-Cookie`를 보내지 않습니다.

테마 검색 UI(헤더·검색 페이지·명령 팔레트)를 이 엔드포인트에 연결하려면 다음을 추가합니다.

```yaml
modootoday:
  search:
    zero_endpoint: /_analytics/search-zero
```

### `GET /_analytics/report.json`

상수 시간 Bearer 토큰 비교로 보호되는 현재 `modootoday.edge-analytics.v1` 스냅샷을 반환합니다.

- `REPORT_TOKEN` 미설정 시 `403`을 반환합니다.
- `Authorization` 헤더가 없으면 `WWW-Authenticate: Bearer`와 함께 `401`을 반환합니다.
- 토큰이 틀리면 값을 로그에 남기거나 응답에 반영하지 않고 `403`을 반환합니다.
- 정상 응답은 `Cache-Control: no-store`와 함께 `Set-Cookie` 없이 `200`으로 내려갑니다.

## 개인정보 보호 보장

`recordEvent`는 IP 주소, 원본 `User-Agent`, 쿠키, 인증 헤더, 쿼리 문자열을 절대 저장하지 않습니다. 요청은 에이전트 분류(`mcp-client`, `ai-assistant`, `ai-crawler`, `search-bot`, `cli-agent`, `browser`, `other`), 에지 표면(`mcp`, `llms`, `md-twin`, `skill`, `search-zero`, `api-catalog`, `agent-card`, `other`), 상태 코드 구간(`2xx`–`5xx`, `other`)으로만 집계됩니다.

내려받은 JSON은 로컬 [에지 분석 보고서 뷰어](../../guides/tools/edge-analytics.md)에서 오프라인으로 확인하고 CSV/Markdown으로 내보낼 수 있습니다.
