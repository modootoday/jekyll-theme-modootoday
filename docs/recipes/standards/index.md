---
nav_order: 40
title: Standards and provenance
description: Edge header recipes for AIPREF Content-Usage policies and external GitHub Actions workflows for C2PA Content Credentials provenance.
last_modified_at: 2026-12-23T23:08:51+00:00
---
# Standards and provenance

These recipes pair static GitHub Pages output with optional reverse-proxy headers and external build-time signing steps.

<!-- spec:docs-index:begin -->
- [Edge headers and AIPREF](edge-headers.md) — Configure HTTP Content-Usage headers at your CDN or reverse proxy to mirror layout robots AIPREF preferences on static GitHub Pages sites.
- [C2PA Content Credentials](c2pa.md) — External GitHub Actions guidance for signing and verifying C2PA Content Credentials manifests on static media without adding Ruby dependencies.
- [Docs MCP bridge](mcp-bridge.md) — Serve theme documentation to coding agents over local stdio JSON-RPC or a stateless Cloudflare Worker MCP endpoint using static llms.txt and search shards.
- [Sveltia CMS setup](sveltia-cms.md) — Generate a deterministic Sveltia CMS static admin config and HTML entry page directly from Jekyll collections, languages, and front matter contracts.
<!-- spec:docs-index:end -->
