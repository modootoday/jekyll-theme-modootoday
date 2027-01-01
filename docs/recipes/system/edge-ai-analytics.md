---
nav_order: 150
title: Edge AI, MCP, and search-zero analytics
description: Collect cookieless AI crawler, MCP, Markdown-twin, and search-zero metrics at the edge without cookies, IP logs, or personal data.
last_modified_at: 2027-01-01T09:29:28+00:00
---
# Edge AI, MCP, and search-zero analytics

Static sites that negotiate `Accept: text/markdown` or expose MCP endpoints often want demand visibility without adding tracking scripts, cookies, or personal data logs. `script/edge/analytics.mjs` and `script/edge/worker-analytics.mjs` provide an opt-in, zero-dependency Cloudflare Worker collector that outputs `modootoday.edge-analytics.v1` JSON snapshots.

## Wrap an existing edge worker

Compose `wrapFetch` around `worker-markdown.mjs` or your own fetch handler so upstream HTML/Markdown responses pass through untouched:

```js
import markdownWorker from "./script/edge/worker-markdown.mjs";
import { wrapFetch } from "./script/edge/worker-analytics.mjs";

export default {
  fetch: wrapFetch(markdownWorker),
};
```

When neither `env.ANALYTICS_KV` nor `env.ANALYTICS` is bound, upstream requests are served directly with zero overhead and zero headers added.

## Bindings and environment variables

| Binding / Variable | Purpose |
| --- | --- |
| `ANALYTICS_KV` | Optional Cloudflare KV namespace storing the aggregated `modootoday.edge-analytics.v1` JSON snapshot. |
| `ANALYTICS` | Optional custom sink (`recordEvent`/`getReport`) or Workers Analytics Engine binding (`writeDataPoint`). |
| `ANALYTICS_KEY` | Optional KV key name (defaults to `edge-analytics:v1`). |
| `ALLOWED_ORIGIN` | Optional comma-separated exact CORS origin allowlist. No wildcard `*` is emitted when restricted or unset. |
| `REPORT_TOKEN` | Required Bearer token for `GET /_analytics/report.json`. Unset keeps the endpoint disabled (`403`). |

## Endpoints

### `POST /_analytics/search-zero`

Records a zero-result client search term as `{ "query": "your search term" }`:

- Body size is capped at `1024` bytes (both `Content-Length` and streamed bytes; oversized requests return `413`).
- Control characters, email addresses, `Bearer` strings, credential/query URLs, and common API token patterns (`sk-`, `ghp_`, `AKIA`, JWTs) are stripped before storage.
- Queries are trimmed, whitespace-collapsed, and truncated to `80` characters.
- Responses always set `Cache-Control: no-store`, `X-Content-Type-Options: nosniff`, and zero `Set-Cookie` headers.

To wire the theme search UI (header, search page, and command palette) to this endpoint, add:

```yaml
modootoday:
  search:
    zero_endpoint: /_analytics/search-zero
```

### `GET /_analytics/report.json`

Returns the current `modootoday.edge-analytics.v1` snapshot gated by constant-time Bearer token comparison:

- Missing `REPORT_TOKEN` returns `403`.
- Missing `Authorization` header returns `401` with `WWW-Authenticate: Bearer`.
- Wrong token returns `403` without logging or reflecting the supplied value.
- Valid requests return `200` with `Cache-Control: no-store` and zero `Set-Cookie` headers.

## Privacy guarantees

`recordEvent` never stores IP addresses, raw `User-Agent` strings, cookies, authorization headers, or query strings. Requests are grouped strictly into coarse agent classes (`mcp-client`, `ai-assistant`, `ai-crawler`, `search-bot`, `cli-agent`, `browser`, `other`), edge surfaces (`mcp`, `llms`, `md-twin`, `skill`, `search-zero`, `api-catalog`, `agent-card`, `other`), and HTTP status buckets (`2xx`–`5xx`, `other`).

Open the downloaded JSON in the local [Edge analytics report viewer](../../guides/tools/edge-analytics.md) to inspect charts and export CSV or Markdown offline.
