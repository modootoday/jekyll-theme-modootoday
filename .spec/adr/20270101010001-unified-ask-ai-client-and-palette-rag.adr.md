---
id: adr:modootoday/20270101010001
title: Extract pure Ask-AI client module and enable lazy search-chunks RAG grounding in palette
status: active
created: 2027-01-01T01:00:01Z
updated: 2027-01-01T01:00:01Z
rel:
  governs: [assets/js/modootoday/ai/client.js, assets/js/modootoday/ai/ask.js, assets/js/modootoday/chrome/palette-ask.js, _layouts/default.html, _includes/modootoday/assets/registry.html]
  depends_on: [adr:modootoday/20261225014504, adr:modootoday/20261231050003]
---

# Unified Ask-AI client and search palette RAG grounding

## Context

Verified baseline (`main` `44ccea14`, `v2.21.0`):
- `assets/js/modootoday/ai/ask.js` (`150L`, **0L headroom**) combines pure request/validation helpers (`validateEndpoint`, `validateCitationUrl`, `buildAskPayload`, `readCap`) with standalone panel DOM wiring (`init`).
- `assets/js/modootoday/chrome/palette-ask.js` (`103L`, `2,176 B` cap) imports `buildAskPayload`, `validateCitationUrl`, and `validateEndpoint` directly from `../ai/ask.js`, pulling standalone panel DOM code into the command-palette import graph.
- `palette-ask.js` currently sends `buildAskPayload(query, [])` with an empty chunk array instead of grounding answers against the site's built `search-chunks.json`.
- `_layouts/default.html` emits `data-mt-ask-palette` on `<search class="mt-search">` when `modootoday.ai_search.enabled == true` and `palette == true`, without exposing the `search-chunks.json` URL.

## Decision

1. **Extract pure, zero-DOM-side-effect `assets/js/modootoday/ai/client.js` (`<= 120L`):**
   - Must contain zero `document`/`window` globals or top-level side effects so both UI shells and Node unit tests import it cleanly.
   - Exported contract:
     - `validateEndpoint(raw, { sameOrigin = false, pageOrigin = "" }) -> string | null` — rejects control chars, non-`https:`, userinfo (`username`/`password`), and cross-origin when `sameOrigin` is `true`.
     - `validateCitationUrl(raw, pageOrigin = "") -> { href: string, external: boolean } | null` — rejects control chars, protocol-relative `//`, backslashes, userinfo, and non-`https:` external URLs.
     - `buildAskPayload(query, chunks, { model = "", maxChunks = 5 }) -> { query, chunks, model? }` — deterministic keyword scoring, clamped `maxChunks` (`<= 20`), control-char-free optional `model`.
     - `loadChunks(fetchFn, rawUrl, { maxBytes = 524288, signal }) -> Promise<Array>` — lazy fetch of `search-chunks.json`, enforcing strict `524288 B` cap (`content-length` preflight + streaming reader cancel), same-origin relative path requirement, and rejection of path traversal (`..`), backslashes, protocol-relative `//`, schemes, and control chars.
     - `executeAsk(fetchFn, opts) -> Promise<object>` — unified streaming/JSON execution delegating stream decoding to `./stream.js`, clamping `timeoutMs` (`<= 30000`) and `maxBytes` (`<= 262144`), managing `AbortController` timeout vs caller cancel, and setting `credentials: "omit"`.
2. **Refactor both consumers into thin UI shells (`<= 130L` / `<= 120L`):**
   - `assets/js/modootoday/ai/ask.js` (`<= 130L`): imports shared helpers exclusively from `./client.js` (keeping existing re-exports only if required by public tests) and keeps standalone panel DOM wiring (`init`).
   - `assets/js/modootoday/chrome/palette-ask.js` (`<= 120L`): imports shared helpers exclusively from `../ai/client.js`; **drops the import of `../ai/ask.js` completely**. Lazily fetches `search-chunks.json` from `box.dataset.askChunksUrl` on the first Ask query and caches the resolved array per palette instance.
3. **Emit `data-ask-chunks-url` in `_layouts/default.html`:**
   - Inside the existing `ai_search.enabled == true and ai_search.palette == true` branch on `<search class="mt-search">`, emit `data-ask-chunks-url` pointing to the built `search-chunks.json` respecting `baseurl` via `relative_url`.
4. **Asset registry & manifest:**
   - Add an `ai-client` import row in `_includes/modootoday/assets/registry.html` with gzip cap (`ceil(gzip_l9 * 1.1 / 128) * 128`).
   - Update dependency lists on `ask` and `palette-ask` rows to reference `/assets/js/modootoday/ai/client.js` (removing `/assets/js/modootoday/ai/ask.js` from `palette-ask`).
   - Regenerate manifest via `node script/assets/esm-manifest.mjs --write`.

## Security & Governance Constraints

- Zero DOM side effects inside `ai/client.js`; zero `innerHTML`/`outerHTML`/`insertAdjacentHTML` or `localStorage` across all touched modules.
- Strict `524288 B` cap and same-origin traversal guard on `loadChunks`; `credentials: "omit"` on all outbound requests.
- `ai/client.js <= 120L`, `ai/ask.js <= 130L`, `chrome/palette-ask.js <= 120L`; all tests `<= 300L`.

## Verification Plan

- `node --test test/js/ai/*.test.js test/js/chrome/palette*.test.js test/js/assets/esm-manifest.test.js`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/theme/assets/sheet_caps_test.rb`

## Status

Draft. Pending implementation on `v222/js` and independent verification.
