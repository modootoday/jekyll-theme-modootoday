---
id: adr:modootoday/20261231050003
title: Search palette opt-in Ask AI streaming panel (BYO MCP or Worker endpoint)
status: active
created: 2026-12-31T05:00:03Z
updated: 2026-12-31T13:15:00Z
rel:
  governs: [assets/js/modootoday/ai/ask.js, assets/js/modootoday/chrome/palette.js, lib/modootoday/check/config/keys/pages/ai_search.rb, _includes/modootoday/assets/registry.html]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261225014504]
---

# Search palette opt-in Ask AI streaming panel (BYO MCP or Worker)

## Context

Verified baseline (`main` `89cf6a33`, `v2.20.0`):
- **Existing config key:** `modootoday.ai_search` is already registered in `lib/modootoday/check/config/keys/pages/ai_search.rb` (`61L`, `KEYS = %w[enabled endpoint model max_chunks placeholder label same_origin]`). Do **not** invent a duplicate `modootoday.search.ask_ai` key.
- `assets/js/modootoday/ai/ask.js` (`148L` — only `2L` headroom; `3,096 / 3,456 B` gz, `360 B` headroom) supports non-streaming JSON Q&A only, with `validateEndpoint`, `validateCitationUrl`, `buildAskPayload`, and `readCap`.
- `assets/js/modootoday/chrome/palette.js` (`139L` — `11L` headroom; `2,534 / 2,944 B` gz, `410 B` headroom) provides WAI-ARIA 1.2 `<dialog>` combobox/listbox search and `>` actions with zero AI tab integration.
- Strict CSP does not yet cross-check `modootoday.ai_search.endpoint` / `allow_origins` against `connect-src`.

## Proposed Decision (Draft — v2.21.0 WP3)

1. **Extend existing `modootoday.ai_search` (zero breaking config changes):**
   - Add optional keys to `lib/modootoday/check/config/keys/pages/ai_search.rb`:
     - `palette` (boolean, default `false`): mount lazy `Ask AI` tab inside `Cmd/Ctrl+K` palette.
     - `stream` (boolean, default `false`): opt into SSE (`text/event-stream`) or NDJSON (`application/x-ndjson`) streaming responses.
     - `allow_origins` (array of `https://` origins without paths/userinfo/wildcards): restrict rendered citation URLs and validate `connect-src`.
   - Enforce cross-origin `connect-src` validation in `modootoday-check` when `csp: strict` and `ai_search.enabled == true`: if `endpoint` origin differs from `site.url` origin, verify it is listed in `csp_extra.connect_src` (or `same_origin: true`), otherwise emit a clear config error.
2. **Modular streaming parser (`assets/js/modootoday/ai/stream.js`, new, `<= 110L`):**
   - Incremental SSE (`data: ...` with `[DONE]` sentinel) and NDJSON line parser over `ReadableStream` with strict `maxBytes` cap (`262144` max), UTF-8 streaming decode (`fatal: false`), abort propagation, and `textContent` chunk emission only (zero `innerHTML`).
   - Gracefully falls back to JSON response parsing when server returns `application/json`.
   - Register as an `import` dep for `ask.js` (and `palette-ask.js`) in `_includes/modootoday/assets/registry.html`; keep `ask.js <= 145L` and under `3,456 B` gz.
3. **Lazy-loaded palette tab (`assets/js/modootoday/chrome/palette-ask.js`, new, `<= 120L`):**
   - Loaded via dynamic `import()` ONLY when `modootoday.ai_search.enabled == true` AND `palette == true` (`data-mt-ask-palette` attribute on `.mt-search`).
   - Sites that do not opt in load **0 extra bytes** and keep `palette.js` under `2,944 B` gz (`<= 145L`).
   - Reuses `validateEndpoint`, `validateCitationUrl` (enforcing `allow_origins` + same-origin), and `stream.js`. Displays streamed text via `textContent` with `role="status"` live updates, cancel button, and clickable citation list (`rel="noopener noreferrer"` on external origins).
4. **Tests:**
   - `test/js/ai/stream.test.js` (`<= 220L`): SSE split-chunk boundaries, NDJSON, `[DONE]`, overflow cap, abort, XSS payloads rendered verbatim as text.
   - `test/js/chrome/palette-ask.test.js` (`<= 220L`): lazy-off zero network, WAI-ARIA tab keyboard switching, `allow_origins` citation filtering.
   - Extend config tests for `ai_search` keys + cross-origin `connect-src` enforcement.

## Security & Governance Constraints

- Default disabled; 0 bytes added on non-opt-in sites.
- Strict CSP (`script-src 'self'`, validated `connect-src`), zero `innerHTML`/`outerHTML`/`insertAdjacentHTML`, `credentials: "omit"`.
- Files `<= 150L`; run `node script/assets/esm-manifest.mjs --write` after registry updates.

## Verification Plan

- `node --test test/js/ai/*.test.js test/js/chrome/palette*.test.js test/js/assets/esm-manifest.test.js`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/check/config/ai_search_test.rb` (or matching config test path)
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile sh script/ci/fast-gate`

## Status

Draft only. Ready for implementation in `v2.21.0` upon operator approval.
