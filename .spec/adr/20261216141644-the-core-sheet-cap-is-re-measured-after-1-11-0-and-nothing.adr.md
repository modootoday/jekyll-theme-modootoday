---
id: adr:modootoday/20261216141644
title: The core sheet cap is re-measured after 1.11.0 and nothing leaves core
status: active
created: 2026-12-16T14:16:44Z
updated: 2026-12-16T14:17:02Z
rel:
  governs: [_includes/modootoday/assets/registry.html]
---

# The core sheet cap is re-measured after 1.11.0 and nothing leaves core

## Context

The core sheet's cap is 4,608 bytes gzip: 4,116 measured on 2026-11-04 plus 10%, rounded up to 128 ([[adr:modootoday/20261104053146]], [[adr:modootoday/20261104053143]]). After 1.11.0 it measures 4,551 bytes in the budget test, 98.8% of the cap, so the next rule that core needs would fail the build. 1.10.0 measured about 4,330 bytes; 1.11.0 added about 210: the color inputs and the more-contrast block ([[adr:modootoday/20261215152921]]), the one focus ring, and the cross-document view transition. Each of these applies to every page: the tokens, the reader's contrast setting, focus on any link and the move between any two pages.

## Decision

- **Nothing leaves core.** Every rule 1.11.0 added meets the core test of [[adr:modootoday/20261104053143]] (used by at least 90% of pages). A separate sheet for them would add a render-blocking request to every page to save bytes that every page needs anyway.
- **The cap is measured again with the same formula**: 4,551 plus 10%, rounded up to 128, is 5,120 bytes gzip.
- **What may import into core is unchanged.** `test/theme/assets/core_sheet_test.rb` keeps its allow-list, so a new component still cannot reach core without its own record.
- **Presets stay out of core.** A preset is one sheet linked after the theme's sheets ([[adr:modootoday/20261215225612]]), and each has its own cap.

## Consequences

- Core has about 570 bytes of room again, about two releases at the 1.11.0 rate.
- The page-type limits, which are sums of caps, rise by 512 bytes for every page type. The 8 KiB CSS guide target still warns where a page type passes it.
- The next re-measure also needs a record, so core growth stays visible in the history.
