---
nav_order: 10
title: Edge headers and AIPREF
description: Configure HTTP Content-Usage headers at your CDN or reverse proxy to mirror layout robots AIPREF preferences on static GitHub Pages sites.
last_modified_at: 2026-12-23T22:27:27+00:00
---
# Edge headers and AIPREF

Raw GitHub Pages serves static files without configurable response headers. When your site sits behind a CDN or reverse proxy, mirror your `layout: robots` preferences (`adr:modootoday/20261219144502`) as HTTP `Content-Usage` headers (IETF AIPREF draft).

## 1. Keep static `robots.txt` authoritative

Configure `layout: robots` in `robots.txt` so crawlers without HTTP header parsing still receive your usage preference:

```yaml
---
layout: robots
permalink: /robots.txt
usage_ai_training: "n"
content_usage: "train-ai=n, ai-use=n, search=y"
---
```

## 2. Mirror `Content-Usage` at the edge

Emit the same preference string on HTML and Markdown twin responses:

```text
Content-Usage: train-ai=n, ai-use=n, search=y
```

Example `_headers` file (for edge hosts that read it):

```text
/*
  Content-Usage: train-ai=n, ai-use=n, search=y
  Vary: Accept
```

Example Nginx location snippet:

```nginx
add_header Content-Usage "train-ai=n, ai-use=n, search=y" always;
add_header Vary "Accept" always;
```

## 3. Check consistency

1. Compare `curl -sI https://example.org/docs/` with `/robots.txt` so `Content-Usage` never contradicts `usage_ai_training`.
2. Keep `Vary: Accept` enabled if you also serve Markdown twins via content negotiation.
3. Combine with `Speculation-Rules: "/speculation-rules.json"` only when `docs/speculation-rules.json` (or your site's stub) is deployed at that exact path.

See [AI agents](../../guides/agents.md#edge-content-negotiation) and [CSP](../csp.md).
