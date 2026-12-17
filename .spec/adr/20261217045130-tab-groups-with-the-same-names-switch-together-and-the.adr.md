---
id: adr:modootoday/20261217045130
title: Tab groups with a shared key switch together; names and memory are opt in
status: active
created: 2026-12-17T04:51:30Z
updated: 2026-12-17T06:00:00Z
rel:
  governs: [assets/js/modootoday/structure/tabs.js, _includes/modootoday/markdown/sections.html]
---

# Tab groups with a shared key switch together; names and memory are opt in

## Context

Candidate 1 of [[research:modootoday/20261216220134]] (section 4.2): a docs page often shows the same choice several times, such as one `c: tabs` section per install step with `macOS` and `Linux` tabs. Today each group starts on its first tab and forgets the reader's pick, so a Linux reader selects Linux once per group and again on every page. Docusaurus (`groupId`) and Starlight (`syncKey`) sync tab groups by an explicit key; the theme's tabs are built from plain `###` headings, so the tab names are already a key that needs no authoring.

## Decision

- **A shared key always syncs.** On one page, tab groups whose section items carry the same `group:` (`{c: tabs, name: install, group: os}`, printed as `data-tabs-group`) switch together: selecting a tab, by pointer or by the arrow, Home and End keys, selects the tab of the same name in every group with that key; a group without that name keeps its tab. Writing the key is the author opting in, so no setting is needed.
- **Matching names and memory are opt in.** `modootoday.tabs_sync` (default `false`): `page` also treats the sorted set of tab names as the key of a group without `group:`, so groups with the same names switch together on the page; `true` does the same and keeps the pick. Unrelated groups that happen to share names ("Before" and "After") therefore never switch together unless the site asks for it, and nothing is stored by default.
- **Remembered, per site.** With `true`, the selected name is kept in `localStorage` under `mt-tabs:<base path>:<key>`, and a group with that key opens on it on later pages and visits. The base path comes from `site.baseurl` (printed as `data-tabs-scope`), because project sites on one `github.io` origin share one storage area and must not read each other's picks. Reading and writing are wrapped in `try`, so a browser that blocks storage (privacy modes, an opaque origin, a full quota) syncs on the page only. Only the tab name is stored; nothing leaves the browser.
- **Scroll.** When other groups change, the selected tab stays at the same place on screen (`scrollBy` by the shift), because a panel above it may change height.
- **No script, no change.** Without JavaScript every code block stays visible under its heading, as before. The tab, tabpanel and keyboard model of the WAI-ARIA tabs pattern is unchanged: automatic activation, roving `tabindex`, arrows mirrored for right-to-left pages.

## Consequences

- **Restore shift.** The tabs module is deferred, so a remembered tab replaces the first tab after the first paint: one panel swap inside the group, which can change the group's height and move content below it. Restoring before the first paint would need a blocking inline script, which the strict CSP rules out, or a pre-paint CSS rule per stored name, which the theme cannot write at build time. The docs say a remembered tab can show the first tab for a moment.
- A site with its own `_data/components.yml` adds `group` to the `tabs` params to use the key; without it, the checker reports `group:` as an unknown param.
