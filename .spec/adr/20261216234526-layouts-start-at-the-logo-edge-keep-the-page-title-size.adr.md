---
id: adr:modootoday/20261216234526
title: "Layouts start at the logo edge, keep the page title size without a real hero and mark the nav section"
status: active
created: 2026-12-16T23:45:26Z
updated: 2026-12-16T23:45:26Z
rel:
  governs: [_layouts]
---

# Layouts start at the logo edge, keep the page title size without a real hero and mark the nav section

## Context

The audit after 1.12.0 (L1 to L18) found the content column moving between pages of one starter: the doc shell
centred its measure when a page had no TOC (adr:modootoday/20261103205956), legal pages and the resume were centred
narrow columns (adr:modootoday/20261104174902), while the marketing, directory, detail and docs-extra layouts start
text at the container edge. It also found a hero-sized title on pages whose hero is only a title, a footer under
chrome-less pages that have no header, archive pages carrying doc-only extras, a page-actions float that squeezed the
first paragraph or wrapped the title, and no current item in the header nav on post and detail pages.

## Decision

- Every layout starts its text column at the container's start edge, under the header logo. The doc shell keeps the
  measure without `margin-inline: auto`; legal pages and the resume keep the narrow width without centring. The link
  page (`links`) and the home hero stay centred by design.
- The part before the first `##` gets the hero title size only when it has a lead paragraph, an action row or
  `hero:` settings. Otherwise `section.mt-hero` also has `.mt-hero-plain` and its `h1` keeps the page `h1` size.
- `layout.mt_chrome: false` or `chrome: false` drops the footer with the header (and the footer sheet).
- The archive layout sets `mt_doc_extras: false`: no page actions, contents list or previous/next links. Front matter
  `toc:`, `page_actions:` or `pagination: true` brings one back.
- The breadcrumb and the page-actions menu share one row, `div.mt-doc-bar`, above the article; the menu no longer floats.
- The header nav marks the item of the current page with `aria-current="page"` and the item whose site path (ending
  in `/`, not the home or a language home) starts the page URL with `aria-current="true"`, drawn the same way; a group
  whose item matches is marked as before.

## Consequences

Doc pages without a TOC, legal pages and resumes move from the centre to the start edge on wide screens. Pages whose
hero is only a title get the smaller page title and a shorter gap before the first section. Sites that relied on
the footer of a `minimal` or `links` page add the links to the page body. The marketing sheet cap rises to 1920
bytes gzip for the stacked download rows.
