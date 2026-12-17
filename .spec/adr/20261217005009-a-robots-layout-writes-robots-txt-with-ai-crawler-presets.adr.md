---
id: adr:modootoday/20261217005009
title: "A robots layout writes robots.txt with AI crawler presets, effective only at a host root"
status: active
created: 2026-12-17T00:50:09Z
updated: 2026-12-17T00:50:09Z
rel:
  governs: [_layouts]
---

# A robots layout writes robots.txt with AI crawler presets, effective only at a host root

## Context

`https://modootoday.github.io/robots.txt` was a 404, and no site made with the theme could state a crawler policy or a `Sitemap:` line without writing robots.txt by hand (audit E4). robots.txt "must be located at the root of the site host"; a file under a project path is ignored (research 20261216220134, sections 3.6 and 3.8). AI operators publish separate user agents for training, for search or answers, and for fetches a user starts: OpenAI `GPTBot`, `OAI-SearchBot`, `ChatGPT-User`; Anthropic `ClaudeBot`, `Claude-SearchBot`, `Claude-User`; Perplexity `PerplexityBot`, `Perplexity-User`; Google's `Google-Extended` token; Apple's `Applebot-Extended`; Common Crawl's `CCBot`.

## Decision

- `_layouts/robots.html` renders a stub `robots.txt` (front matter only, `layout: robots`). `ai:` picks a preset: `allow-all` (the default) names no AI agent; `block-training` disallows `GPTBot`, `ClaudeBot`, `Google-Extended`, `Applebot-Extended`, `CCBot`, `meta-externalagent` (Meta: "training foundation AI models"), `Amazonbot` (Amazon: "may be used to train Amazon AI models") and `Bytespider` (ByteDance publishes no crawler page; third-party trackers report training use); `block-all-ai` is a superset that also disallows `OAI-SearchBot`, `ChatGPT-User`, `Claude-SearchBot`, `Claude-User`, `PerplexityBot`, `Perplexity-User`, `meta-externalfetcher`, `Amzn-SearchBot` and `Amzn-User`. `cohere-training-data-crawler` is left out: Cohere's crawler page says it uses no crawler for training. User-initiated fetchers may not follow robots.txt, which the docs say. Neither blocks Googlebot or Applebot, so search indexing is unchanged.
- `disallow:` lists paths every crawler skips (else `Allow: /`). `sitemaps:` lists sitemap paths or URLs; it defaults to `/sitemap.xml` when `jekyll-sitemap` is a plugin, `false` prints none, and a path needs `url:`, and the checker warns when `jekyll-sitemap` is on or a path is listed while `url:` is empty. The stub body is appended as written.
- Google's planned `__usage_ai-training` token is not in a preset until it launches; a site adds it in the body.
- `modootoday-check` checks the stub's values and warns when `baseurl` is set, because crawlers never read robots.txt under a project path. The docs give the routes that work: a custom domain, or an `<owner>.github.io` site whose root robots.txt lists each project's sitemap, plus direct submission in Search Console and Bing Webmaster Tools.

## Consequences

- A user or organization site, or one on a custom domain, states its AI policy in one front matter line.
- The preset lists follow the operators' pages; a new or renamed agent changes this record and the layout together.
- `jekyll-sitemap` stops writing its own robots.txt once the stub exists, and the stub carries the same `Sitemap:` line.
