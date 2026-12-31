---
id: adr:modootoday/20261231050002
title: OpenAPI openapi-try v2 with session-only auth and collapsible JSON tree
status: active
created: 2026-12-31T05:00:02Z
updated: 2026-12-31T13:15:00Z
rel:
  governs: [assets/js/modootoday/content/openapi-try.js, assets/js/modootoday/api, lib/modootoday/stubs/openapi, _includes/modootoday/assets/registry.html]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261224084502, adr:modootoday/20261225014504]
---

# OpenAPI `openapi-try` v2 with session-only auth and collapsible JSON tree

## Context

Verified baseline (`main` `89cf6a33`, `v2.20.0`):
- `assets/js/modootoday/api/` already contains reusable strict-CSP modules:
  - `http-client.js` (`116L`, `1,914 B` gz) — HTTPS check, forbidden headers, `readCap`, `durationMs`, cURL formatter
  - `json-tree.js` (`67L`, `1,116 B` gz) — DOM-only collapsible JSON tree, zero HTML sinks
  - `session-auth.js` (`72L`, `1,073 B` gz) — ephemeral in-memory / opt-in session auth clearing on `pagehide`
  - `playground.js` (`112L`, `2,227 / 2,560 B` gz, `333 B` headroom)
- `assets/js/modootoday/content/openapi-try.js` (`108L`, `2,116 / 2,432 B` gz, `316 B` headroom) currently **duplicates** `validateTarget`, `safeHeaders`, and `readCap` instead of importing from `../api/`, and renders plain `<pre>` output with no auth controls, latency/size metrics, or JSON tree.
- `lib/modootoday/stubs/openapi/` has **5/12 files**: `parser.rb` (`148L`), `render.rb` (`144L`), `samples.rb` (`119L`), `schema.rb` (`133L`), `v32.rb` (`131L`).

## Proposed Decision (Draft — v2.21.0 WP2)

1. **Reuse `assets/js/modootoday/api/` inside `openapi-try.js` (zero duplication):**
   - Refactor `assets/js/modootoday/content/openapi-try.js` (`<= 125L`) to import `http-client.js`, `json-tree.js`, and `session-auth.js`.
   - Register those three paths in `deps` for the `openapi-try` row in `_includes/modootoday/assets/registry.html` (matching `api-playground` and `graphql-try`), freeing gzip headroom well under `2,432 B`.
2. **Ephemeral memory-only auth (`persistSession: false` default):**
   - Support `Bearer` token and `API Key` (header or query parameter, validated against control chars / CRLF).
   - Never persist secrets to `localStorage`, `sessionStorage` (unless explicitly opted in by `data-auth-persist-allowed`), or URL history. Always clear on `pagehide` and via explicit `Clear` button.
   - Redact auth header/query values from copyable cURL snippets by default unless the user toggles reveal.
3. **Structured response metrics & safe rendering:**
   - Render JSON responses with `renderJsonTree(doc, value)` and non-JSON responses in `<pre dir="ltr">` via `textContent`.
   - Display status pill (`2xx`/`4xx`/`5xx`), elapsed `durationMs`, response byte size (`bodyBytes`), truncation indicator, and safe copy button.
4. **Build-time recursive `$ref` schema trees (`lib/modootoday/stubs/openapi/schema_tree.rb`, new, `<= 150L`, dir `6/12`):**
   - Emit pure-Markdown nested schema tree lists (`SchemaTree.render_markdown`) during `modootoday-stubs --openapi=SPEC` so generated `.md` stays 100% raw-HTML-free (`md-components v1` / `OpenAPIStubsTest` invariant), while retaining `SchemaTree.render_html` for static `<details>` / `<summary>` HTML rendering.
   - Enforce `$ref` cycle guard (`visited` Set) and bounded max recursion depth (`6`); emit `[circular $ref]` or `[max depth reached]` markers instead of crashing. Escape HTML metacharacters and render `array[T]` in Markdown mode so untrusted descriptions or generic types never emit raw tags.
   - Hook cleanly into `lib/modootoday/stubs/openapi/render.rb` (keeping `render.rb <= 150L`, `parser.rb` untouched at `148L`).
5. **Tests:** Extend `test/js/api/` and add `test/stubs/openapi/schema_tree_test.rb` (`<= 250L`) covering cycle detection, depth cap `6`, memory-only auth clearing, status/latency/bytes display, and `esm-manifest` dep resolution.

## Security & Governance Constraints

- Zero `innerHTML`, zero `localStorage`, HTTPS-only without userinfo, `credentials: "omit"` enforced.
- `openapi/` dir stays at `6/12` files; all code files `<= 150L`.
- Run `node script/assets/esm-manifest.mjs --write` after updating `registry.html` `deps`.

## Verification Plan

- `node --test test/js/api/*.test.js test/js/assets/esm-manifest.test.js`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/stubs/openapi/schema_tree_test.rb`
- `node script/assets/esm-manifest.mjs --check`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile sh script/ci/fast-gate`

## Status

Draft only. Ready for implementation in `v2.21.0` upon operator approval.
