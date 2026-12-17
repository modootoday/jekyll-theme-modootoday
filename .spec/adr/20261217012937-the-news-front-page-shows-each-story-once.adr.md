---
id: adr:modootoday/20261217012937
title: The news front page shows each story once
status: active
created: 2026-12-17T01:29:37Z
updated: 2026-12-17T01:29:37Z
rel:
  governs: [_includes]
---

# The news front page shows each story once

## Context

The news front page shows the lead story, the secondary stories, the latest list, then one section per category.
Each section listed its category's newest posts, so on a site with few stories every section repeated stories already
shown above it, a third of the width each (audit S16).

## Decision

- A category section shows only stories not already on the page: not the lead, the secondary stories, the latest
  list or an earlier section. It still shows at most four.
- A section with no story left is left out.
- The "more in this section" link shows only when stories of the category remain that the page does not show.

## Consequences

Small newsrooms see fewer, shorter sections on the front page; each story appears once. Section pages
(`category:`) and archives are unchanged.
