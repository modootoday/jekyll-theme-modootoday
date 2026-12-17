---
id: adr:modootoday/20261217053444
title: An indexnow layout writes the IndexNow key file; the ping is a documented Actions step
status: active
created: 2026-12-17T05:34:44Z
updated: 2026-12-17T05:34:44Z
rel:
  governs: [_layouts]
---

# An indexnow layout writes the IndexNow key file; the ping is a documented Actions step

## Context

IndexNow (https://www.indexnow.org/documentation) lets a site notify participating search engines (Bing, Yandex, Seznam, Naver and others; not Google) of added, changed or removed URLs; one ping is shared by all of them. A ping names a key, and the engines verify it by fetching a UTF-8 text file holding the key, at the host root or at a `keyLocation` on the same host, which then limits the URLs to that path. A key has 8 to 128 characters: `a-z`, `A-Z`, `0-9` and `-`. Bing's July 2025 guidance pairs IndexNow with accurate sitemap `lastmod` for freshness (research 20261216220134, section 3.3, item 18). GitHub Pages builds run no custom code after deploy, so the theme can write the key file but cannot ping.

## Decision

- `_layouts/indexnow.html` prints the key of a stub `<key>.txt` (front matter `layout: indexnow`, no body): the key is the file name without `.txt`, so the file name and its contents cannot differ.
- `modootoday-check` reports a file name that is not a valid key or a stub with a body, and warns when the file is in a folder, when there is more than one, and when `baseurl` is set; in those cases engines find the file only through `keyLocation`.
- The ping is a documented GitHub Actions job after the deploy job, in the Configuration guide: the Markdown files changed by every commit of the push (the event's `before`, read from `$GITHUB_EVENT_PATH` so the docs page holds no `${{ }}` that Liquid would render, to `HEAD`, the last commit alone on a first or forced push) mapped to URLs, posted as JSON to `https://api.indexnow.org/indexnow`. The repository holds no secret: the key is public by design, since the engines read it from the site. The key file proves only that whoever controls the host authorized the key, not who sends a ping; engines still crawl every URL they are sent.

## Consequences

- A site on a custom domain or a user site gets IndexNow with one empty file and, if it deploys with Actions, one job.
- The documented job takes a page's `permalink:` front matter (translations such as `start.ko.md` set one), else its path with `permalink: pretty`; permalinks with `:` placeholders, files under `_` folders and posts are left out. A rename sends the old URL as well, YAML comments and quotes around a permalink are dropped and an existing `%XX` escape is kept while a bare `%` becomes `%25`, and front matter with CRLF line ends is read too. A permalink set only by the site's `permalink:` or by `defaults:` is not read; the docs say so and name the line to change. It was run against a scratch repository with a multi-commit push, translations, index pages, a non-ASCII path and a push with no page.
- Google is not reached by IndexNow; sitemaps stay the way to it.
