---
nav_order: 130
title: Web Bot Auth, edge headers, and MCP Apps
description: Publish an RFC 9421 public-only JWKS directory, attach declarative edge response headers, and expose optional MCP Apps ui:// resources.
last_modified_at: 2026-12-28T19:50:00+00:00
---
# Web Bot Auth, edge headers, and MCP Apps

`v2.15.0` adds three opt-in extensions for 2026 web and agent standards without changing default builds or breaking classic GitHub Pages compatibility.

## 1. Web Bot Auth key directory (`layout: bot-auth`)

Create `.well-known/http-message-signatures-directory` with `layout: bot-auth` and include `.well-known` in `_config.yml`:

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

The layout renders `{"keys": [...]}` escaped via `jsonify`. Never commit private keys: `modootoday-check` (`WellKnown::BotAuth`) validates every stub and built output and fails immediately if:

- `keys:` is missing or empty,
- `kty` is not `OKP`, `EC`, or `RSA` (or required public fields `n`/`e` or `crv`/`x` are missing),
- any private key member (`d`, `p`, `q`, `dp`, `dq`, `qi`, `oth`) is present, or
- `.well-known` is missing from `include:` in `_config.yml`.

## 2. Declarative edge response headers (`script/edge/headers.mjs`)

Classic GitHub Pages does not emit custom HTTP response headers. Pass declarative options to `script/edge/worker-markdown.mjs` (`env.EDGE_HEADERS`), `script/edge/deno-markdown.mjs` (`options.headers`), or `script/edge/vercel-markdown.mjs` (`options.headers`), or call `buildEdgeHeaders` / `applyEdgeHeaders` directly:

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

All header names and values are checked against CRLF and control characters (`assertSafeHeader`), and `Link` targets must be same-origin relative paths (not `//`) or `http:`/`https:` URLs without userinfo.

## 3. MCP Apps `ui://` metadata (`script/mcp/lib/apps.mjs`)

To advertise optional interactive UI resources over the theme MCP bridge (`script/mcp/lib/protocol.mjs`), publish `/mcp-apps.json` or `/_data/mcp_apps.json`:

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

When a valid manifest is present (up to 100 entries):

- `server/discover` advertises `capabilities.ui: {}`.
- `resources/list` appends each validated `ui://` resource and `resources/read` returns its contents.
- `tools/list` attaches `_meta.ui.resourceUri` to any tool matching `tool`.

URIs must start with `ui://`, stay within 256 characters, and contain only `[A-Za-z0-9._-]` path segments without control characters, backslashes, whitespace, query strings, fragments, `//`, `.`, or `..`.

See also the [AI agents guide](../../guides/agents.md) and [Public API](../../reference/api.md).
