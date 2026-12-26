---
nav_order: 10
title: Edge headers and AIPREF
description: Configure HTTP Content-Usage headers at your CDN or reverse proxy to mirror layout robots AIPREF preferences on static GitHub Pages sites.
last_modified_at: 2026-12-26T08:41:38+00:00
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

## 4. Deployable Markdown negotiation

Use the zero-dependency module `script/edge/markdown-negotiate.mjs` (`estimateMarkdownTokens`, `parseAccept`, `prefersMarkdown`, `mapMarkdownCandidates`, `negotiateMarkdown`) with thin adapters for each edge runtime:

- Cloudflare Workers: `script/edge/worker-markdown.mjs`
- Vercel Edge: `script/edge/vercel-markdown.mjs`
- Deno Deploy: `script/edge/deno-markdown.mjs`

Behavior:

- Parses `Accept` q-values to prefer `text/markdown` over `text/html` only when `text/markdown` is explicitly requested with `q > 0`.
- Rejects traversal paths (`..`, `.`, `\`, `\0`, `//`) before URL normalization and passes through non-`GET`/`HEAD` requests.
- Serves matching pre-built Markdown twins (`/path/index.md` or `/path.md`) with `Content-Type: text/markdown; charset=utf-8`, `Vary: Accept`, `x-markdown-tokens`, optional `Content-Usage` and `Content-Signal` (mirroring `content_signal: {ai_train, search, ai_input}` on `layout: robots`), and RFC 8288 `Link: <path>; rel="alternate"; type="text/html"`. HTML fallbacks preserve `Vary: Accept`, and `HEAD` includes `x-markdown-tokens`. Pair with `layout: tdmrep` (`/.well-known/tdmrep.json`) for W3C TDMRep reservation metadata.

See [AI agents](../../guides/agents.md#edge-content-negotiation) and [CSP](../csp.md).
