---
id: adr:modootoday/20261130030201
title: "Agent outputs rewrite relative directory links, serialize chart data as Markdown tables, and support nav-grouped llms.txt"
status: active
created: 2026-11-30T03:02:01Z
updated: 2026-11-30T03:05:07Z
rel:
  governs:
    - _layouts/llms.html
    - _layouts/llms-full.html
    - _includes/modootoday/links/markdown.html
    - _includes/modootoday/markdown/raw-body.html
    - _includes/modootoday/chart/markdown.html
    - lib/modootoday/check/config/keys/pages/llms.rb
    - lib/modootoday/check/build/stubs/twins.rb
  depends_on:
    - adr:modootoday/20261029201116
    - adr:modootoday/20261114115001
---

# Agent outputs rewrite relative directory links, serialize chart data as Markdown tables, and support nav-grouped llms.txt

## Context

Markdown twins, `/llms.txt`, and `/llms-full.txt` ([[adr:modootoday/20261029201116]]) let AI agents read a site without scraping HTML. Three gaps remained for consumer sites running on classic GitHub Pages (`github-pages` 232 / Jekyll 3.10) and Jekyll 4:

1. **Relative directory links broke in twins and `llms-full.txt`.** `_includes/modootoday/links/markdown.html` ([[adr:modootoday/20261114115001]]) rewrote relative source-file links (`upgrade.md`) but skipped directory-style relative URLs ending in `/` (`../limits/`, `install/`). Sites using pretty-URL relative links in Markdown ended up with broken relative paths inside `/llms-full.txt` and nested twins.
2. **Chart data files disappeared from twins and `llms-full.txt`.** A `c: chart` section backed by `_data/charts/<name>.yml` renders an HTML `<table>` fallback in HTML pages, but `markdown/raw-body.html` only serialized `packages:` front matter on `reference` pages. Every dataset stored in `_data/charts/` was absent from the Markdown twin and `/llms-full.txt`.
3. **Flat alphabetical `llms.txt` and `llms-full.txt` ignored site navigation and `llmstxt.org`'s `## Optional` section.** `_layouts/llms.html` always listed every page alphabetically under a single `## Docs` heading, and `_layouts/llms-full.html` concatenated page bodies alphabetically without a document heading or page source delimiter.

Separately, three defects surfaced in production sites: `_layouts/llms.html` emitted `.../index.md` URLs without verifying twin existence in `mt_page_urls` (producing silent 404 links when twin stubs were absent), `modootoday-check --twins` did not verify link targets inside `llms.txt`, and `_includes/modootoday/search.json` indexed `error` and `redirect` pages when they carried a `title:`.

## Decision

Keep all behavior Liquid-only (zero custom plugins, zero CSS/JS changes, strict CSP intact) and backward-compatible by default:

1. **Safe twin fallback and link checking in `llms.txt`.** `_layouts/llms.html` checks `mt_static_paths` and `mt_page_urls` before emitting a Markdown twin URL; when a page has no twin in the build, it falls back to the page's canonical HTML URL (`_p.url`). `modootoday-check --twins` checks that every same-site link target inside built `llms.txt` resolves to a file in the built site (`TwinLinks.reaches?`).
2. **Search index exclusion of non-content layouts.** `_includes/modootoday/search.json` skips pages whose `layout` is `error`, `redirect`, `twin`, `llms`, `llms-full`, or `feed`, regardless of whether they set `search: false`.
3. **Document header and page delimiters in `llms-full.txt`.** `_layouts/llms-full.html` starts with `# <title>` (and `> <description>` when non-empty, matching `_layouts/llms.html`) and separates each concatenated page with `---` and `Source: <url>` while preserving each page body intact for `modootoday-check --twins`.
4. **Directory-style relative link rewriting in twins and `llms-full.txt`.** `_includes/modootoday/links/markdown.html` accepts `url=include.page.url` and resolves relative directory links ending in `/` against the source page's URL. When the resolved URL matches a page in `mt_page_urls`, it rewrites the target to that page's twin URL (if present) or canonical page URL, keeping fragments intact. Unmatched directory links stay untouched.
5. **Automatic Markdown table serialization for `_data/charts/` sections.** `_includes/modootoday/chart/markdown.html` inspects `include.page.sections` for `{c: chart, data: <name>}` entries whose dataset exists in `site.data.charts[<name>]` and renders each dataset as a GFM Markdown table appended after the page body in `markdown/raw-body.html` (both twins and `llms-full.txt`). `modootoday-check --twins` recognizes appended chart data tables just like `packages:` tables and verifies the body remains intact and every chart dataset is serialized.
6. **Opt-in `modootoday.llms` configuration (`group_by: nav` and `optional:`).** Register `modootoday.llms` in `lib/modootoday/check/config/keys/pages/llms.rb` accepting `true`, `false`, or `{group_by: nav | false, optional: [{title, url, description?, lang?}]}`.
   - Default (unset): `_layouts/llms.html` emits one flat `## Docs` section sorted by URL, and `_layouts/llms-full.txt` stays sorted by URL (100% backward compatible).
   - `group_by: nav`: `llms-pages.html` orders pages following the active navigation file (`_includes/modootoday/site/nav.html`, walking top-level items and up to two nested `items:` levels, then remaining pages sorted by URL). `_layouts/llms.html` groups links under `## <Nav Group>` headings (with standalone top-level nav pages under `## Docs` and ungrouped pages under `## Other`), and `_layouts/llms-full.html` concatenates pages in the same navigation reading order.
   - `optional:`: `_layouts/llms.html` emits an `## Optional` section per [llmstxt.org](https://llmstxt.org) with the declared site-relative or absolute links.

## Consequences

- Sites that omit twin stubs or mix `twin: false` pages no longer publish broken 404 links in `/llms.txt`; `modootoday-check --twins` catches any broken same-site link in `/llms.txt`.
- `/search.json` no longer surfaces 404 or redirect pages without requiring manual `search: false` on every system page.
- Relative directory links (`../limits/`, `install/`) and `_data/charts/*.yml` tables survive cleanly in Markdown twins and `/llms-full.txt` across both `github-pages` 232 (Jekyll 3.10) and Jekyll 4.
- Sites opting into `modootoday.llms: {group_by: nav, optional: [...]}` get structured, navigation-ordered `/llms.txt` and `/llms-full.txt` files with zero custom plugins and zero CSS/JS byte-budget impact.
