---
id: adr:modootoday/20261219144502
title: AI usage preferences for Bing grounding, __usage_ai-training, aipref, Content-Signal, TDMRep, and RSL
status: draft
created: 2026-12-19T14:45:00Z
updated: 2026-12-19T14:45:00Z
rel:
  governs: [_includes/modootoday/meta, _layouts, lib/modootoday/check]
  depends_on: [adr:modootoday/20261217004808, adr:modootoday/20261217005009, adr:modootoday/20261219133600, adr:modootoday/20261219133602]
  evidence: [research:modootoday/20261219144500]
---

# AI usage preferences for Bing grounding, __usage_ai-training, aipref, Content-Signal, TDMRep, and RSL

## Context

In late 2026, AI crawling and usage signaling is transitioning beyond individual bot user agents (`adr:modootoday/20261217005009`):

- Bing replaces legacy `NOARCHIVE`/`NOCACHE` AI opt-outs with page-level `<meta name="Bingbot" content="ai-grounding:...">` and `ai-training:disallow` (honored 2027-02-01; legacy tags stop acting as AI opt-outs 2027-03-01).
- Anthropic, OpenAI, Bing, and Google have adopted or scheduled the shared `robots.txt` token `User-agent: __usage_ai-training` (`draft-kelley-aipref-training-preference-signal-01`).
- IETF `aipref` WG (`draft-ietf-aipref-vocab-09`, `draft-ietf-aipref-attach-05`) defines `Content-Usage:` (`train-ai`, `ai-use`, `search` with `y`/`n`), while Cloudflare defines `Content-Signal:` (`search`, `ai-input`, `ai-train` with `yes`/`no`). Their tokens and boolean syntax differ.
- W3C TDMRep (`/.well-known/tdmrep.json`, `<meta name="tdm-reservation">`) and RSL 1.0 (`License:` in `robots.txt`, `/license.xml`, `<link rel="license">`) address EU TDM reservation and machine-readable licensing.

All of these declarative signals work on raw static GitHub Pages via HTML `<head>`, `/robots.txt`, and static files without plugins or custom HTTP headers.

## Decision

Add static AI usage preference controls as opt-in extensions (with additive `__usage_ai-training` support in `layout: robots`), validated in `modootoday-check`:

- **Page-level Bing AI meta tags**: add opt-in `modootoday.robots.bing_grounding` (`allow`, `disallow`, `disallowextended`) and `modootoday.robots.bing_training` (`disallow`), overridable per page via front matter `robots.bing_grounding` / `robots.bing_training` (or `false` to suppress). Emit `<meta name="Bingbot" content="...">` through `_includes/modootoday/meta/robots.html`.
- **Shared `robots.txt` training token**: extend `layout: robots` to support `usage_ai_training:` (`true`/`false`), emitting `User-agent: __usage_ai-training` / `Disallow: /` when enabled (and included in `block-training` and `block-all-ai` presets unless `usage_ai_training: false` is set). This supersedes the launch-hold note in `adr:modootoday/20261217005009`.
- **IETF `aipref` and Cloudflare `Content-Signal`**: add opt-in `content_usage:` (`train_ai`, `ai_use`, `search` with `y`/`n` -> `Content-Usage: ...`) and opt-in `content_signal:` (`search`, `ai_input`, `ai_train` with `yes`/`no` -> `Content-Signal: ...`) to `layout: robots`. Validate allowed keys and values in `modootoday-check`, and warn if both maps are set with conflicting semantics (noting `y`/`n` vs `yes`/`no` and `ai-use` vs `ai-input`).
- **W3C TDMRep and RSL 1.0**:
  - Add opt-in `modootoday.tdm` (`reservation: 0|1`, optional `policy:` URL) emitting `<meta name="tdm-reservation">` and `<meta name="tdm-policy">`, plus opt-in `layout: tdmrep` stub (`/.well-known/tdmrep.json`, noting Jekyll `include: [.well-known]` is required).
  - Add opt-in `license:` in `layout: robots` (`License: <absolute-url>`), opt-in `modootoday.license_url` emitting `<link rel="license" href="...">`, and opt-in `layout: rsl` stub (`/license.xml`) for RSL 1.0.
- Document HTTP response header equivalents (`Content-Usage`, `Content-Signal`, `tdm-reservation`, `Link:`) as optional edge-proxy recipes outside raw GitHub Pages.

## Consequences

Site owners can express consistent, standards-aligned AI training, grounding, TDM, and licensing preferences ahead of the February-March 2027 transition using pure static files on GitHub Pages. Existing sites that do not opt in see unchanged output (except `block-training` / `block-all-ai` sites opting into or carrying `__usage_ai-training`, which safely legacy parsers ignore).
