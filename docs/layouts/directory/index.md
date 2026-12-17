---
nav_order: 20
title: Directory layouts
description: Card lists for projects, people, jobs, events, sponsors and integrations, with a filter that needs no JavaScript.
last_modified_at: 2026-12-17T02:33:51+00:00
---
# Directory layouts

A directory page is your text followed by a list of cards. The cards come from `items:` in front matter or from a file in `_data`. These layouts load `modootoday-directory.css` only on their own pages and add no JavaScript unless you turn on the text filter.

| Layout | Cards show | Filter by | Structured data | Demo |
|---|---|---|---|---|
| `portfolio` | image, title, text, tags | `tags` | ItemList | [Portfolio](portfolio.md) |
| `team` | round photo, name, role | `group` | ItemList of Person | [Team](team.md) |
| `jobs` | title, location, type | `department` | ItemList | [Jobs](jobs.md) |
| `events` | date tile, title, place, calendar file | none | ItemList of Event | [Events](events.md) |
| `sponsors` | logo, name, tier | `tier` | ItemList | [Sponsors](sponsors.md) |
| `integrations` | logo, name, category, text | `category` | ItemList | [Integrations](integrations.md) |

`layout: directory` is the plain version: set `preset:` to one of the names above, or leave it out for simple cards.

Sites from other themes often give a collection the layout named like it in `defaults`, so `_portfolio/atlas.md` gets `portfolio`. A document with no `items:`, `data:` or `records:` is one item, not a list, so these layouts draw it as the matching detail page: `project` for `portfolio`, `job` for `jobs`, `event` for `events`, and `detail` for the others, with that page's structured data. Collection documents without any layout are written without the theme (jekyll-default-layout sets layouts only for pages and posts); `modootoday-check` warns about them and names the layout to put in `defaults`.

## Front matter

| Key | Use |
|---|---|
| `items` | The cards: `title` or `name`, `url`, `text`, `image`, `alt`, `width`, `height`, and the preset fields below |
| `data` | The name of a `_data` file to read the cards from instead of `items` |
| `records` | A record set from `modootoday.records`; each card links to its record page |
| `preset` | On `layout: directory`, one of the layout names above. Not the site-wide `modootoday.preset`, which picks a look (see [Presets](../../guides/customize.md#presets)) |
| `filter` | `false` hides the filter buttons; another field name filters by that field |
| `filter_text` | `true` adds a search field that narrows the cards as you type |

## Items

```yaml
---
layout: team
items:
  - {name: Ada Kim, role: Founder, group: Leadership, image: /assets/ada.jpg, alt: "", url: /about/ada/}
  - {name: Ben Ito, role: Designer, group: Design}
---
```

Each item needs `title` or `name`. All items take `url`, `text`, `image`, `alt`, `width` and `height`; give `alt: ""` when the photo only repeats the name. Preset fields:

- `team`: `role`, `group`
- `jobs`: `department`, `location`, `type`
- `events`: `date` (required, `YYYY-MM-DD HH:MM`), `end`, `location`, `online: true` for an online event (then `url` is where it happens). A `date` with a time shows the start and end times (`HH:MM`, as written; add an offset such as `+0900` to fix the time zone in the structured data) before the place
- `sponsors`: `tier`
- `integrations`: `category`
- `portfolio`: `tags` (a list)

To share a list between pages, put it in `_data/team.yml` and write `data: team` instead of `items:`. To give each item its own page as well, declare a record set and write `records: <set>`: every card then links to its record page (see [Generated pages](../../recipes/generated-pages.md)).

## Filter

When the filter field has two or more values, a row of buttons appears above the cards. It is a group of radio buttons, so it works with the keyboard and screen readers announce the choice. Up to 12 values are shown. Set `filter: false` to hide it, or `filter: <field>` to filter by another field. In browsers without `:has()` every card stays visible.

Set `filter_text: true` to add a search field above the cards as well. It shows only the cards that contain every word typed and counts them, next to the field filter; it needs JavaScript, and without it every card stays visible.

## Events

Each event links to an `.ics` file built into the page, so visitors can add it to their calendar without a server. Dates use the site's `timezone`.
