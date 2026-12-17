---
id: adr:modootoday/20261217045130
title: Tab groups with the same names switch together and the choice is remembered
status: active
created: 2026-12-17T04:51:30Z
updated: 2026-12-17T04:51:30Z
rel:
  governs: [assets/js/modootoday/structure/tabs.js, _includes/modootoday/markdown/sections.html]
---

# Tab groups with the same names switch together and the choice is remembered

## Context

Candidate 1 of [[research:modootoday/20261216220134]] (section 4.2): a docs page often shows the same choice several times, such as one `c: tabs` section per install step with `macOS` and `Linux` tabs. Today each group starts on its first tab and forgets the reader's pick, so a Linux reader selects Linux once per group and again on every page. Docusaurus (`groupId`) and Starlight (`syncKey`) sync tab groups by an explicit key; the theme's tabs are built from plain `###` headings, so the tab names are already a key that needs no authoring.

## Decision

- **Which groups sync.** On one page, tab groups switch together when they share a key: the section item's `group:` (`{c: tabs, name: install, group: os}`, printed as `data-tabs-group`), or else the sorted set of tab names. Selecting a tab, by pointer or by the arrow, Home and End keys, selects the tab of the same name in every group with that key; a group without that name keeps its tab.
- **Remembered.** The selected name is kept in `localStorage` under `mt-tabs:<key>`, and a group with that key opens on it on later pages and visits. Reading and writing are wrapped in `try`, so a browser that blocks storage (privacy modes, an opaque origin, a full quota) syncs on the page only. Only the tab name is stored; nothing leaves the browser.
- **Setting.** `modootoday.tabs_sync`: `true` (default) syncs and remembers, `page` syncs on the page without storage, `false` keeps every group on its own. The two non-default values are printed as `data-tabs-sync` on each tabs section.
- **Scroll.** When other groups change, the selected tab stays at the same place on screen (`scrollBy` by the shift), because a panel above it may change height.
- **No script, no change.** Without JavaScript every code block stays visible under its heading, as before. The tab, tabpanel and keyboard model of the WAI-ARIA tabs pattern is unchanged: automatic activation, roving `tabindex`, arrows mirrored for right-to-left pages.

## Consequences

- A returning reader can see a group open on a tab other than the first. The pre-paint style still draws the first tab, so the restored tab replaces it once the module runs (one panel swap, no shift of the content above).
- Two unrelated groups with the same tab names on one site switch together; `group:` with different keys, or `tabs_sync: page` or `false`, separates them.
- A site with its own `_data/components.yml` adds `group` to the `tabs` params to use the key; without it, the checker reports `group:` as an unknown param.
