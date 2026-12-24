---
id: adr:modootoday/20261216141824
title: Code line marks and script-free tabs stay out of 1.x
status: active
created: 2026-12-16T14:18:24Z
updated: 2026-12-24T00:25:00Z
rel:
  governs: [RULES.md]
---

# Code line marks and script-free tabs stay out of 1.x

## Context

Two code-block items were kept open from the 2026 design review: marking lines inside a fenced block, and language tabs that switch without a script. Both have to keep page bodies plain GitHub Flavored Markdown (`RULES.md`), build on the GitHub Pages stack, work under the strict CSP (no inline styles), and keep the documented tabs markup (`c: tabs`, `data-tabs`, [[adr:modootoday/20261215210220]]).

Tried on the GitHub Pages stack (kramdown 1.x with the GFM parser and Rouge):

- An info string with a space, such as `js 2-4` or `js {2-4}`, ends the fenced block: the whole block becomes a paragraph of inline code.
- An info string without a space, such as `js:2-4`, keeps the block but names an unknown language, so Rouge does not highlight it. GitHub's own preview reads it the same way.
- Rouge prints a token that spans lines (a block comment, a template string) as one `span`. Wrapping each line in its own element would split those spans, so the highlighted HTML would have to be re-balanced line by line. That needs a Ruby plugin, which GitHub Pages does not run, or a Liquid parser of the highlighted HTML.

## Decision

- **No line marks in 1.x.** GFM has no place for the marked lines that survives the GitHub Pages parser and keeps highlighting. A front matter list per block, or a CSS-only band of gradients, would add syntax outside the Markdown rules or bytes to every code page for a rare need. A change is shown with a ```` ```diff ```` block, whose added and removed lines the code sheet already paints as full-width bands (`_sass/modootoday/components/content/_code.scss`).
- **Tabs keep their script.** Without the script the `c: tabs` section already shows every block in order under its `###` name, which is readable and printable. A script-free switch needs radio inputs or exclusive `details` in place of the documented `data-tabs` markup. `details` with a shared name ([[adr:modootoday/20261215210220]]) is a disclosure, not a tab list: it lacks the arrow-key, Home and End behavior of the WAI-ARIA tabs pattern, and it would change the markup that sites style.
- Both are reconsidered in 2.0, when the markup contract can change, or when the GitHub Pages stack can carry a code-block attribute.

## Consequences

- No new syntax or bytes. The deferred list in the design plan closes with this record.
- A site that needs marked lines can use a `diff` block, or shadow the code include and add a plugin on its own Jekyll 4 build.

## Re-evaluation (2026-12-24 — `v2.0.0`)

Re-verified for `v2.0.0`: classic GitHub Pages (`kramdown` 1.x + `Rouge`) still breaks space-separated info strings (`js 2-4`, `js {2-4}`), fails highlighting on `js:2-4`, and splits multi-line token `<span>`s without a Ruby plugin (disallowed on Track A). Script-free `<details name="...">` still lacks WAI-ARIA `tabs` Arrow/Home/End keyboard semantics. `v2.0.0` explicitly retains ```` ```diff ```` blocks and progressive `tabs.js` (also updating the code partial path above to `_sass/modootoday/components/content/_code.scss`).
