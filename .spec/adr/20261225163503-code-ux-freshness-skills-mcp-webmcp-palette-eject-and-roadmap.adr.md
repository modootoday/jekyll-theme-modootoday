---
id: adr:modootoday/20261225163503
title: Code UX, freshness audit, Skills over MCP, declarative WebMCP, palette actions, eject CLI, and roadmap sync
status: active
created: 2026-12-25T16:35:00Z
updated: 2026-12-25T16:35:00Z
rel:
  governs: [src/components, assets/js/modootoday, lib/modootoday/check, lib/modootoday/stubs, script/mcp, _includes/modootoday/assets/registry.html, docs]
  depends_on: [adr:modootoday/20261219133600, plan:modootoday/20261225163500, adr:modootoday/20261225014502, adr:modootoday/20261225014503]
---

# Code UX, freshness audit, Skills over MCP, declarative WebMCP, palette actions, eject CLI, and roadmap sync

## Context

Comparing `v2.6.0` against modern documentation builders (Expressive Code, Fumadocs, Mintlify) and 2026 agent standards highlighted five high-leverage non-breaking gaps:

1. Shell code blocks copy literal `$ ` prompts, lack a wrap toggle and terminal frame style, and have no automated WCAG syntax token contrast test.
2. `modootoday-check` does not detect stale `last_modified_at` docs or broken backticked repository file references.
3. `script/mcp/` lacks the emerging Skills over MCP surface (`skills/list` and `skill://` resources), and declarative WebMCP attributes only cover header search.
4. `palette.js` renders unhighlighted snippet text without quick actions, and users cannot eject one of the 56 colocated components with a single CLI command.
5. `docs/reference/roadmap.{md,ko.md,ja.md}` still lists the shipped `v2.6.0` dual-track build engine under `## Next`.

## Decision

All changes remain `2.x` non-breaking, strict CSP compliant, Trusted Types clean (zero `innerHTML` sinks), and keep all colocated component edits sourced under `src/components/`:

1. **Code block UX & WCAG contrast test**:
   - In `assets/js/modootoday/content/code-copy.js`, strip leading `$ ` prompts conservatively when copying shell blocks (`language-sh`, `language-bash`, `language-zsh`, `language-shell`, `language-console`) that contain prompt-prefixed lines, and add a `.mt-code-wrap` toggle button applying `.mt-code-wrapped` (no inline styles).
   - Add opt-in `.mt-code-terminal` styling in `src/components/content/code/style.scss`.
   - Add `test/theme/tokens/syntax_contrast_test.rb` checking Rouge syntax token colors against light and dark code backgrounds (WCAG AA `>= 4.5:1`).
   - Adjust gzip caps in `_includes/modootoday/assets/registry.html` only by the minimal verified amount (`<= 512 B` delta) if needed.
2. **Deterministic freshness & drift check (`modootoday-check --freshness[=DAYS]`)**:
   - Add `lib/modootoday/check/report/freshness.rb` (default `180` days, opt-in, zero network/LLM calls) flagging stale `last_modified_at` pages (skipping archived, version snapshot, redirect, and status pages) and broken backticked repo paths (`lib/`, `script/`, `_includes/`, `assets/`, `crates/`), ignoring placeholders/globs.
   - Surface warnings (errors under `--strict`) in default output and `--report=json|md`.
3. **Skills over MCP + expanded declarative WebMCP**:
   - Add `script/mcp/lib/skills.mjs` reading `.well-known/agent-skills/index.json` (and optional `SKILL.md` with strict path containment and UTF-8 byte caps).
   - Wire `skills/list` and `skill://<name>` into `resources/list` and `resources/read` across `script/mcp/lib/{protocol,capabilities,http}.mjs` and `docs-mcp.mjs`.
   - Add opt-in `toolname`/`tooldescription` (when `site.modootoday.webmcp == true`) to `src/components/filter/filter/template.html` (`filter_items`), `src/components/showcase/subscribe/template.html` (`subscribe_updates`), and API playground forms (`api_request`).
4. **Command palette `<mark>` snippets & quick actions**:
   - Highlight query matches in `assets/js/modootoday/chrome/palette.js` using DOM-only `createElement("mark")` + text nodes (zero HTML sinks).
   - Display keyboard-navigable quick actions (toggle theme, copy Markdown, print/save PDF, language switch) discovered from existing page DOM when the query is empty or prefixed with `>`.
5. **Component eject CLI (`modootoday-stubs --eject=<ns>/<id>|list`)**:
   - Extract CLI option parsing into `lib/modootoday/stubs/cli/args.rb` (keeping `cli.rb <= 150L`) and add `lib/modootoday/stubs/eject/runner.rb` copying projected `_includes/`, `_sass/`, and `assets/` files for a validated `<ns>/<id>` component into `SRC` (never overwriting without `--force`, symlink/traversal rejected, supporting preview/`--write`/`--check`/`--json`).
6. **Roadmap and standards sync**:
   - Move `2.6.0` dual-track build engine from `## Next` to `## Supported now` in `docs/reference/roadmap.{md,ko.md,ja.md}`, add `2.7.0` documentation across EN/KO/JA, and update `lib/modootoday/schema/standards.yml` and `sot:modootoday/technical-standards` notes if needed.

## Verified Asset Budgets

- `code.css`: `1,683 / 1,920 B` gzip (`+256 B` cap delta from `1,664 B`, layered `1,683 B`, starter demo `1,668 B`).
- `code-copy.js`: `1,567 / 1,792 B` gzip (`+512 B` cap delta from `1,280 B`).
- `palette.js` (lazy-loaded on `Cmd/Ctrl+K` only, zero initial-load cost): `2,353 / 2,688 B` gzip (`+896 B` cap delta from `1,792 B`, `+561 B` actual).
- `api/playground.js`: `1,937 / 2,048 B` gzip (unchanged cap).

## Consequences

Closes the primary DX gaps versus Expressive Code, Fumadocs, and Mintlify without sacrificing zero-framework static output, strict CSP, Trusted Types, or `md-components v1` purity.
