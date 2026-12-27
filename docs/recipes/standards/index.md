---
nav_order: 40
title: Standards and provenance
description: Edge header recipes for AIPREF Content-Usage policies and external GitHub Actions workflows for C2PA Content Credentials provenance.
last_modified_at: 2026-12-27T20:47:40+00:00
---
# Standards and provenance

These recipes pair static GitHub Pages output with optional reverse-proxy headers and external build-time signing steps.

<!-- spec:docs-index:begin -->
- [Edge headers and AIPREF](edge-headers.md) — Configure HTTP Content-Usage headers at your CDN or reverse proxy to mirror layout robots AIPREF preferences on static GitHub Pages sites.
- [C2PA Content Credentials](c2pa.md) — External GitHub Actions guidance for signing and verifying C2PA Content Credentials manifests on static media without adding Ruby dependencies.
- [Docs MCP bridge](mcp-bridge.md) — Serve theme documentation to coding agents over local stdio JSON-RPC or a stateless Cloudflare Worker MCP endpoint using static llms.txt and search shards.
- [Sveltia CMS setup](sveltia-cms.md) — Generate a deterministic Sveltia CMS static admin config and HTML entry page directly from Jekyll collections, languages, and front matter contracts.
- [Pagefind and asset hashing](pagefind-and-hashing.md) — Enable opt-in Track B Pagefind search for large sites, expand colocated content components, and hash shipped CSS stylesheets alongside ES modules.
- [Analytics, forms, and previews](analytics-forms-preview.md) — Configure opt-in cookieless analytics with exact CSP headers, harden BYO static form endpoints over HTTPS, and use sandboxed click-to-load code previews.
- [Multi-protocol API specs](api-specs.md) — Generate static md-components v1 reference docs for OpenAPI 3.1 webhooks and schemas, GraphQL SDL, and AsyncAPI documents using stdlib-only Ruby.
- [Audit reports and localization](audit-and-localization.md) — Generate deterministic AEO audit reports, run opt-in SSRF-safe external HTTP link checks, and export translation-lag data for BYOK or Sveltia workflows.
- [AI search and API playground](ai-search-and-playground.md) — Configure the opt-in BYO Ask-AI facade with build-time search chunks and explore OpenAPI or GraphQL endpoints with the session-only API playground v2.
- [Schemas, dev overlay, and federation](authoring-dx-and-federation.md) — Validate configs with JSON Schema 2020-12, inspect issues in the loopback dev overlay, federate multi-repo docs, and snapshot versioned documentation trees.
- [Print, academic, and scale](print-academic-and-scale.md) — Use binding margins, 2-column papers, stdlib SVG QR codes, Marimo notebooks, APA/IEEE CSL citations, and the 1,000-page scale benchmark.
- [Shortlinks and maintenance workflow](maintenance-workflow.md) — Generate deterministic /s/<id>/ static redirect stubs with --shortlinks and schedule weekly drift checks for image dimensions, timestamps, and AAA quality.
<!-- spec:docs-index:end -->
