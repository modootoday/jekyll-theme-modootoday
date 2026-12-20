---
id: adr:modootoday/20261219135600
title: Static Agent Marketplace 0.1.0-draft reference implementation
status: active
created: 2026-12-19T13:56:00Z
updated: 2026-12-20T01:15:00Z
rel:
  governs: [_includes/modootoday, _layouts/llms.html, lib/modootoday/stubs, lib/modootoday/check, example/starters.yml]
  depends_on: [adr:modootoday/20261215002214, adr:modootoday/20261219133600]
  evidence: [research:modootoday/20261216220134, research:modootoday/20261219144500]
---

# Static Agent Marketplace 0.1.0-draft reference implementation

## Context

The Static Agent Marketplace specification (`https://static-agent-marketplace.org/`, `0.1.0-draft`) names `jekyll-theme-modootoday` as its reference implementation for publishing AI agent plugins and skills from a static GitHub Pages site.

Today `example/marketplace` only ships human-facing record pages and a hand-written `api/catalog.json` (822 B, relative URLs). None of the SAM `0.1.0-draft` entry points (`/.well-known/ai-catalog.json`, `/.well-known/agent-skills/index.json`, `/.claude-plugin/marketplace.json`), base namespace (`/.agent-marketplace/`), canonical archives, `SHA256SUMS`, lock file, generated install prompts, ordered `<head>` discovery links, or conformance checks are implemented.

## Decision

Implement the Static Agent Marketplace `0.1.0-draft` generator, delivery wiring, HTML discovery links, and validation checks in `jekyll-theme-modootoday`:

- **Pre-Jekyll generator and input validator (`lib/modootoday/` + `exe/`):** Read Input A (`skills/<s>/SKILL.md`, synthesizing canonical `.claude-plugin/plugin.json`) or Input B (`.claude-plugin/marketplace.json`). Run all section 4.4 input checks with rule identifiers and write nothing on failure. Generate files before Jekyll so classic GitHub Pages (`github-pages` 232 / Jekyll 3.10, committed output) and GitHub Actions builds produce byte-identical sites.
- **Fixed entry points and base namespace (sections 5–8):**
  - `/.well-known/ai-catalog.json` (AI Catalog 1.0, `urn:air` identifiers).
  - `/.well-known/agent-skills/index.json` and `/.well-known/agent-skills/<s>/<v>/<s>.zip` (Agent Skills discovery 0.2.0, when at least one skill is present).
  - `/.claude-plugin/marketplace.json` (Claude Code URL mode with `archive` sources).
  - `## Agent marketplace` section appended to `/llms.txt` without altering the rest of `/llms.txt`.
  - `<base>` (default `/.agent-marketplace/`) containing `catalog.json`, `entries/<slug>.json`, `dist/plugins/<p>/<v>/<p>.zip`, and `SHA256SUMS`, using canonical JSON and absolute `https` URLs built from `siteUrl`.
  - Refuse any `base` that is or lives inside `/.well-known/` or `/.claude-plugin/`, and never create unregistered files under `/.well-known/` (RFC 8615).
  - Target the latest standard paths only with no legacy discovery fallbacks: do not emit Cloudflare v0.1.0 `/.well-known/skills/`, A2A v0.3 `/.well-known/agent.json`, or superseded MCP `SEP-1649` `/.well-known/mcp*`.
  - Keep `/.agent-marketplace/` as the `0.1.0-draft` default payload `base` rather than adopting `/.agents/marketplace/`: `.agents/` is a local repository/workspace convention (`.agents/skills/` and Codex `.agents/plugins/marketplace.json`), not an HTTP web-origin discovery path, and widening Jekyll `include:` to `.agents` risks colliding with Codex manifests or exposing local harness files.
- **Parent-standard boundary and upstream `0.2.0-draft` roadmap:** Keep SAM focused on static package distribution, integrity, and discovery (filling the gap left by Agent Plugins 1.0), separate from theme SEO/AEO/WebMCP features. Record upstream `0.2.0-draft` proposals in `research:modootoday/20261219144500`: Agent Plugins 1.0 (`plugin.json`) as Input C, clean replacement of `/.well-known/ai-catalog.json` with ARD (`/.well-known/ard.json`) rather than indefinite dual-mirroring, link-out only references for remote MCP Server Cards (`SEP-2127`) and A2A v1.0 (`/.well-known/agent-card.json`), optional Git-repo Codex `.agents/plugins/marketplace.json` adapter, and evaluating a non-dotfile payload base (such as `/agent-marketplace/`) per RFC 8615 section 4.4.
- **HTML head discovery and JSON-LD (section 9):** Emit the ordered `<link rel="alternate">` discovery tags (`llms.txt`, `application/ai-catalog+json`, `agent-skills/index.json`, `claude-plugin/marketplace.json`, plus `<p> entry` / `<s> skill entry` on package pages) whenever their target files exist. Align package `SoftwareApplication` JSON-LD `softwareVersion` and `downloadUrl` with the entry document.
- **Canonical archives, lock, yank, and install prompts (sections 10–12):** Produce deterministic archive encoding (section 10.2) and `SHA256SUMS`. Enforce immutable versioned paths against `agent-marketplace.lock.json` (`lock-violation` failure on digest mismatch) and support yank/deprecation metadata. Generate English `install.prompts` from catalog templates only (Claude Code and Agent Skills commands, zero shell-pipe scripts, and `requiresApproval: true` when hooks, MCP servers, or `scripts/` exist).
- **Jekyll and GitHub Pages delivery (section 17):** Document and check `include: [.well-known, .claude-plugin, .agent-marketplace]` in `_config.yml` and `include-hidden-files: true` in starter `pages.yml` (`actions/upload-pages-artifact`), with no `.nojekyll`. Serve raw files unchanged so Jekyll never processes YAML front matter inside `SKILL.md` or published JSON/ZIP artifacts, verified by `modootoday-check` (`--byte-exact` and SAM conformance checks).
- **Conformance suite gate (section 16):** Pass the `static-agent-marketplace` `0.1.0-draft` conformance suite (`accept` byte-for-byte comparisons and `reject` rule-ID checks) in CI before promoting this ADR from `draft` to `active`. Upgrade `example/marketplace` starter to full SAM conformance after the theme release.

## Consequences

`jekyll-theme-modootoday` fulfills its role as the reference implementation of `static-agent-marketplace.org` `0.1.0-draft` while keeping strict CSP, classic GitHub Pages compatibility, and zero runtime JavaScript overhead. Unrelated sites that do not enable a marketplace input see no output change.
