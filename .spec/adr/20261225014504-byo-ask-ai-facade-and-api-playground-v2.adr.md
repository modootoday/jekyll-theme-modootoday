---
id: adr:modootoday/20261225014504
title: Opt-in BYO Ask-AI facade and API playground v2
status: active
created: 2026-12-25T01:45:04Z
updated: 2026-12-25T01:45:04Z
rel:
  governs: [assets/js/modootoday/content, lib/modootoday/stubs/openapi, lib/modootoday/stubs/specs, _includes/modootoday/assets/registry.html, lib/modootoday/check]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261224084502, adr:modootoday/20261224135002, adr:modootoday/20261222021004, sot:modootoday/technical-standards]
---

# Opt-in BYO Ask-AI facade and API playground v2

## Context

Static documentation sites benefit from a reader-initiated "Ask AI" interface backed by the site operator's own HTTPS endpoint (zero bundled paid AI, zero cookies, zero vendor lock-in), and API docs generated from OpenAPI/GraphQL/AsyncAPI benefit from richer interactive request building (`openapi-try` v2). Both must stay strictly opt-in, CSP Level 3 clean, and Trusted Types clean.

## Decision

1. **BYO Ask-AI facade (`modootoday.ask_ai`)**:
   - Off by default; zero runtime bytes and zero network calls on page load.
   - Config requires `endpoint:` (`https://` only, no userinfo, no control chars; optional `placeholder`/`label` overrides) validated by `modootoday-check`.
   - Client module (`assets/js/modootoday/content/ask-ai.js`, `<= 150` lines) renders strictly with DOM text nodes (`textContent`, zero `innerHTML`/Markdown-to-HTML sinks), sends `POST` JSON only on explicit user submit with `AbortController` timeout and response-size cap, and reports loading/errors via polite `role="status"` live region.
   - Registers explicit gzip cap row in `_includes/modootoday/assets/registry.html` and documents exact `connect-src` CSP allowance.
2. **API playground v2**:
   - Extend `openapi-try.js` (keeping `<= 150` lines, splitting small helper if needed) with typed parameter inputs, optional custom header allowlist (blocking forbidden/unsafe browser headers), JSON request-body editor with client-side syntax check, and copy-as-cURL output (shell-escaped safely).
   - Keep HTTPS-only enforcement, zero initial network requests, explicit body-size cap, and strict CSP/Trusted Types compliance.
   - Support generating compatible playground hooks from OpenAPI 3.1 (and read-only query/payload preview hooks for GraphQL/AsyncAPI docs without opening unauthorized WebSockets on page load).
3. **Verification**: Node unit tests covering HTTPS/userinfo rejection, timeout/size-cap handling, zero `innerHTML`, `role="status"` announcements, cURL escaping, and `registry.html` gzip caps.

## Consequences

Delivers privacy-respecting BYO AI Q&A and full interactive API exploration while preserving static Track A/B portability and zero default trackers or paid dependencies.
