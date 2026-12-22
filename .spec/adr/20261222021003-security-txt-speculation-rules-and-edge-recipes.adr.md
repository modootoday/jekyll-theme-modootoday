---
id: adr:modootoday/20261222021003
title: Opt-in security.txt and speculation-rules layouts, TDMRep exclusion, and edge recipes
status: active
created: 2026-12-22T02:10:03Z
updated: 2026-12-22T07:15:24Z
rel:
  governs: [_layouts, _layouts/sitemap.html, lib/modootoday/check/layouts, lib/modootoday/check/cli.rb]
  depends_on: [sot:modootoday/technical-standards, adr:modootoday/20261217005009, adr:modootoday/20261219144502, adr:modootoday/20261221163515]
---

# Opt-in security.txt and speculation-rules layouts, TDMRep exclusion, and edge recipes

## Context

Static sites hosted on GitHub Pages increasingly need RFC 9116 vulnerability-disclosure metadata (`/.well-known/security.txt`) and WICG Speculation Rules JSON delivered without inline `<script>` tags so strict CSP (`script-src 'self'`) stays intact. At the same time, directory file caps mean `lib/modootoday/check/layouts/` and `lib/modootoday/check/build/` are already at 12 files each, and `adr:modootoday/20261219144502` already explicitly excluded W3C TDMRep (`/.well-known/tdmrep.json`) from theme core.

`security.txt` is already listed in `ALLOWED_WK` inside `lib/modootoday/check/build/marketplace/paths.rb`.

## Decision

1. **Opt-in `layout: security-txt` (RFC 9116)**:
   - Stub page at `.well-known/security.txt`, Liquid-only for dual-stack compatibility (`github-pages` and Jekyll 4), stripping CR/LF characters on emitted values (matching `_layouts/robots.html`).
   - Required front matter: `contact:` (string or list of `https://` or `mailto:` URIs) and `expires:` (ISO 8601 timestamp).
   - Optional fields: `encryption:`, `acknowledgments:`, `preferred_languages:`, `canonical:`, `policy:`, `hiring:`, `csaf:`.
   - Use placeholder `https://example.com/security-contact` examples in defaults, tests, and docs (zero real email addresses).
2. **Opt-in `layout: speculation-rules` (WICG Speculation Rules)**:
   - Liquid-only JSON stub (`application/speculationrules+json`), never an inline `<script type="speculationrules">` tag, preserving strict CSP Level 3.
   - Front matter options: `mode:` (`prefetch` or `prerender`, default `prefetch`), `eagerness:` (`conservative`, `moderate`, or `eager`, default `conservative`), and `exclude:` (same-origin `href_matches` exclusion patterns).
   - Document serving `Speculation-Rules: "/speculation-rules.json"` as an optional edge HTTP response header recipe.
3. **Checker placement and sitemap exclusion**:
   - Create subdirectory `lib/modootoday/check/layouts/well_known/` containing `security_txt.rb` and `speculation_rules.rb` (keeping `check/layouts/` and `check/build/` within the 12-file directory cap), wired through `Layouts` and `CLI::RULES`.
   - Validate `include: [.well-known]`, warn on non-empty `baseurl` for origin-root well-known files, validate RFC 9116 `expires` (warn when expired or more than 366 days out), and validate Speculation Rules JSON syntax plus same-origin `href_matches` patterns.
   - Add both layouts to `_sm_skip` in `_layouts/sitemap.html`.
4. **W3C TDMRep (`/.well-known/tdmrep.json`) stays out of theme core**:
   - Reaffirm `adr:modootoday/20261219144502`. Do not add `layout: tdmrep`, `modootoday.tdm`, or `tdmrep.json` to `ALLOWED_WK`.
5. **Edge `Accept: text/markdown` and RFC 8288 `Link` header recipe (docs-only)**:
   - Add documentation showing reverse-proxy/edge configuration that negotiates `Accept: text/markdown` to serve `/<page>/index.md` twins with `Vary: Accept` and emits RFC 8288 `Link` headers (`rel="alternate"`, `rel="describedby"`, and `Speculation-Rules`).
6. **Standards registry closeout**: register `rfc-9116` (`status: active`) and `speculation-rules` (`status: experimental`) in `lib/modootoday/schema/standards.yml` and `sot:modootoday/technical-standards` when Stage 2 lands.

## Consequences

Adds standards-compliant security disclosure and CSP-safe prefetch/prerender rules with zero Ruby plugin requirements and zero changes to `md-components v1` or TDMRep scope.
