---
id: adr:modootoday/20261223091504
title: Agent protocol upgrades, Trusted Types enforcement QA, and C2PA guidance
status: active
created: 2026-12-23T09:15:04Z
updated: 2026-12-23T09:15:04Z
rel:
  governs: [lib/modootoday/marketplace, lib/modootoday/check/build/marketplace, assets/js/modootoday/chrome/webmcp.js, test/system/audit, lib/modootoday/schema/standards.yml, docs]
  depends_on: [sot:modootoday/technical-standards, adr:modootoday/20261219135600, adr:modootoday/20261219144501, adr:modootoday/20261219144502, adr:modootoday/20261222021004]
---

# Agent protocol upgrades, Trusted Types enforcement QA, and C2PA guidance

## Context

`v1.19.0` eliminated raw HTML sinks from first-party theme JavaScript (`adr:modootoday/20261222021004`) and kept `Static Agent Marketplace` on `0.1.0-draft` (`adr:modootoday/20261219135600`). Stage 3 (`v1.24.0`) tracks maturing agent, content-provenance, and browser enforcement specifications without breaking `1.x` defaults or introducing non-stdlib runtime dependencies.

## Decision

1. **SAM `0.2.0-draft` and Agent Skills Discovery `0.2.0`**:
   - Keep `0.1.0-draft` as the default `1.x` emitter and checker contract for backwards compatibility.
   - Evaluate upstream finalized schemas for SAM `0.2.0-draft` and Agent Skills Discovery `0.2.0`; implement behind an explicit opt-in config/flag (`spec_version`) only if upstream specs are stable at Stage 3 start, keeping `modootoday-marketplace` stdlib-only and deterministic.
2. **Trusted Types enforcement QA**:
   - Extend `test/system/audit/` with an optional enforcing Playwright pass sending `require-trusted-types-for 'script'; trusted-types modootoday-mermaid` across `CSP_PAGES`, verifying zero Trusted Types violations in first-party scripts and keeping `comments.js` (`GISCUS_ORIGIN`) documented as requiring a site `TrustedScriptURL` policy when enabled.
3. **AIPREF `Content-Usage` edge recipe**:
   - Publish a concrete reverse-proxy/edge header recipe pairing HTTP `Content-Usage` (`train-ai`, `ai-use`, `search`) with the existing `layout: robots` directives (`adr:modootoday/20261219144502`), keeping raw GitHub Pages pure static.
4. **WebMCP latest draft alignment**:
   - Re-verify `assets/js/modootoday/chrome/webmcp.js` and declarative form attributes against the latest W3C WebML CG draft at Stage 3 start, preserving read-only tool semantics and same-origin `toolautosubmit` restrictions (`adr:modootoday/20261221163515`).
5. **C2PA Content Credentials guidance**:
   - Keep binary C2PA signing/verification out of pure Liquid builds. Provide an opt-in recipe documenting external build-time signing in GitHub Actions and preserving static provenance metadata cleanly under `modootoday` asset pipelines.
6. **Standards registry parity**: update `lib/modootoday/schema/standards.yml` and `sot:modootoday/technical-standards` together (`spec_ids_test.rb`) for every standard promoted or added during Stage 3.

## Consequences

Advances browser-enforced XSS safety, AI crawl/usage clarity, and agent discovery readiness while keeping `0.1.0-draft` and classic GitHub Pages sites stable.
