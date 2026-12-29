---
id: adr:modootoday/20261229011504
title: RFC 9842 Compression Dictionary headers, A2A v1.0 RFC 8785 JCS verifier, and IDE schema CLI
status: active
created: 2026-12-29T01:15:00Z
updated: 2026-12-29T01:25:00Z
rel:
  governs: [script/edge, lib/modootoday/check/layouts/well_known, lib/modootoday/stubs, lib/modootoday/schema/standards.yml, .spec/sot/technical-standards.sot.md, test/check/v216, test/js/edge]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261228194504, sot:modootoday/technical-standards]
---

# Decision

Adopt RFC 9842 Compression Dictionary Transport at the edge, add deterministic offline RFC 8785 JCS/JWS validation for A2A v1.0 Agent Cards, and ship a non-destructive VS Code schema mapping generator (`modootoday-stubs --ide`).

## Changes

1. **RFC 9842 `Use-As-Dictionary` (`script/edge/dictionary.mjs`, `script/edge/headers.mjs` & adapters):**
   - Accept opt-in `useAsDictionary` string or `{ match, id, ttl, type }` object, serialize compliant Structured Field values (`match="/..."`), reject control chars, non-Latin-1, `//`, `\`, and `..` traversal in `match`.
   - Pass through Cloudflare Workers, Deno, and Vercel adapters with zero change when unset.
2. **A2A v1.0 RFC 8785 JCS/JWS verifier (`agent_card_jcs.rb`):**
   - Implement deterministic RFC 8785 JSON Canonicalization (lexicographic UTF-16 code-unit key sort, compact JSON serialization) and strict JWS validation on `signatures[]` entries in `agent_card.rb`.
   - Decode `protected` base64url headers, allow only asymmetric algorithms (`EdDSA`, `ES256`, `ES384`, `RS256`, `PS256`), hard-reject `"none"` / `"HS*"` and private-key material.
3. **IDE schema CLI (`modootoday-stubs SRC --ide`):**
   - Non-destructively create/update `.vscode/settings.json` (`yaml.schemas`) mapping `_config.yml` and starter front matter files to the theme's `schemas/*.schema.json` (preserving unrelated user settings, supporting `--write` / `--check`, symlink-safe).
4. **Standards sync:** Register `rfc-9842` and `rfc-8785` (`status: active`) in `lib/modootoday/schema/standards.yml` and `sot:modootoday/technical-standards`.

## Consequences

- Enables 50-90% repeat-visit edge transfer reductions via RFC 9842 without touching Classic GitHub Pages static output.
- Catches broken/insecure A2A v1.0 JWS headers offline and brings IDE autocomplete/validation closer to Zensical Studio.
