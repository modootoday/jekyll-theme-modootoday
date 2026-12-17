---
id: adr:modootoday/20261217005305
title: "modootoday-stubs --last-modified stamps last_modified_at from git for the sitemap, JSON-LD and the visible date"
status: active
created: 2026-12-17T00:53:05Z
updated: 2026-12-17T20:03:49Z
rel:
  governs: [lib/modootoday/stubs]
---

# modootoday-stubs --last-modified stamps last_modified_at from git for the sitemap, JSON-LD and the visible date

## Context

Docs and help pages had no `dateModified`, no visible "Last updated" and no sitemap `lastmod` (audit E7): the theme reads only front matter `last_modified_at`, and few pages set it. Google uses `lastmod` when it is "consistently and verifiably accurate", and Bing asks for "the true last modification time of the page content" (research 20261216220134, sections 3.1 and 3.3). The classic GitHub Pages build runs no custom plugin and no git, so the date has to be in the source when Pages builds it.

## Decision

- `modootoday-stubs SRC --last-modified` writes `last_modified_at:` into the front matter of every page with front matter, every post and every document of a collection with `output: true`. The value is the ISO 8601 author date of the newest commit that changed the file in any line other than `last_modified_at:`, so the commit that carries a stamp does not move it, and a rebase keeps it.
- The line is replaced in place or added before the closing `---`; nothing else in the file changes. Front matter is read as Jekyll reads it (after a byte order mark, blanks after a fence, a `...` closer). Files git does not track, record pages, redirects (`layout: redirect` in front matter or from `defaults`: they have no content of their own to date; a redirect loses a stamp it had), PWA stubs and `last_modified_at: false` are left alone. The dates come from one `git log` of the whole repository with rename and copy detection, giving the dates `git log --follow` gives: a file renamed or copied without a content edit, whose older history sits at another path, and a file the log never names get their own log that follows renames. Git output and pages are read as UTF-8 whatever the locale.
- It follows the stub writer's modes: preview by default, `--write`, and `--check` (exit 1 when a stamp is missing or stale). It refuses to run outside a git repository or in a shallow clone, where every file would get the same date.
- The theme reads the value where it already did (the visible "Last updated" in the page meta row, the byline, `article:modified_time`, the article node's `dateModified`, the feed's `updated`), and now also in the page node's `dateModified`. `jekyll-sitemap` writes it as `lastmod`. Nothing new is shown on a page that did not show a date before.

## Consequences

- A site gets accurate freshness signals on GitHub Pages by running one command after a commit, or in CI with full history.
- Stamps are committed data: a stamp commit is a small, separate diff, and `--check` in CI catches a forgotten one.
- The theme's own docs site runs it as a generator: `bundle exec rake fix` writes the stamps (after committing, then amend, as for the CHANGELOG), and `modootoday-stubs docs --last-modified --check` runs in the pre-push hook and in the CI docs job, whose checkout fetches the full history (`fetch-depth: 0`). A pull request that changes a docs page without its stamp fails there.
- A typo-only edit moves the date too. A page leaves stamping with `last_modified_at: false`, which also hides its date; a hand-written date is replaced on the next run.
