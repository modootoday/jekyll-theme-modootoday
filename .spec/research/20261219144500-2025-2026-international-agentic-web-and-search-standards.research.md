---
id: research:modootoday/20261219144500
title: 2025-2026 international agentic web, AI preference, and search standards
status: active
created: 2026-12-19T14:45:00Z
updated: 2026-12-19T14:52:00Z
rel:
  governs: [_includes/modootoday, _layouts, assets/js/modootoday, lib/modootoday, docs]
---

# 2025-2026 international agentic web, AI preference, and search standards

Date: 2026-12-19. Scope: survey active 2025-2026 web standards, IETF/W3C drafts, and ecosystem conventions relevant to `jekyll-theme-modootoday` (plugin-free static Jekyll on GitHub Pages under strict CSP) and its companion parent specification, Static Agent Marketplace (`https://static-agent-marketplace.org/`, `0.1.0-draft`).

## 1. Separation of concerns: parent standard vs theme platform

Keeping distribution specs separate from general web-publishing features prevents coupling ordinary blogs or documentation sites to marketplace tooling and preserves conformance boundaries:

- **Parent standard (`static-agent-marketplace`)**: owns static package distribution, digest integrity, archive reproducibility, discovery profiles, and conformance tests. Agent Plugins 1.0 (`agent-plugins.org`, v1.0.0 released 2026-08-06 under Linux Foundation / AAIF) explicitly defines only the portable package format (`plugin.json`, `skills/*/SKILL.md`, `mcp.json`, `hooks.json`) and excludes marketplaces, distribution, discovery, permissions, and UI. Static Agent Marketplace fills that exact gap for zero-backend static hosts.
- **Theme platform (`jekyll-theme-modootoday`)**: owns general static-web publishing standards (SEO, AEO, GEO, AI usage preferences, WebMCP browser tools, NLWeb Schema Feeds, HTML landmarks, Schema.org alignment) and ships an opt-in reference implementation of Static Agent Marketplace.

## 2. Namespace analysis: `/.agents/marketplace/` vs `/.agent-marketplace/` vs `/.well-known/*`

- **RFC 8615 / IANA Well-Known URIs Registry**: origin-root `/.well-known/<suffix>` is the authoritative web discovery layer (`Specification Required`). As of 2026-12-19, `api-catalog` (RFC 9727, Permanent 2024-12-23) and `agent-card.json` (A2A v1.0, Permanent 2025-08-01) are registered Permanent entries. `agent-skills`, `ai-catalog`, `ard`, and `mcp` remain unregistered drafts. Unregistered suffixes carry churn risk (`skills/` -> `agent-skills/`, `agent.json` -> `agent-card.json`, `ai-catalog.json` -> `ard.json`, `mcp.json` -> `<url>/server-card`).
- **`.agents/` is a local repository/workspace convention, not an HTTP origin standard**: `.agents/skills/` is used by `agentskills.io` tools (Codex, Cursor, Gemini CLI, cross-read by Copilot), `.agents/plugins/marketplace.json` is OpenAI Codex's repo-level catalog (`openai/plugins`), and `.agents/plugins/` is referenced for local Antigravity project plugins. No IETF, AAIF, Anthropic, OpenAI, or Google specification defines `/.agents/marketplace/` for web-origin HTTP discovery.
- **Risks of adopting `/.agents/marketplace/` as the web default**:
  1. Ambiguity against `.agents/plugins/marketplace.json` inside the shared `.agents/` directory.
  2. Accidental exposure of local agent skills, rules, or workspace files if a site configures Jekyll `include: [.agents]` broadly instead of a narrow subpath.
  3. Zero native client auto-discovery and divergence from SAM `0.1.0-draft` conformance fixtures.
- **Decision boundary**: keep web-origin discovery strictly under `/.well-known/*` (plus root `/llms.txt` and `<head>` links), keep `/.agent-marketplace/` as the SAM `0.1.0-draft` default payload `<base>` (configurable outside `/.well-known/` and `/.claude-plugin/`), and evaluate a non-dotfile payload base (such as `/agent-marketplace/`) for upstream SAM `0.2.0-draft` in line with RFC 8615 section 4.4 warnings on hidden dot-prefixed directories.

## 3. Parent standard roadmap (`static-agent-marketplace` `0.2.0-draft` upstream proposal)

1. **Agent Plugins 1.0 as Input C**: accept `plugin.json` packages (`https://agent-plugins.org/schemas/1.0.0/plugin.schema.json`, v1.0.0, 2026-08-06) alongside existing Input A (`skills/<s>/SKILL.md`) and Input B (`.claude-plugin/marketplace.json`).
2. **AI Catalog to ARD migration/mirror**: support **Agentic Resource Discovery (ARD)** (`https://agenticresourcediscovery.org/`, launched 2026-06-17, `specVersion` `0.9`/`0.91`), including `/.well-known/ard.json`, HTML `<link rel="ard">`, `robots.txt` `Agentmap:`, `representativeQueries`, and `trustManifest`, with a transition dual-mirror period alongside `/.well-known/ai-catalog.json`.
3. **Link-out only for live remote runtimes**: static sites do not host live MCP/A2A servers, so forbid `/.well-known/mcp*` and legacy A2A v0.3 `/.well-known/agent.json`. When a package references a remote server, link out from the catalog/ARD to **MCP Server Cards** (`SEP-2127`, Final Oct 2026, `<streamable-http-url>/server-card`) or **A2A v1.0** (`/.well-known/agent-card.json`, Mar 2026).
4. **Optional Git-repo Codex adapter**: keep web publishing on `/.claude-plugin/marketplace.json` (also consumable by `agy plugin import`), and offer `.agents/plugins/marketplace.json` strictly as an optional repository-mode output rather than a web-origin entry point.
5. **Existing foundations retained**: Agent Skills (`agentskills.io`, LF AAIF 2026-10-22), Cloudflare `agent-skills-discovery-rfc` v0.2.0 (`/.well-known/agent-skills/index.json`, raw-byte `sha256:` digest, default non-execution of scripts), and `llms.txt` v2 (`2026-08-10`).

## 4. Theme expansion standards (feasible on static GitHub Pages + strict CSP)

### 4.1 Google Search Central 2025-2026 and Schema.org v30.0/v30.1

- `data-nosnippet` is honored strictly on `<span>`, `<div>`, and `<section>` elements in static HTML (not `<nav>`, `<p>`, `<details>`, `<aside>`, or `<blockquote>`). Its presence excludes text even when set to `"false"`, and it applies to regular snippets, featured snippets, and AI Overviews/AI Mode inputs.
- Google retired 7 structured data types in June 2025 (`Book Actions`, `Course Info`, `ClaimReview`, `Estimated Salary`, `Learning Video`, `Special Announcement`, `Vehicle Listing`), removed `Practice Problem` in January 2026, and retired `FAQPage` rich results across May-August 2026. Schema.org `FAQPage` remains valid markup for non-Google consumers, without SERP accordion expectations.
- `ProfilePage` and `SoftwareApplication` remain active; `max-image-preview:large` remains current for visual, Discover, and AI surfaces.
- Sitemap `<lastmod>` must be W3C Datetime representing substantive edits (never `site.time`). Reciprocal `<xhtml:link rel="alternate" hreflang="...">` (plus `x-default`) remains recommended for multilingual sitemaps.
- Schema.org **v30.0** (2026-03-19) and **v30.1** (2026-09-16) reclassified `Quantity` as a `DataType` rather than `Intangible -> Thing`, so subclasses (`Distance`, `Duration`, `Energy`, `Mass`) no longer inherit `Thing` properties (`name`, `description`, `url`, `identifier`).

### 4.2 `llms.txt` v2 (2026-08-10)

- Community proposal (not an IETF/W3C/IANA standard). Major search engines do not commit to using external `/llms.txt` for ranking or grounding; Google explicitly states it is ignored for Search and AI Overviews. Its real audience is developer documentation and coding agents.
- v2 adds HTML `<head>` (or HTTP `Link`) hints: `<link rel="describedby" href="/llms.txt">` and `<link rel="alternate" type="text/markdown" href="...">`, clarifies subpath indices (such as `/docs/llms.txt`), and supports both `.html.md` and `.md` twin conventions.

### 4.3 AI usage, training, and grounding preferences (2026-2027 transition)

- **Bing page-level controls** (announced Dec 2026; honored 2027-02-01; legacy `NOARCHIVE`/`NOCACHE` stop acting as AI opt-outs on 2027-03-01):
  - `<meta name="Bingbot" content="ai-grounding:allow|disallow|disallowextended">`
  - `<meta name="Bingbot" content="ai-training:disallow">`
- **Shared `robots.txt` token `__usage_ai-training`** (`draft-kelley-aipref-training-preference-signal-01`, 2026-11-16, individual draft): `User-agent: __usage_ai-training` with standard `Allow`/`Disallow`. Adopted by Anthropic (Oct 2026), pledged by OpenAI (rolling out), scheduled by Bing (2027-02-01) and Google (early 2027, falling back from `Google-Extended` when omitted).
- **IETF `aipref` WG** (`draft-ietf-aipref-vocab-09`, 2026-12-14; `draft-ietf-aipref-attach-05`, 2026-08-18; active WG drafts, not RFCs): RFC 9651 dictionary tokens `train-ai`, `ai-use`, `search` with `y`/`n` values via `Content-Usage:` line in `robots.txt` (strictest wins).
- **Cloudflare `Content-Signal`** (`https://contentsignals.org`, Sept 2025): `Content-Signal: search=yes|no, ai-input=yes|no, ai-train=yes|no`. Note token and value divergence from IETF `aipref` (`yes`/`no` vs `y`/`n`, `ai-input` vs `ai-use`); keep presets distinct rather than mixing silently.
- **W3C TDMRep** (Final CG Report, 2024-05-10): EU DSM Directive Art. 4(3) reservation via `/.well-known/tdmrep.json` (`tdm-reservation`, optional `tdm-policy`) and `<meta name="tdm-reservation" content="1">`.
- **RSL 1.0 (Really Simple Licensing)** (Rec published 2025-12-10, `https://rslstandard.org`): static `/license.xml` referenced from `robots.txt` (`License: <absolute-url>`) and HTML `<link rel="license" href="...">`.
- Note on AI crawler separation: search/answer crawlers (`OAI-SearchBot`, `PerplexityBot`, `Claude-SearchBot`) remain distinct from training crawlers (`GPTBot`, `Google-Extended`, `ClaudeBot`).

### 4.4 WebMCP (W3C WebML CG Draft, experimental)

- Draft Community Group Report (`https://webmachinelearning.github.io/webmcp/`, co-authored by Google and Microsoft; Chrome 149+ Origin Trial; not W3C Standards Track; Firefox neutral, Safari/WebKit cautious).
- **Declarative HTML API** (zero JS, strict CSP compatible): `<form>` accepts `toolname`, `tooldescription`, and optional `toolautosubmit` (safe only on idempotent GET forms such as site search); fields accept `toolparamdescription`.
- **Imperative JS API**: shifted in mid-to-late 2026 drafts from `navigator.modelContext` to `document.modelContext` (`registerTool({ name, description, inputSchema, annotations, execute })` with `AbortSignal` cleanup; `annotations.readOnlyHint: true` for read-only tools). Submit interception uses `SubmitEvent.agentInvoked` and `e.respondWith(promise)`. Progressive enhancement should prefer `document.modelContext` with optional fallback to `navigator.modelContext`.
- **CSP and Permissions-Policy**: no `model-context-src` CSP directive exists; standard `script-src 'self'; connect-src 'self'; form-action 'self'` governs tool execution. `Permissions-Policy: tools=()` requires HTTP response headers and therefore an edge proxy outside raw GitHub Pages.

### 4.5 NLWeb Schema Feeds (`SCHEMA_SPEC.md` v0.1, Jan 2026)

- While dynamic NLWeb endpoints (`/ask`, `/mcp`) require a server or Worker runtime, **Schema Feeds** are 100% static and Liquid-friendly:
  - `robots.txt` advertises `Schemamap: https://example.com/schemamap.xml`.
  - `/schemamap.xml` uses the sitemap namespace with `xmlns:sf="http://schema.org/schemas/schemafeed/"` and `<sf:contentType>structuredData/schema.org</sf:contentType>`.
  - `/feeds/*.jsonl` emits one valid Schema.org JSON-LD object per line (`@context`, `@type`, `@id` or `url`).

### 4.6 W3C/WHATWG static web features

- **`<search>` element**: Baseline Widely Available (April 2026); already used by the theme search shell.
- **Invoker Commands (`commandfor`/`command`)**: Baseline 2025 Newly Available (Dec 2025); candidate for zero-JS drawers/dialogs/popovers in future minor work.
- **Speculation Rules API**: raw GitHub Pages cannot send `Speculation-Rules` HTTP headers, so only inline `<script type="speculationrules">` works, requiring `'inline-speculation-rules'` or build-time SHA-256 hashes under strict CSP (keep off by default).

## 5. Edge-only or out-of-scope for raw GitHub Pages

- **RFC 9727 `/.well-known/api-catalog`**: extensionless JSON requiring `Content-Type: application/linkset+json; profile="https://www.rfc-editor.org/info/rfc9727"` and CORS headers (requires Cloudflare/Netlify/Vercel headers).
- **IETF Web Bot Auth (`webbotauth`, RFC 9421)**: `draft-ietf-webbotauth-httpsig-protocol-01` (Oct 2026). Origin verification requires edge/WAF access to request headers; raw GitHub Pages can only host public JWKS directories if operating a bot.
- **Cloudflare `Markdown for Agents`**: same-URL `Accept: text/markdown` negotiation with `Vary: accept` is edge-only (note: `x-markdown-tokens` was deprecated and removed in Oct 2026). Theme sites serve explicit `.md` twins linked via `<link rel="alternate" type="text/markdown">`.
- **Dynamic NLWeb (`/ask`, `/mcp`)**: requires vector DB, LLM backend, auth, and rate limiting.
- **W3C AI Agent Protocol CG (`did:wba` / ANP)**: low value for read-only static documentation and blogs.

## 6. Latest-standard-only scoping policy

To keep maintenance focused and avoid broad legacy compatibility matrices, 1.14 targets only the latest canonical revision of each adopted standard:

- WebMCP: `document.modelContext` only (no legacy `navigator.modelContext` fallback or deprecated `provideContext`).
- AI usage preferences: Bing `ai-grounding`/`ai-training` meta tags, shared `robots.txt` `__usage_ai-training`, and IETF `aipref` `Content-Usage` only (no Cloudflare `Content-Signal`, W3C TDMRep, or RSL 1.0 duplicate layers in theme core; sites needing them may add raw lines or static files).
- Agent discovery: no legacy `/.well-known/skills/`, A2A v0.3 `/.well-known/agent.json`, or superseded MCP `SEP-1649` `/.well-known/mcp*`. Upstream SAM `0.2.0-draft` proposals favor clean replacement to ARD (`/.well-known/ard.json`) over indefinite dual-mirroring.

## 7. Verification gaps to re-check before freezing future normative specs

- Primary-doc check of exact `draft-ietf-aipref-vocab-09` optional tokens beyond `train-ai`, `ai-use`, and `search`.
- Raw GitHub Pages `Content-Type` header behavior for `.jsonl` feeds (testing live after deploy).
- Exact cross-browser status of `document.modelContext` lifecycle events and `popover="hint"` / Safari Speculation Rules sub-features as browsers advance beyond late 2026.
- Upstream `static-agent-marketplace.org` acceptance of `0.2.0-draft` proposals (Agent Plugins 1.0 Input C, ARD transition, non-dotfile payload base).
