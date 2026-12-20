---
id: plan:modootoday/20261219133605
title: 1.14 closes the post-1.13 SEO, AEO, GEO, search, and SAM gaps
status: archived
created: 2026-12-19T13:36:05Z
updated: 2026-12-20T18:15:00Z
rel:
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261219133601, adr:modootoday/20261219133602, adr:modootoday/20261219133603, adr:modootoday/20261219133604, adr:modootoday/20261219135600, adr:modootoday/20261219144501, adr:modootoday/20261219144502, adr:modootoday/20261219144503]
  evidence: [audit:modootoday/20261216215241, research:modootoday/20261216220134, research:modootoday/20261217114126, research:modootoday/20261219144500]
  governs: [_layouts, _includes/modootoday, assets/js/modootoday, lib/modootoday, docs, example/starters.yml]
---

# 1.14 closes the post-1.13 SEO, AEO, GEO, search, and SAM gaps

## Goal

Execute the post-1.13.0 improvements under Spec-First governance (`adr:modootoday/20261219133600`), landing every work package through small, tested pull requests to `main` on both `github-pages` and `jekyll4` stacks. Do not create a release, tag, or RubyGems publish without explicit operator approval at the final gate.

## Work packages

### WP0: Spec-First lock and baseline

- Commit and merge `adr:modootoday/20261219133600` through `adr:modootoday/20261219133604`, `adr:modootoday/20261219135600`, and the initial plan (PR #80), then add `research:modootoday/20261219144500` and draft ADRs `adr:modootoday/20261219144501` through `adr:modootoday/20261219144503` via a follow-up spec PR before implementing new scope.
- Confirm `specfold check`, `specfold guard public-surface`, `test/project/spec_ids_test.rb`, and `script/hooks/pre-push` pass on clean `main`.

### WP1: P0 SEO and AEO fixes (`adr:modootoday/20261219133601`, `adr:modootoday/20261219133602`)

- Emit `Person` `mainEntity` on `layout: author` and `layout: profile`, and link article `author` nodes to the on-site `@id`.
- Add `publisher.same_as` entries in `docs/_config.yml`.
- Add `data-nosnippet` strictly on Google-supported `<span>`, `<div>`, or `<section>` elements in non-body chrome containers and implement opt-in `nosnippet: true` on `sections:` with checker validation.
- Add `modootoday.robots.image_preview` opt-in site config key.
- Author real `summary:` and `sources:` blocks on core docs guides (`en`, `ko`, `ja`).
- Promote `adr:modootoday/20261219133601` and `adr:modootoday/20261219133602` from `draft` to `active` upon merge.

### WP2: Search v2 and opt-in WebMCP (`adr:modootoday/20261219133603`, `adr:modootoday/20261219144501`)

- Implement per-language search shards and Liquid-extracted `h2`/`h3` heading anchors.
- Implement opt-in `modootoday.webmcp` declarative HTML search form attributes (`toolname`, `tooldescription`, `toolautosubmit`, `toolparamdescription`) and read-only `document.modelContext` tool registration (latest spec only, no `navigator.modelContext` fallback) plus `SubmitEvent.agentInvoked` / `e.respondWith()`.
- Update client search JS, enforce gzip byte caps in `_includes/modootoday/assets/registry.html`, and add checker validation.
- Benchmark docs build time and shard sizes on both `github-pages` and `jekyll4`; verify strict CSP and axe zero violations.
- Promote `adr:modootoday/20261219133603` and `adr:modootoday/20261219144501` to `active`.

### WP3: GEO `llms` section shards and `llms.txt` v2 head links (`adr:modootoday/20261219133604`)

- Implement opt-in `llms-<section>.txt` shards linked from `/llms.txt` and enable on the docs site so each shard fits typical agent fetch limits.
- Emit `<link rel="describedby" href="/llms.txt">` when `/llms.txt` exists (alongside `<link rel="alternate" type="text/markdown">` on pages with Markdown twins), documenting `llms.txt` as developer/coding-agent DX.
- Keep `/.well-known/` reserved per RFC 8615 and SAM `0.1.0-draft` section 5.1 (no `/.well-known/llms.txt`).

### WP4: Opt-in `layout: sitemap` and translation-lag notice (`adr:modootoday/20261219133604`)

- Implement Liquid-only `layout: sitemap` (`<lastmod>`, reciprocal `xhtml:link` hreflang, `<image:image>`, automatic exclusion of `noindex`/`mt_status_page`/`sitemap: false`).
- Implement reader-facing translation-lag notice using `source_rev`, localized in `i18n/`, marked `data-nosnippet` on valid elements.
- Promote `adr:modootoday/20261219133604` to `active`.

### WP5: AI usage preferences, NLWeb Schema Feeds, and Schema.org v30 alignment (`adr:modootoday/20261219144502`, `adr:modootoday/20261219144503`)

- Add opt-in Bing `ai-grounding` / `ai-training` meta tags (`modootoday.robots` + front matter override) ahead of the Feb/Mar 2027 `NOARCHIVE` sunset.
- Add `usage_ai_training:` (`User-agent: __usage_ai-training`) and opt-in `content_usage:` (IETF `aipref`) to `layout: robots`, with validation in `modootoday-check`.
- Implement opt-in Liquid-only `layout: schemamap`, `layout: schema-feed` (`.jsonl`), and `schemamap:` in `layout: robots`, with JSON-lines validation in `modootoday-check`.
- Align JSON-LD and `structured-data` docs (`en`, `ko`, `ja`) with Schema.org v30.0/v30.1 (`Quantity` DataType) and Google's 2026 `FAQPage` rich-result retirement.
- Promote `adr:modootoday/20261219144502` and `adr:modootoday/20261219144503` to `active`.

### WP6: Static Agent Marketplace `0.1.0-draft` reference implementation (`adr:modootoday/20261219135600`)

- Implement the pre-Jekyll generator and section 4.4 input validator (Input A skills directory and Input B Claude Code marketplace) producing byte-identical output for classic GitHub Pages and Actions builds.
- Publish fixed entry points (`/.well-known/ai-catalog.json`, `/.well-known/agent-skills/index.json` + skill zips, `/.claude-plugin/marketplace.json`, `/llms.txt` `## Agent marketplace` section) and `<base>` (`/.agent-marketplace/` catalog, entries, plugin zips, `SHA256SUMS`; configurable outside `/.well-known/` and `/.claude-plugin/`, keeping `/.agents/marketplace/` out of the web default).
- Implement ordered `<head>` discovery `<link rel="alternate">` tags and align package `SoftwareApplication` `softwareVersion` and `downloadUrl` with entry documents.
- Implement deterministic archive encoding, `agent-marketplace.lock.json` immutability checks, yank/deprecation support, and template-generated `install.prompts`.
- Wire and verify Jekyll `include: [.well-known, .claude-plugin, .agent-marketplace]` and starter `pages.yml` `include-hidden-files: true` (no `.nojekyll`), plus `modootoday-check` verification.
- Pass the `static-agent-marketplace` `0.1.0-draft` conformance suite in CI and promote `adr:modootoday/20261219135600` to `active`.

### WP7: Verification and release gate

- Run full CI matrix (`github-pages`, `jekyll4`, `jekyll39`), `npm test`, `modootoday-check --twins --rich-results` (0 errors, 0 `ProfilePage` warnings), Lighthouse budget check, and visual regression review.
- Record starter-repo follow-ups after `1.14.0` ships: enabling `image_preview: large` on `blog`/`newsroom`, adopting `llms` shards where needed, and upgrading `marketplace` starter to full SAM `0.1.0-draft` conformance.
- Stop and request explicit operator approval before `script/release-prep 1.14.0`, tagging, or publishing.

## Out of scope for 1.14

- Code line marks and script-free `<details>` tabs (held for 2.0 per `adr:modootoday/20261216141824`).
- Versioned docs, analytics, comments, and OpenAPI generators.
- Edge-only features outside raw GitHub Pages: RFC 9727 `api-catalog` custom MIME, IETF Web Bot Auth (RFC 9421) verifier, Cloudflare `Accept: text/markdown` negotiation, dynamic NLWeb `/ask`/`/mcp`, and W3C AI Agent Protocol CG (`did:wba`).
- Legacy or overlapping drafts omitted in favor of latest canonical standards: `navigator.modelContext`, Cloudflare `Content-Signal`, W3C TDMRep, RSL 1.0, `/.well-known/skills/`, `/.well-known/agent.json`, and `/.well-known/mcp*`.
