---
name: jekyll-theme-modootoday
description: Author, configure, audit, and maintain jekyll-theme-modootoday documentation sites with strict CSP and agent-ready Markdown twins.
---

# jekyll-theme-modootoday

Version: 2.10.0

## Commands

- `modootoday-check SRC SITE [--twins] [--links] [--code-lint] [--doc-drift] [--llms-budget] [--report=json|md|sarif]`
- `modootoday-stubs SRC [--twins] [--aliases] [--pwa] [--search-vectors] [--agent-skill] [--write|--check]`
- `modootoday-marketplace SRC [--write|--check]`

## Rules

- Keep page bodies in plain GitHub Markdown (`md-components v1`).
- Preserve strict CSP and Trusted Types (no inline scripts or raw HTML sinks).
- Keep `include: [.well-known]` in `_config.yml` when publishing `.well-known/` files.
