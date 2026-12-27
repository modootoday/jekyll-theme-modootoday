---
id: adr:modootoday/20261227073002
title: Universal AEO summary and sources rendering across all content layouts
status: active
created: 2026-12-27T07:30:00Z
updated: 2026-12-27T07:50:00Z
rel:
  governs: [_includes/modootoday/detail/page.html, _layouts/directory.html, _layouts/reference.html, _layouts/course.html, _layouts/book.html, _layouts/changelog.html, _layouts/glossary.html, _layouts/roadmap.html, _layouts/feature.html, _layouts/download.html, _layouts/pricing.html, _layouts/legal.html, lib/modootoday/check/layouts/answer.rb]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261217053059]
---

# Universal AEO `summary:` and `sources:` rendering across all content layouts

## Context

`adr:modootoday/20261217053059` introduced answer-first `summary:` and `sources:` front matter blocks (`doc/summary.html` and `doc/sources.html`), but only layouts inheriting from `doc` (`doc`, `page`, `post`, `archive`, `news-article`) rendered them. Setting `summary:` or `sources:` on `reference`, `feature`, `case-study`, `course`, `book`, `event`, `episode`, `legal`, `download`, `pricing`, `directory`, or `integrations` silently omitted the blocks and produced a warning in `lib/modootoday/check/layouts/answer.rb`.

## Decision

1. Reuse the canonical includes `_includes/modootoday/doc/summary.html` and `_includes/modootoday/doc/sources.html` (keeping `mt_mark_summary` and `mt_mark_sources` as the single markers for CSS triggering and JSON-LD extraction).
2. Render `summary.html` right below the page header and `sources.html` before the closing `</article>` (or before detail CTA when present) across:
   - `_includes/modootoday/detail/page.html` (covers `detail`, `project`, `case-study`, `job`, `event`, `episode`, `record`, and directory self-details)
   - `_layouts/directory.html` (list view branch, outside `mt_self_detail`)
   - `_layouts/reference.html`, `_layouts/course.html`, `_layouts/book.html`, `_layouts/changelog.html`, `_layouts/glossary.html`, `_layouts/roadmap.html`
   - `_layouts/feature.html`, `_layouts/download.html`, `_layouts/pricing.html`
   - `_layouts/legal.html`
3. Guard against duplicate emission when body content already contains `mt_mark_summary` or `mt_mark_sources`.
4. Update `Modootoday::Check::Answer.printed?` in `lib/modootoday/check/layouts/answer.rb` to treat every layout reaching the supported content layout set (directly or via inheritance) as `true`, and update the warning message for unsupported layouts.

## Consequences

- Authors can set `summary:` and `sources:` consistently on any content layout with automatic rendering, `answer.css` loading, and JSON-LD Answer-First extraction.
- Pages without `summary:` or `sources:` render byte-identically to `v2.12.0`.
