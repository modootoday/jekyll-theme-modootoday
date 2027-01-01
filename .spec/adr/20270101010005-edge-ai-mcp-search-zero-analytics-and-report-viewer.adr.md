---
id: adr:modootoday/20270101010005
title: Edge AI, MCP, and search-zero analytics collector with static report viewer
status: active
created: 2027-01-01T01:02:00Z
updated: 2027-01-01T01:02:00Z
rel:
  governs: [script/edge/analytics.mjs, script/edge/worker-analytics.mjs, docs/assets/js/tools/edge-report-model.js, docs/assets/js/tools/edge-report.js, docs/assets/css/tools/edge-report.css, docs/recipes/system, docs/guides/tools]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20270101010001]
---

# Edge AI, MCP, and search-zero analytics with static report viewer

## Context

Static GitHub Pages sites using `script/edge/` (`6/12` direct files) negotiate Markdown for AI agents (`worker-markdown.mjs`, `vercel-markdown.mjs`, `deno-markdown.mjs`), serve MCP endpoints, and run client-side search without any privacy-preserving visibility into AI/crawler demand or zero-result search queries. Operators need an opt-in, zero-cookie, zero-PII collector and a browser-only viewer compatible with strict CSP (`script-src 'self'; style-src 'self'`).

## Decision

1. **Core schema & privacy helpers (`script/edge/analytics.mjs`, `<= 150L`, `7/12` in `script/edge/`):**
   - Defines versioned JSON schema `modootoday.edge-analytics.v1` aggregating AI/bot/markdown traffic, MCP calls, and search-zero query terms with zero cookies, zero IP addresses, and zero user identifiers.
   - Provides deterministic PII scrubbing and `80`-character query truncation (emails, URLs with credentials/query strings, bearer/token patterns, control chars) before recording or exporting any search-zero term.
   - Exposes constant-time Bearer token verification helper (`REPORT_TOKEN`) so report reads never leak token length/prefix timing.
2. **Composable Worker wrapper (`script/edge/worker-analytics.mjs`, `<= 150L`, `8/12` in `script/edge/`):**
   - Exports composable `wrapFetch(handler, opts)` that observes responses without altering upstream Markdown/HTML delivery when disabled or unconfigured.
   - Enforces strict CORS allowlist (no wildcard reflection with credentials), `Cache-Control: no-store` on analytics endpoints, and constant-time Bearer `REPORT_TOKEN` auth on report GET endpoints.
   - Accepts search-zero `POST` payloads strictly capped at `<= 1024 B`, runs PII scrubbing and `80`-char truncation, and drops malformed/oversized/disallowed requests without throwing.
3. **Static report viewer (`<edge-analytics-report>` custom element):**
   - `docs/assets/js/tools/edge-report-model.js` (`<= 150L`): pure parser/validator for `modootoday.edge-analytics.v1` JSON (bounded counts/rows, sanitized labels, computed bar percentages).
   - `docs/assets/js/tools/edge-report.js` (`<= 150L`): defines `<edge-analytics-report>` matching the `theme-customizer.js` architecture — file/paste JSON input, summary cards, horizontal bar rows, zero network calls required.
   - `docs/assets/css/tools/edge-report.css` (`<= 150L`): layout & bar styling driven via CSSOM custom property `--bar-pct` (zero inline `style=` attributes).
4. **Docs & tests:**
   - EN/KO/JA recipe docs: `docs/recipes/system/edge-ai-analytics{,.ko,.ja}.md`.
   - EN/KO/JA tool guide docs: `docs/guides/tools/edge-analytics{,.ko,.ja}.md`.
   - Unit tests: `test/js/edge/analytics.test.js` (`<= 300L`) covering schema `modootoday.edge-analytics.v1`, `<= 1024 B` search-zero cap, PII scrubbing, `80`-char truncation, strict CORS, constant-time `REPORT_TOKEN` auth, `Cache-Control: no-store`, and viewer model validation.

## Security & Governance Constraints

- Zero cookies, zero IP logging, zero `localStorage`, zero `innerHTML`/`outerHTML`/`insertAdjacentHTML`, zero inline `<script>` or `style=`.
- Constant-time comparison for `REPORT_TOKEN`; strict `<= 1024 B` POST limit and `80`-char scrubbed query cap; `Cache-Control: no-store`.
- All code files `<= 150L`, tests `<= 300L`, `script/edge/` at `8/12`, `docs/assets/js/tools/` `<= 12`, `docs/assets/css/tools/` `<= 12`.

## Verification Plan

- `node --test test/js/edge/analytics.test.js`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/project/layout_test.rb`

## Status

Draft. Pending Option B implementation and independent verification.
