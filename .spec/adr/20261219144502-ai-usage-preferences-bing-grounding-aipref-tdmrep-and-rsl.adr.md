---
id: adr:modootoday/20261219144502
title: AI usage preferences for Bing grounding, __usage_ai-training, and IETF aipref
status: active
created: 2026-12-19T14:45:00Z
updated: 2026-12-20T00:05:00Z
rel:
  governs: [_includes/modootoday/meta, _layouts, lib/modootoday/check]
  depends_on: [adr:modootoday/20261217004808, adr:modootoday/20261217005009, adr:modootoday/20261219133600, adr:modootoday/20261219133602]
  evidence: [research:modootoday/20261219144500]
---

# AI usage preferences for Bing grounding, __usage_ai-training, and IETF aipref

## Context

In late 2026, AI crawling and usage signaling is consolidating around three non-overlapping static standards beyond individual bot user agents (`adr:modootoday/20261217005009`):

- Bing replaces legacy `NOARCHIVE`/`NOCACHE` AI opt-outs with page-level `<meta name="Bingbot" content="ai-grounding:...">` and `ai-training:disallow` (honored 2027-02-01; legacy tags stop acting as AI opt-outs 2027-03-01).
- Anthropic, OpenAI, Bing, and Google have adopted or scheduled the shared `robots.txt` token `User-agent: __usage_ai-training` (`draft-kelley-aipref-training-preference-signal-01`).
- IETF `aipref` WG (`draft-ietf-aipref-vocab-09`, `draft-ietf-aipref-attach-05`) defines the standards-track `Content-Usage:` header and `robots.txt` line (`train-ai`, `ai-use`, `search` with `y`/`n`).

Competing or older layers—Cloudflare `Content-Signal` (expired individual draft duplicating `aipref` with divergent `yes`/`no` syntax), W3C TDMRep (`/.well-known/tdmrep.json`), and RSL 1.0 (`/license.xml`)—overlap in semantics and widen maintenance surface without clear standards-track priority.

## Decision

Add only the three latest non-overlapping static AI usage preference controls (all opt-in except additive `__usage_ai-training` support in `layout: robots`), validated in `modootoday-check`:

- **Page-level Bing AI meta tags**: add opt-in `modootoday.robots.bing_grounding` (`allow`, `disallow`, `disallowextended`) and `modootoday.robots.bing_training` (`disallow`), overridable per page via front matter `robots.bing_grounding` / `robots.bing_training` (or `false` to suppress). Emit `<meta name="Bingbot" content="...">` through `_includes/modootoday/meta/robots.html`.
- **Shared `robots.txt` training token**: extend `layout: robots` to support `usage_ai_training:` (`true`/`false`), emitting `User-agent: __usage_ai-training` / `Disallow: /` when enabled (and included in `block-training` and `block-all-ai` presets unless `usage_ai_training: false` is set). This supersedes the launch-hold note in `adr:modootoday/20261217005009`.
- **IETF `aipref` WG**: add opt-in `content_usage:` (`train_ai`, `ai_use`, `search` with `y`/`n` -> `Content-Usage: ...`) to `layout: robots`, validated in `modootoday-check`.
- **Dropped from theme core**: omit Cloudflare `Content-Signal`, W3C TDMRep (`modootoday.tdm`, `layout: tdmrep`, `/.well-known/tdmrep.json`), and RSL 1.0 (`license:`, `modootoday.license_url`, `layout: rsl`). Sites that need any of those can place raw lines in the `robots.txt` stub body or ship static files directly.
- Document HTTP response header equivalents (`Content-Usage`) as optional edge-proxy recipes outside raw GitHub Pages.

## Consequences

Site owners express consistent, latest-standard AI training and grounding preferences ahead of the February-March 2027 transition using pure static files on GitHub Pages, with zero duplicate syntax layers to maintain in the theme or checker. Existing sites that do not opt in see unchanged output.
