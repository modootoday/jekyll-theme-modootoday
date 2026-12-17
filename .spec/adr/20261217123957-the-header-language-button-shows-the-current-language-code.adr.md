---
id: adr:modootoday/20261217123957
title: The header language button shows the current language code and search shows its slash shortcut
status: active
created: 2026-12-17T12:39:57Z
updated: 2026-12-17T17:00:00Z
rel:
  governs: [_includes/modootoday/lang-switch.html]
---

# The header language button shows the current language code and search shows its slash shortcut

## Context

The header language switcher was a globe icon only: sighted readers saw no current language until they opened the menu (audit L28; WCAG 3.2.4, 2.4.6). The header search supported the "/" and Ctrl/Cmd+K shortcuts (`chrome/search-keys.js`) without showing them (L37).

## Decision

- The language button prints the current language's code in capitals (the part before any "-": EN, KO, JA, ZH) beside the globe, `aria-hidden`, and the button's accessible name starts with the same code ("EN, Language: English"), so the name contains the visible text as axe's label-content-name-mismatch reads it (WCAG 2.5.3); a code in parentheses at the end failed that check.
- The header search prints `<kbd class="mt-search-kbd" aria-hidden="true">/</kbd>`, shown from 48rem under a fine pointer while the box is empty and has no focus. The shortcut stays as it was: it is ignored while typing in a field, and `aria-keyshortcuts` announces it.

## Consequences

The language button is a little wider. The "/" hint costs one element per page and appears only where a keyboard is likely; the search recipe documents it.
