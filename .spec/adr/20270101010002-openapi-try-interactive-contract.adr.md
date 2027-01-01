---
id: adr:modootoday/20270101010002
title: End-to-end OpenAPI openapi-try interactive contract (servers, path/query params, headers toggle, cURL redaction)
status: active
created: 2027-01-01T01:00:02Z
updated: 2027-01-01T01:00:02Z
rel:
  governs: [lib/modootoday/stubs/openapi/samples.rb, _includes/modootoday/doc/openapi-try.html, assets/js/modootoday/api/http-client.js, assets/js/modootoday/content/openapi-try.js]
  depends_on: [adr:modootoday/20261224084502, adr:modootoday/20261225014504, adr:modootoday/20261231050002]
---

# End-to-end OpenAPI `openapi-try` interactive contract

## Context

Verified baseline (`main` `44ccea14`, `v2.21.0`):
- `lib/modootoday/stubs/openapi/samples.rb` (`119L`) `try_entry(spec, op)` emits only `method`, `url`, and optional `content_type`/`body`, discarding OpenAPI `servers[]`, path template, and parameter definitions.
- `_includes/modootoday/doc/openapi-try.html` (`24L`) forwards only `data-method`, `data-url`, `data-headers`, `data-body`, and `data-same-origin`.
- `assets/js/modootoday/content/openapi-try.js` (`116L`, `2,432 B` cap) executes against a single hardcoded URL with no server switcher, no `{param}` path substitution or query-string builder, and no Response Body / Headers toggle.
- `assets/js/modootoday/api/http-client.js` (`116L`) returns response `headers` from `collectHeaders` as an array of `[key, value]` pairs rather than a plain lowercase-key object.

## Decision

1. **Extend `Samples.try_entry` (`lib/modootoday/stubs/openapi/samples.rb`, `<= 150L`):**
   - Preserve existing `method`, `url`, `content_type`, and `body` keys (non-breaking).
   - Add optional keys when present:
     - `servers`: deduplicated allowlist of `https://` server URLs without userinfo or control chars (stripped of trailing `/`).
     - `path_template`: raw OpenAPI operation path (e.g., `/users/{id}`).
     - `params`: normalized array of `{ "name" => ..., "in" => "path" | "query", "required" => bool, "example" => ... }`.
   - Generated Markdown must remain raw-HTML-free (`md-components v1`).
2. **Declarative Liquid bridge (`_includes/modootoday/doc/openapi-try.html`):**
   - Emit escaped JSON attributes only when populated: `data-servers`, `data-path-template`, and `data-params`.
   - Maintain strict CSP: zero inline scripts, styles, or event handlers; zero network requests until user click.
3. **Response header object contract (`assets/js/modootoday/api/http-client.js`, `<= 140L`):**
   - Preserve existing `headers` as `[key, value]` pairs for backward compatibility with `api/playground.js`, and add `headersMap` as a plain lowercase-key object (`{ [lowerName]: value }`) alongside `status`, `statusText`, `durationMs`, `body`, `truncated`, and `contentType`.
   - Always enforce `timeoutMs` by chaining any caller-supplied `AbortController.signal` into the internal timeout controller, and ensure consumers tolerate legacy/mocked shapes safely.
4. **Interactive DOM-only controls (`assets/js/modootoday/content/openapi-try.js`, `<= 150L`):**
   - **Server dropdown:** when `data-servers` contains `>= 2` allowlisted HTTPS entries, render a `<select>` (`data-openapi-server`) using DOM APIs only; fallback to `data-url` otherwise.
   - **Path & query inputs:** render labeled inputs for `params` (`in: "path" | "query"`), substituting `{name}` in `path_template` via `encodeURIComponent` and appending non-empty query parameters via `URL.searchParams`.
   - **URL re-validation:** every resolved URL (after server selection, path substitution, and query serialization) **must** pass `validateApiUrl` (HTTPS-only, no userinfo/control chars, optional `sameOrigin`).
   - **Response Body / Headers toggle:** provide accessible toggle buttons switching between formatted JSON tree/body view and response headers listing (text nodes only).
   - **cURL redaction & abort handling:** keep case-insensitive header redaction (`authorization` and active API key header name) in cURL preview, distinguish user-cancelled vs timed-out `AbortError`, and retain the `typeof document !== "undefined"` auto-init guard.

## Security & Governance Constraints

- Strictly DOM-only rendering (`createElement`, `textContent`, `replaceChildren`/`removeChild`); zero `innerHTML`/`outerHTML`/`insertAdjacentHTML`, zero `localStorage`.
- `encodeURIComponent` on all `{param}` path segments; post-substitution `validateApiUrl` check prevents server/param URL injection.
- `samples.rb <= 150L`, `http-client.js <= 140L`, `openapi-try.js <= 150L`, tests `<= 300L`.
- Run `node script/assets/esm-manifest.mjs --write` after JS changes; respect `sheet_caps_test.rb` gzip budgets.

## Verification Plan

- `node --test test/js/api/*.test.js test/js/content/openapi-try.test.js test/js/assets/esm-manifest.test.js`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/stubs/openapi_test.rb`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/theme/assets/sheet_caps_test.rb`

## Status

Draft. Pending implementation on `v222/js` and independent verification.
