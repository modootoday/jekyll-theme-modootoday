---
moved_from: [recipes/marketing/index.md, recipes/company/index.md, recipes/docs/index.md, recipes/personal/index.md, recipes/community/index.md, recipes/system/index.md]
nav_order: 30
title: Site types
description: Which layouts make a product, company, documentation, blog or news, personal or community site, and the system pages every site needs.
last_modified_at: 2026-12-23T07:59:14+00:00
---
# Site types

Each section names the layouts one kind of site is built from and how they fit together. The layout group it links documents every front matter key and has a live demo of each layout. To start from a working site instead, copy one of the fourteen [starter sites](../guides/install.md#starter-sites): each puts one of these kinds together and has its own live demo.

## Product site

Make `/` a `feature` page whose `actions:` link to `/pricing/` and `/download/`. Keep one `pricing` page with every plan, set `version` and `date` on `download` from your release, and link a `brand` page from the footer. All four share `modootoday-marketing.css`, so a visitor loads it once.

Layouts: `feature`, `pricing`, `download`, `brand`, in [Marketing pages](../layouts/marketing/index.md).

## Company pages

Use `team` for people, `jobs` with one `job` page per opening, `contact` for ways to reach you, and `legal` for terms and privacy with an `effective` date. Set the site `publisher` once; every page then names the same Organization in its structured data.

Layouts: `team` and `jobs` in [Directory layouts](../layouts/directory/index.md), `job` in [Detail pages](../layouts/detail/index.md), `contact` in [Marketing pages](../layouts/marketing/index.md), `legal` in [Documents](../layouts/documents/index.md).

## Documentation site

Make the docs home a `hub` with one card per section. Generate `reference` members from your CLI or API, append each release to the `changelog`, and keep shared words in one `glossary` so guides can link to `/glossary/#term`. These pages load `modootoday-docs-extra.css`; guide pages stay on the core sheet.

Layouts: `hub`, `reference`, `changelog`, `glossary`, in [Docs extras](../layouts/docs-extra/index.md).

## Blog or news site

Make the home a `blog` page, write posts in `_posts` with an `author:` from `_data/authors.yml`, and add an `archive` page and a `feed.xml` with `layout: feed` so readers can subscribe. A newsroom uses `news` as its front page and `news-article` for each story; a podcast adds `episode` pages and a `podcast-feed`. The blog, newsroom and podcast starters show each one running.

Layouts: `blog`, `post`, `archive`, `author`, `feed`, `news`, `news-article`, in [Blog and news](../layouts/blog-news/index.md); `episode` in [Detail pages](../layouts/detail/index.md).

## Personal site

Put a `links` page at `/`, a `resume` at `/cv/` and `portfolio` with `project` pages for your work. Use the same `display_name` on the link page and the resume so both ProfilePages describe one Person; print the resume from the browser to get a clean PDF.

Layouts: `links` in [Marketing pages](../layouts/marketing/index.md), `resume` in [Documents](../layouts/documents/index.md), `portfolio` in [Directory layouts](../layouts/directory/index.md), `project` in [Detail pages](../layouts/detail/index.md).

## Community site

List meetups with `events` and one `event` page each, share plans on a `roadmap` with `now`, `next` and `later`, and thank backers on `sponsors`. Link the roadmap items to issues so readers can follow the work.

Layouts: `events` and `sponsors` in [Directory layouts](../layouts/directory/index.md), `event` in [Detail pages](../layouts/detail/index.md), `roadmap` in [Docs extras](../layouts/docs-extra/index.md).

## System pages

Add `404.md` with `layout: error`, use `redirect` for pages that moved, and give search its own page with `layout: search`. These pages use the small `pages` optional stylesheet; set `sitemap: false` on error pages so they stay out of the sitemap. Error pages have no Markdown twin and stay out of `llms.txt`, so `modootoday-check --twins` passes without a stub for them.

Layouts: `error`, `redirect`, `search`, in [Page shells](../layouts/shells.md).
