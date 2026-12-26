---
id: adr:modootoday/20261226080003
title: Frontend strict CSP and Trusted Types hardening, missing feature CSS, 30-locale i18n, UX/a11y/RTL fixes, and Playwright QA
status: active
created: 2026-12-26T08:00:00Z
updated: 2026-12-26T08:35:00Z
rel:
  governs: [assets/js/modootoday, assets/css/modootoday, _sass/modootoday, src/components, _layouts, _includes/modootoday, i18n, test/js, test/system/audit]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/technical-standards, adr:modootoday/20261226032503]
---

# Frontend strict CSP and Trusted Types hardening, missing feature CSS, 30-locale i18n, UX/a11y/RTL fixes, and Playwright QA

## Context

The Domain 3 exhaustive audit (38 items) identified concrete frontend bugs and omissions:
- `_layouts/doc.html:39` points localized `link_preview` at `/search-<lang>.json` instead of `mt_search_index` (`/<lang>/search.json`).
- `test/system/audit/a11y/trusted-types.mjs:6` omits `modootoday-code-run` and `modootoday-preview`; `QA_TT=1` never runs in CI; `code-preview.js` lacks an inner CSP `<meta>`.
- `code-run.js` kills async output synchronously on `finally{done}`, blinds syntax errors, and drops `console.info`/`debug`/`table`.
- `hybrid.js` rejects TypedArray/Int8 vectors, silently ignores shards lacking `vocab`, breaks on `?v=` query strings, retokenizes per keystroke, drops `useFuzzy`, and unconditionally fetches `search-vec.json` (causing 404 noise).
- Nine shipped JS features lack theme CSS rules; JS caps are at 90–94.7% across 16 modules; new JS UI strings are hardcoded in English across 30 locales; 14 recent features lack Playwright browser audits.

## Decision

1. **Security, Trusted Types & core JS fixes**: align `_layouts/doc.html:39` with `mt_search_index`; allow `modootoday-mermaid modootoday-code-run modootoday-preview` in `trusted-types.mjs` and surface policy errors; inject strict inner CSP `<meta>` in `code-preview.js`; split `code-run` into two `<script>` tags (shim + error/rejection listener first, user code second) with `console.info`/`debug`/`table`, short async settle, `data-code-run-timeout`, truncation notice, `:disabled` styling, and `dir="ltr"` output; fix `hybrid.js`/`loader.js`/`search.js`/`record.html` (Int8/TypedArray/`{scale,data}`, `?v=` stripping, `/<lang>/search.json` -> `/<lang>/search-vec.json`, cached BM25F stats, `useFuzzy`, opt-in vec fetch, CJK bigrams, opt-in rich index fields, same-origin check).
2. **Missing CSS sheets & registry headroom**: ship minimal light/dark/RTL-aware CSS sheets for `slides`, `palette`, `search-facets`, `api-playground` (incl. `openapi-try`, `graphql-try`, `json-tree`), `ask`, `code-preview`, and `feedback-comment`, registered in `registry.html` and conditionally loaded in `sheets.html`. Bump tight JS caps (`>= 90%`) in `registry.html` and regenerate ESM/CSS manifests.
3. **Component UX/a11y/RTL/Liquid fixes & 30-locale i18n**: fix `palette`, `link-preview`, `backlinks-graph`, `chart-interactive`, `slides`, `feedback`, `session-auth`/`playground`/`graphql-try`/`openapi-try`/`json-tree`, `ask`/`search-chunks`, `default.html:61`, `graphql-try.html`, `backlinks.html`, `sheets.html`, `offline.js`, and `modootoday-mermaid.js` (`foreignObject`). Add new namespaces (`code_run`, `code_preview`, `backlinks`, `slides`, `ask`, `api`, `chart_interactive`, `palette`, `json_tree`) across `i18n/en.yml` and all 29 non-en locales (0 missing / 0 extra keys).
4. **Test & Playwright QA coverage**: add unit tests (incl. `math`/`mermaid`) and Playwright feature audits in `test/system/audit/features/` covering untested v2.5–v2.10 features under `QA_TT=1`.

## Consequences

Every shipped interactive feature renders with theme-consistent, accessible, RTL-safe, localized styles and passes enforcing Trusted Types checks in CI.
