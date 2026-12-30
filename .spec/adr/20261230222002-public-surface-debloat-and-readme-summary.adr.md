---
id: adr:modootoday/20261230222002
title: "Public surface debloat, README summary tables, and internal plumbing removal"
status: active
created: 2026-12-30T22:20:00Z
updated: 2026-12-30T22:26:00Z
rel:
  governs: [script/readme-commands, README.md, README.ko.md, README.ja.md, RULES.md, docs/guides/configuration.md, docs/guides/upgrade.md, docs/guides/agents.md, docs/reference/cli.md, docs/reference/api.md, docs/reference/roadmap.md, docs/recipes/standards/print-academic-and-scale.md]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions]
---

# Public surface debloat, README summary tables, and internal plumbing removal

## Context

An audit of the live public surface showed severe append-only bloat:
- `README*.md` packs 20,636 characters into 150 lines by squeezing the full CLI option tables and 24 guide links onto single lines.
- `docs/guides/configuration.md` has a 3,921-char version-list paragraph and 29 table cells over 250 chars (rendering ~26,254 px tall on desktop and ~54,720 px on mobile).
- `docs/guides/upgrade.md` places `2.16`–`2.18` out of order above `2.0` and exposes 33+ internal `adr:` IDs and 44+ implementation symbols.
- `cli.md`, `api.md`, `roadmap.md`, `agents.md`, `print-academic-and-scale.md`, and `RULES.md` contain 800–3,700-char single cells or prose blocks.

## Decision

1. Update `script/readme-commands` to generate concise core 8-row summary tables for `README.md`, `README.ko.md`, and `README.ja.md` (with links to `docs/reference/cli/`), while keeping full `--help=markdown` tables in `docs/reference/cli{,.*}.md`.
2. Rewrite `README*.md` under 10,500 chars and 150 lines with categorized multi-line guide links, preserving exact `ReadmeTest` headings, badges, and fenced code blocks.
3. Rewrite `configuration`, `upgrade`, `roadmap`, `cli`, `api`, `agents`, `print-academic-and-scale` (EN/KO/JA) and tighten `RULES.md` formatting so every table cell stays compact, every prose block is scannable, chronology in `upgrade` is strictly ordered, older release histories are collapsible, and internal `adr:modootoday/` IDs and implementation plumbing are stripped from user-facing prose.
4. Preserve 100% of registered schema keys (`configuration`), layouts (`api`), and normative `md-components v1` rules (`RULES.md`).

## Consequences

- Dramatic reduction in vertical scroll height and cognitive load across the main entry pages in EN, KO, and JA.
- Clear separation between concise user documentation and internal decision records.
