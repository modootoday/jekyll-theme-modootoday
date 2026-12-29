---
id: adr:modootoday/20261229104502
title: AI menu expansion (Gemini, Grok) and opt-in zero-tracking doc feedback bar
status: draft
created: 2026-12-29T10:45:00Z
updated: 2026-12-29T10:45:00Z
rel:
  governs: [_includes/modootoday/doc, _includes/modootoday/pages, src/components/doc/page-actions, _layouts, _sass/modootoday, i18n, lib/modootoday/check/config, schemas]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions]
---

# Decision

Extend the page-actions AI handoff menu with `gemini` and `grok` targets and add an opt-in, zero-JS, zero-tracking documentation feedback bar (`modootoday.doc_feedback`).

## Changes

1. **`page_actions.open_in` (`gemini`, `grok`):**
   - Allow `gemini` (`https://www.google.com/search?udm=50&q=...`) and `grok` (`https://grok.com/?q=...`) alongside `claude`, `chatgpt`, and `perplexity` in `switches.rb`, `schemas/config.schema.json`, and `page-actions.html`.
2. **Opt-in `modootoday.doc_feedback`:**
   - Default `false` (zero output change on existing sites). Accepts `false`, `true` (warns if neither `repo` nor `url` is set), or `{repo: "owner/repo", labels: [...], url: "https://..."}` with strict `owner/repo` regex, HTTPS URL without userinfo/control chars, and per-page `doc_feedback: false` override.
   - Render `_includes/modootoday/pages/doc-feedback.html` (avoiding `_includes/modootoday/doc/` 12-file cap) before `page-meta.html` in `_layouts/doc.html` using plain static links (`rel="noopener noreferrer" target="_blank"`, zero scripts, zero analytics cookies, hidden in print).
   - Style `.mt-feedback` inside `_sass/modootoday/layout/_page-meta.scss` or `_sass/modootoday/chrome/_doc-nav.scss` with WCAG 2.2 SC 2.5.8 target sizing (`min-block-size: 2rem`), `@include mt-focus-ring;`, and `forced-colors` safety.
   - Add `page_actions.open_gemini`, `page_actions.open_grok`, `feedback.prompt`, `feedback.yes`, and `feedback.no` across all 30 locale files in `i18n/*.yml`, `_includes/modootoday/i18n.html`, and `_includes/modootoday/t.html` (source `src/components/doc/page-actions/template.html` projected via `components-build --write`).

## Consequences

- Matches modern developer docs AI handoff options while maintaining strict CSP and zero tracking.
- Provides actionable reader feedback links for GitHub Pages sites with no backend.
