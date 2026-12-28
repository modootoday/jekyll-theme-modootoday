---
id: adr:modootoday/20261228194504
title: Declarative edge response headers, opt-in Web Bot Auth directory, and MCP Apps ui:// metadata
status: active
created: 2026-12-28T19:45:00Z
updated: 2026-12-28T19:50:00Z
rel:
  governs: [_layouts/bot-auth.html, lib/modootoday/check/layouts/well_known, lib/modootoday/check/build/marketplace/paths.rb, script/edge, script/mcp/lib, lib/modootoday/schema/standards.yml, .spec/sot/technical-standards.sot.md]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/technical-standards]
---

# Decision

Add three opt-in 2026 web and agent standard extensions with zero impact on existing sites:

1. **Declarative edge headers (`script/edge/headers.mjs`):**
   - Helper wired into `markdown-negotiate.mjs` and Cloudflare/Deno/Vercel adapters to emit `Content-Usage` (IETF AIPREF), `Content-Signal`, `Speculation-Rules`, and RFC 8288 `Link` headers (`describedby`, `api-catalog`, `alternate` `text/markdown`) when configured.
   - Rejects CRLF and control characters in header names/values to prevent header injection.
2. **Web Bot Auth (`layout: bot-auth`, RFC 9421 / IETF `webbotauth`):**
   - Emits `/.well-known/http-message-signatures-directory` JWKS JSON (`{"keys": [...]}`) from front matter `keys:`.
   - Adds `"http-message-signatures-directory"` to `ALLOWED_WK` in `lib/modootoday/check/build/marketplace/paths.rb`.
   - Checker (`lib/modootoday/check/layouts/well_known/bot_auth.rb`) requires public JWK fields (`kty`, plus `crv`/`x` or `n`/`e`) and hard-fails if any private key member (`d`, `p`, `q`, `dp`, `dq`, `qi`, `oth`) is present.
3. **MCP Apps metadata (`script/mcp/lib/apps.mjs`):**
   - When a site publishes `_data/mcp_apps.json` or `/mcp-apps.json` with validated `ui://` entries, exposes them in `resources/list`, `resources/read`, and optional `_meta.ui.resourceUri` tool metadata.
   - Strictly validates `ui://` URI shape and rejects unsafe paths or traversal.
4. **Standards registry sync:**
   - Register `web-bot-auth` and `mcp-apps` in `lib/modootoday/schema/standards.yml` and `.spec/sot/technical-standards.sot.md`.

## Consequences

- Keeps `jekyll-theme-modootoday` ahead of 2026 agent discovery, cryptographic crawler authentication, and interactive MCP Apps conventions while remaining strictly opt-in and classic GitHub Pages compatible.
