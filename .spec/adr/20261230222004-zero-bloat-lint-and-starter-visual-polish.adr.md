---
id: adr:modootoday/20261230222004
title: "Automated zero-bloat public surface lint and starter hero visual polish"
status: active
created: 2026-12-30T22:20:00Z
updated: 2026-12-30T22:26:00Z
rel:
  governs: [test/system/docs/bloat.rb, test/project/docs_checks_test.rb, example]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions]
---

# Automated zero-bloat public surface lint and starter hero visual polish

## Context

Without an automated gate, each release silently appends more text to existing table cells, intro paragraphs, and READMEs. Separately, 12 of the 14 starter homepages lack a hero visual, and 13 starter subpages contain 500–884-char prose blocks.

## Decision

1. Add stdlib-only `test/system/docs/bloat.rb` (`<= 150L`) wired into `test/project/docs_checks_test.rb` (executed by `sh script/ci/fast-gate`) to fail on:
   - Internal `adr:modootoday/\d+` references in `README{,.*}.md` and user-facing `docs/{guides,reference}/**/*.md`.
   - Markdown table cells exceeding 320 chars in `README{,.*}.md`, `configuration`, `cli`, `api`, and `rules`.
   - Single non-code prose/bullet lines exceeding 500 chars in `README{,.*}.md` and curated `configuration`, `upgrade`, `agents`, `cli`, `api`, `roadmap`, and `print-academic-and-scale` docs.
   - `README{,.*}.md` exceeding 10,500 chars.
2. In the starter rollout wave after `v2.19.0`, add crisp, lightweight, strict-CSP static SVG hero visuals (`assets/images/hero.svg`, zero `ui-monospace`, `shape-rendering="geometricPrecision"`) to the 12 starters lacking one and break up the 13 long prose blocks into short scannable paragraphs or components.

## Consequences

- Prevents future append-only documentation drift automatically on every push and PR.
- Elevates visual balance across all 14 published starter demos.
