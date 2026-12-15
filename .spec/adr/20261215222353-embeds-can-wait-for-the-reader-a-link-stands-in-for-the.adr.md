---
id: adr:modootoday/20261215222353
title: "Embeds can wait for the reader: a link stands in for the frame until it is selected"
status: active
created: 2026-12-15T22:23:53Z
updated: 2026-12-15T22:24:04Z
rel:
  governs: [_includes/modootoday/markdown]
---

# Embeds can wait for the reader: a link stands in for the frame until it is selected

## Context

`embed:https://… Title` prints a lazy iframe. A lazy frame still loads once it nears the viewport, and the other site can then set cookies and log the visit before the reader has done anything. The design scope of 2026-12-15 lists a consent screen for embeds in P1. Sites under privacy rules want a frame that waits.

Hiding the frame in a closed `<details>` does not settle it: browsers may load a hidden iframe at once instead of lazily. A click-to-load facade does: until the reader acts, nothing from the other site is in the page.

## Decision

- **`modootoday.embed_consent: true`** prints each embed as `div.mt-embed.mt-embed-consent > a.mt-embed-load`. The link points at the embed URL and carries its title; under the title it shows `embed.notice` and the host. It fills the same 16:9 box, so the page does not move when the frame arrives. `modootoday-check` checks the key as a boolean.
- **`content/embed.js`** (an ES module linked only on pages that hold such a link, [[adr:modootoday/20261104053147]]) swaps the link for the iframe on click, with the same attributes as the default frame, and moves focus to it.
- **Without JavaScript** the link opens the source address; the content stays reachable.
- **Off by default.** A site that has no consent duty keeps the frame. Turning it on is the site's choice; the default may change in a major version.
- **`embed.notice`** is a new catalog string in all 23 languages, written as a sentence followed by "Source:" and the host, so no language needs the host inside a sentence.

## Consequences

- A site with the switch on sends nothing to the embedded site until the reader selects the embed.
- The figure sheet grows to about 1.1 KB gzip; its cap moves from 1024 to 1280 B. The module is under 0.4 KB with a 512 B cap.
- The default output and the documented parts of `.mt-embed` do not change.
