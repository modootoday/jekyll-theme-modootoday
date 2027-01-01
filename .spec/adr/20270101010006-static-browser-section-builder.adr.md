---
id: adr:modootoday/20270101010006
title: Static browser section builder for md-components v1 landing and doc pages
status: active
created: 2027-01-01T01:02:01Z
updated: 2027-01-01T01:02:01Z
rel:
  governs: [docs/assets/js/tools/section-builder-model.js, docs/assets/js/tools/section-builder.js, docs/assets/css/tools/section-builder.css, docs/guides/tools]
  depends_on: [adr:modootoday/20261231050001]
---

# Static browser section builder (`<section-builder>`)

## Context

Authors building landing, docs, or product pages with `md-components v1` currently hand-author paired `sections:` YAML front matter and matching `## Heading` GFM blocks. `docs/assets/js/tools/` (`4/12` direct files) and `docs/assets/css/tools/` (`1/12` direct files) already host the strict-CSP `<theme-customizer>` tool pattern (`customizer-model.js` + `theme-customizer.js` + `theme-customizer.css`). Reusing that exact architecture delivers an offline, zero-dependency section builder without bloating runtime theme assets.

## Decision

1. **Pure model & serializer (`docs/assets/js/tools/section-builder-model.js`, `<= 150L`):**
   - Supports the **12 canonical `md-components v1` sections**: `hero`, `cards`, `features`, `split`, `steps`, `stats`, `faq`, `cta`, `pricing`, `timeline`, `tabs`, and `callout`.
   - Provides **3 starter presets**: `landing`, `docs`, and `product`.
   - Includes deterministic `slug` sanitizer (lowercase ASCII/hyphen, traversal/control-char rejection) and strict YAML scalar escaper (quoting scalars containing YAML control chars, colons, hashes, leading/trailing spaces, booleans/numbers, or newlines).
   - Implements `#hash` share-link state serialization/parsing backed by a strict field allowlist and capped at `<= 4096` characters (rejecting unknown keys, invalid section types, and oversized payloads).
   - Emits deterministic paired output: `sections:` YAML front matter + matching `## Heading` GFM body with **zero raw HTML** and **zero Liquid** tags.
2. **Custom element UI (`docs/assets/js/tools/section-builder.js`, `<= 150L` & `docs/assets/css/tools/section-builder.css`, `<= 150L`):**
   - Defines `<section-builder>` matching `theme-customizer` architecture (zero inline scripts/styles, zero `innerHTML`/`outerHTML`/`insertAdjacentHTML`, zero `localStorage`, EN/KO/JA labels).
   - Supports preset loading, adding/removing/reordering sections, editing section fields, live structured preview (DOM-only nodes), copy YAML/Markdown, and copy `#hash` share link.
3. **Docs & tests:**
   - EN/KO/JA guide docs: `docs/guides/tools/section-builder{,.ko,.ja}.md`.
   - Unit tests: `test/js/tools/section-builder.test.js` (`<= 300L`) verifying all 12 section types, all 3 presets, slug sanitization, YAML scalar escaping, `#hash` allowlist + `<= 4096` cap, deterministic output, and zero raw HTML/Liquid emission.

## Security & Governance Constraints

- Docs-only tool (0 bytes added to theme runtime bundles).
- Strictly DOM-only rendering, zero `innerHTML`, zero `localStorage`, zero network calls, zero inline `style=`.
- `#hash` parser enforces allowlist + `<= 4096`-char cap before hydrating state.
- All code files `<= 150L`, tests `<= 300L`.

## Verification Plan

- `node --test test/js/tools/section-builder.test.js`
- `BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle exec ruby -Ilib:test test/project/layout_test.rb`

## Status

Draft. Pending Option B implementation and independent verification.
