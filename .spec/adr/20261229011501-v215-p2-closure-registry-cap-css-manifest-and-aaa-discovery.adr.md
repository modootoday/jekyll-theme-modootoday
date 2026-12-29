---
id: adr:modootoday/20261229011501
title: Close v2.15 P2 gaps across MCP Apps, CSS manifest partial hashing, registry line cap, and AAA discovery
status: active
created: 2026-12-29T01:15:00Z
updated: 2026-12-29T01:25:00Z
rel:
  governs: [script/mcp/lib/apps.mjs, script/mcp/lib/capabilities.mjs, script/mcp/lib/protocol.mjs, script/assets/css-manifest.mjs, _includes/modootoday/assets/registry.html, lib/modootoday/check/aaa/pillar_discovery.rb, test/check/v216]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions]
---

# Decision

Resolve all remaining `v2.15.0` P2 audit items and governance debt without breaking existing sites or public contracts.

## Changes

1. **MCP Apps hardening (`script/mcp/lib/{apps,capabilities,protocol}.mjs`):**
   - Advertise `capabilities.ui = {}` in `initialize` responses when at least one valid `ui://` app exists (matching `server/discover`).
   - Enforce a safe `mimeType` allowlist (`text/html`, `text/plain`, `application/json`, `image/svg+xml`, permitting safe `; key=val` parameters without quotes/control chars).
   - Attach default read-only `_meta.ui.csp` (`"default-src 'none'; style-src 'unsafe-inline'; img-src data: https:"`) on HTML `resources/read` payloads when the manifest does not supply an explicit `_meta.ui.csp`.
2. **CSS manifest partial hashing (`script/assets/css-manifest.mjs`):**
   - Parse `{% include modootoday/assets/imports.html row="<name>" %}` directives, resolve the row's partial list from `_includes/modootoday/assets/registry.html`, and include all referenced Sass partials in the stylesheet dependency tree and SHA-256 content hash.
3. **Asset registry line cap (`_includes/modootoday/assets/registry.html`):**
   - Compact header/footer comment lines and redundant blank lines ONLY so the file is `<= 150` lines while preserving every asset row and the exact `parseRegistry` contract.
4. **AAA discovery pillar (`lib/modootoday/check/aaa/pillar_discovery.rb`):**
   - Include `http-message-signatures-directory` and `mcp-apps.json` in `WK_DISCOVERY` / `check_domain_discovery`.

## Consequences

- Closes every deferred P2 item from `v2.15.0` and brings `registry.html` back under the 150-line governance cap.
- Partial edits inside Liquid-routed Sass components now invalidate `css_manifest.json` hashes reliably.
