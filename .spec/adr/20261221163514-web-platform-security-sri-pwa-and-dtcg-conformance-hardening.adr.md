---
id: adr:modootoday/20261221163514
title: Web platform, security, SRI, PWA, and DTCG conformance hardening
status: active
created: 2026-12-21T16:35:14Z
updated: 2026-12-21T17:05:36Z
rel:
  governs: [lib/modootoday/check, assets/js/modootoday/pwa, script/tokens-json, test/system/audit]
  depends_on: [sot:modootoday/technical-standards, adr:modootoday/20261219133600]
---

# Web platform, security, SRI, PWA, and DTCG conformance hardening

## Context

The technical standards audit identified conformance gaps in SRI parsing (`<LINK>` case sensitivity, single/valueless quotes, `preload`/`modulepreload`), HTML5 autonomous custom element name checks, strict CSP audit directives, PWA non-cacheable route parity and `search.<lang>.json` handling, manifest icon MIME types, WCAG 2.2 AA sRGB linearization threshold (`0.03928` vs `0.04045`), and DTCG token typing/`$schema` output.

## Decision

1. Harden `lib/modootoday/check/build/third_party.rb` with case-insensitive tag checks, single-quoted and valueless `crossorigin` handling, and external `<link rel="preload|modulepreload">` checks.
2. Validate HTML5 autonomous custom element names in `lib/modootoday/check/page/widget.rb` (`\A[a-z][a-z0-9._-]*-[a-z0-9._-]*\z`, rejecting the 8 reserved HTML names).
3. Unify PWA non-cacheable routes (`.jsonl`, `schemamap.xml`, `.well-known/`, `robots.txt`, `.xml` feeds) and add `search.<lang>.json` matching in `worker.js` and `offline.js`; guard `new Request(u)` inside `mt:warm` with `try/catch`; ensure safe `skipWaiting()` ordering without breaking PWA update flows.
4. Derive manifest icon MIME types from file extension (`.png`, `.svg`, `.webp`) in `_includes/modootoday/pwa/manifest.json` and allow `"fullscreen"` in `lib/modootoday/check/config/keys/serving/pwa.rb`.
5. Fix semantic alias type inference in `script/tokens-json`, emit `$schema`, add opt-in `--format=2025.10` (keeping default legacy JSON backwards-compatible), and validate all groups/types in `test/theme/v04_test.rb` and CI.
6. Update `test/system/audit/contrast.mjs` to `0.04045` and fail on missing expected semantic tokens; tighten `test/system/audit/config.mjs` `CSP` with `base-uri 'none'; object-src 'none'; form-action 'self'; connect-src 'self'` (keeping any breaking demo recipe documented if scoped).

## Consequences

Hardens browser security, offline correctness, accessibility math, and DTCG accuracy with zero breaking changes to existing `1.x` sites.
