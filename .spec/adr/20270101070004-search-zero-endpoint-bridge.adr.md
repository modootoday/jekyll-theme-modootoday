---
id: adr:modootoday/20270101070004
title: Opt-in cookieless modootoday.search.zero_endpoint client bridge
status: active
created: 2027-01-01T07:00:04Z
updated: 2027-01-01T07:00:04Z
rel:
  governs: [lib/modootoday/check/config/keys/pages/search.rb, _layouts/default.html, assets/js/modootoday/chrome/search.js, assets/js/modootoday/chrome/search/zero.js]
  depends_on: [adr:modootoday/20270101010005]
---

# Opt-in cookieless `modootoday.search.zero_endpoint` client bridge

## Context

`script/edge/worker-analytics.mjs` (`v2.22.0`) provides a privacy-preserving `POST` collector for zero-result search queries, but the client search UI does not yet emit optional reports when configured. `assets/js/modootoday/chrome/palette.js` is already at `150/150L`, whereas `assets/js/modootoday/chrome/search.js` (`109L`) owns header search, search page results, and `box.mtQuery` (used by the command palette).

## Decision

1. Add `zero_endpoint` to `modootoday.search` in `lib/modootoday/check/config/keys/pages/search.rb`. Accept only:
   - an `https://` URI with a non-empty host, no `userinfo`, and no whitespace/control chars; or
   - a site-relative path starting with `/` (rejecting `//`, `\`, `..` segments, and whitespace/control chars).
2. Emit `data-zero-endpoint` on `<search class="mt-search">` in `_layouts/default.html` only when configured.
3. Implement the debounced (`600ms`), deduplicated (`Set`, max 32 entries per page load), cookieless (`credentials: "omit"`, `keepalive: true`, JSON `{ query: q.slice(0, 80) }`) zero-result reporter in a lazily imported module `assets/js/modootoday/chrome/search/zero.js`, dynamically loaded by `chrome/search.js` only when `data-zero-endpoint` is present, validating the endpoint client-side before sending and hooking both `show(...)` and `box.mtQuery(...)`. This keeps `search.js` within its `2560 B` gzip budget and adds zero bytes when unconfigured.
4. Send zero requests when unset or on page load.

## Security & Privacy Constraints

- Reject `http://`, `javascript:`, `data:`, `//protocol-relative`, userinfo, backslashes, `..`, and control chars in both Ruby config validation and client JS.
- Never attach cookies or user identifiers; cancel pending timers as soon as a query yields hits.

## Verification Plan

- `node --test test/js/chrome/search.test.js`
- Search config validation tests and `assets/js/modootoday/chrome/search.js` gzip budget `<= 2560 B`.

## Status

Active. Verified in v2.23.0 Option A.
