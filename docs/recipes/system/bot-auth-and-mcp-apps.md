---
nav_order: 130
title: Web Bot Auth, edge headers, and MCP Apps
description: Publish an RFC 9421 public-only JWKS directory, attach declarative edge response headers, and expose optional MCP Apps ui:// resources.
last_modified_at: 2026-12-30T11:01:25+00:00
---
# Web Bot Auth, edge headers, and MCP Apps

`v2.15.0` adds three opt-in extensions for 2026 web and agent standards without changing default builds or breaking classic GitHub Pages compatibility. `v2.17.0` adds offline stdlib OpenSSL JWS verification for A2A Agent Cards and strict MCP edge `Origin`, protocol-version, and session-ID validation. `v2.18.0` adds runtime-agnostic MCP `2026-07-28` cache hints and HTTP weak `ETag`/`304` handling.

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

## 4. Offline A2A JWS verification (`well_known/jcs/verify.rb`)

**2.17** `modootoday-check` verifies detached RFC 8785 JCS/JWS signatures on built A2A Agent Cards offline using Ruby stdlib `OpenSSL` (zero `base64` require, zero external gems) in `lib/modootoday/check/layouts/well_known/jcs/verify.rb`:

- Supports `EdDSA` (Ed25519 OKP JWK via DER SPKI), `ES256` (P-256 EC JWK, 64-byte IEEE P1363 `r||s` to DER), `ES384` (P-384 EC JWK, 96-byte `r||s` to DER), `RS256`, and `PS256` (`salt_length: :digest`, `mgf1_hash: "SHA256"`).
- Resolves public keys from `protected["jwk"]` or a same-site `bot-auth` JWKS directory (`/.well-known/http-message-signatures-directory`) matched by `kid`. Rejects private key members (`d`, `p`, `q`, `dp`, `dq`, `qi`, `oth`, `k`), mismatched algorithms, and invalid signatures.
- Computes detached input `protected_b64.b64url(JCS.canonicalize(card_without_signatures))` and reports an error on verification failure while keeping structural checks passing when no matching public key is present offline.

## 5. Strict MCP edge validation (`script/mcp/lib/origin.mjs`)

**2.17** `script/mcp/lib/origin.mjs` (used by `script/mcp/lib/http.mjs`) hardens Streamable HTTP `/mcp` endpoints against DNS rebinding, protocol downgrade, and header injection:

- **`Origin`**: rejects malformed origins, non-`http(s)` schemes, userinfo, control chars, `null`, and wildcard `*` entries in `ALLOWED_ORIGINS`; requires an exact match against `ALLOWED_ORIGINS` or the request origin.
- **`MCP-Protocol-Version`**: rejects explicitly sent unsupported protocol versions on HTTP `POST /mcp` with HTTP `400` JSON-RPC error (`-32600`) instead of silent downgrade.
- **`MCP-Session-Id`**: validates optional session headers, rejecting control characters, non-ASCII bytes, or values over `128` bytes with HTTP `400`.

## 6. MCP `2026-07-28` cache hints and weak `ETag`/`304` (`script/mcp/lib/cache.mjs`)

**2.18** `script/mcp/lib/cache.mjs` is runtime-agnostic (zero Node-only imports, shared across Node, Cloudflare Workers, Deno, and Vercel) and powers both JSON-RPC cache hints and HTTP conditional requests:

- **`_meta` hints**: attaches `{ttlMs, cacheScope: "public"}` (`DEFAULT_CACHE_TTL_MS = 300000`) to `server/discover`, `tools/list`, `prompts/list`, `resources/list`, `resources/read`, `skills/list`, and `skills/get` when `protocolVersion >= "2026-07-28"` (`2025-03-26` responses stay untouched).
- **Weak `ETag` and `304`**: `computeWeakEtag(body)` computes a deterministic weak tag (`W/"<16 hex>"`) via double FNV-1a; `script/mcp/lib/http.mjs` sets `ETag`, `Cache-Control: public, max-age=300`, and `Vary: Origin, MCP-Protocol-Version`, returning an empty-body `304 Not Modified` when `If-None-Match` matches (`ifNoneMatchHit`).

See also the [AI agents guide](../../guides/agents.md) and [Public API](../../reference/api.md).
