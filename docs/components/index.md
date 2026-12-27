---
nav_order: 0
layout: examples
zoom: true
title: Components
description: Every component with the Markdown that produces it and the live result.
schema: {faq: auto}
examples: [badge, kbd, loading, progress, callout, callout-content, code, code-titles, filetree, quote, embed, figure, gallery, widget, chart, params, table, accordion, details, faq, steps, steps-headings, tabs, timeline, timeline-list, cards, cards-3, cards-4, buttons, contributors, install, linkcards, pricing, push, split, subscribe]
sections:
  - group-text
  - badge
  - anchor
  - kbd
  - lists
  - loading
  - progress
  - badge-legend
  - group-blocks
  - callout
  - callout-content
  - code
  - code-titles
  - {c: filetree, name: filetree}
  - {c: quote, name: quote}
  - group-media
  - embed
  - figure
  - {c: gallery, name: gallery}
  - {c: widget, name: widget, widget: x-counter, props: {start: 3, label: Count}}
  - group-data
  - {c: chart, name: chart, type: bar}
  - filter
  - {c: params, name: params}
  - table
  - group-disclosure
  - {c: accordion, name: accordion}
  - {c: details, name: details}
  - {c: faq, name: faq, exclusive: true}
  - {c: steps, name: steps}
  - {c: steps, name: steps-headings}
  - {c: tabs, name: tabs}
  - {c: timeline, name: timeline}
  - {c: timeline, name: timeline-list}
  - group-sections
  - {c: cta, name: buttons}
  - {c: features, name: cards, cols: 2, badge: bottom}
  - {c: features, name: cards-3, cols: 3, reveal: true}
  - {c: features, name: cards-4, cols: 4}
  - {c: contributors, name: contributors}
  - {c: install, name: install}
  - {c: linkcards, name: linkcards}
  - {c: pricing, name: pricing, recommended: 2}
  - {c: push, name: push}
  - {c: split, name: split, visual: split-demo, decor: decor-demo, tag: "Illustration", side: start, ratio: "5:7", label: "A screen with a heading, two lines of text and a button"}
  - {c: subscribe, name: subscribe, bleed: true}
  - group-chrome
  - breadcrumb-toc
  - icons
  - language-switcher
  - nav
  - posts
  - pagination
  - search
  - theme-toggle
last_modified_at: 2026-12-27T09:26:18+00:00
---
# Components

Each component is ordinary Markdown. Every example below shows the Markdown source and then the live result the theme renders from that same source, in the light or dark scheme you are using. Copy a source block into your page to get the same result. On github.com each one falls back to the plain element.

Components are grouped by purpose, from text and inline marks to the site chrome, and sorted A-Z by their English title inside each group. Every language uses the same order.

[Open the kitchen sink](kitchen-sink.md) [Configuration](../guides/configuration.md)

## Text and inline

Styles for running text and for short marks inside a paragraph.

## Badges

`status:available` Code spans with a known prefix become badges: status (available, partial, planned) and tag. A status badge shows a colored dot before its label; the dot is drawn by CSS, so screen readers read only the label, and it stays visible in forced colors.

`status:available` `status:partial` `status:planned`

`tag:beta`

## Heading anchors

`status:available` With `modootoday.heading_anchors: true`, every `##` and `###` heading of a doc or post ends with a link to itself, so a reader can copy the address of one section. It shows when the pointer is over the heading or the link has keyboard focus, and always on touch screens. Hover over the headings of this page to see it. Headings in component sections keep their own behavior, and no script is involved.

```yaml
modootoday:
  heading_anchors: true
```

## Keyboard keys

`status:available` A code span that starts with kbd and a colon becomes keyboard keys. Join keys with `+` and no spaces.

Open search with `kbd:Ctrl+K`, or press `kbd:/`.

## Lists

`status:available` With `modootoday.lists` in `_config.yml`, plain sections and pages get two list styles. `link_chips: true` turns a list whose every item is one link into a row of chips; `titled_items: true` gives an item that starts with a bold title and a colon its own title and separator. `hero: {checks: true}` turns the first list in the hero into a row of check marks, as above. Lists in component sections keep their own style.

- [Install](../guides/install.md)
- [Configuration](../guides/configuration.md)
- [Accessibility](../guides/accessibility.md)

Items with a title:

- **Chips**: a list of links only
- **Titled items**: a bold title, a colon, then the text

## Loading and skeletons

`status:available` Code spans that start with loading or skeleton and a colon become a spinner, a thin top bar or a placeholder (text, card, image, avatar, row). Each one has `role="status"` and a Loading label for screen readers, and the motion stops when the reader asks for reduced motion. Their styles are an optional stylesheet that only pages using them load.

`loading:spinner`

`skeleton:avatar`
`skeleton:text`
`skeleton:card`

## Progress

`status:available` A code span that starts with progress and a colon, followed by a whole number from 0 to 100, becomes a labelled progress bar with the value as text.

Translation `progress:60`

## Status legend

| Badge | Meaning |
|---|---|
| `status:available` | shipped and stable |
| `status:partial` | works with known limits |
| `status:planned` | on the roadmap |

## Blocks

Blocks that stand on their own between paragraphs.

## Alerts

`status:available` A GitHub alert becomes a callout with a localized title. Five types: note, tip, important, warning and caution. Screen readers announce each one as a note (`role="note"`).

> [!NOTE]
> Useful information that users should know, even when skimming.

> [!TIP]
> Helpful advice for doing things better or more easily.

> [!IMPORTANT]
> Key information users need to know to achieve their goal.

> [!WARNING]
> Urgent info that needs immediate user attention to avoid problems.

> [!CAUTION]
> Advises about risks or negative outcomes of certain actions.

## Alerts with content

An alert can hold lists and code. Leave nothing after the marker on its line.

> [!TIP]
> Before you publish:
>
> - run `modootoday-check`
> - preview with `bundle exec jekyll serve`

## Code blocks

`status:available` Fenced code blocks are highlighted and get a copy button, an icon at the top end of the block (in the title bar when the block has a `file:` title), which says "Copied" to screen readers once the code is on the clipboard. A long line scrolls, and the block can be reached with the keyboard.

```ruby
Jekyll::Hooks.register :site, :post_write do |site|
  puts "Built #{site.pages.size} pages"
end
```

## Code titles and diffs

`status:available` A line holding only a code span that starts with file and a colon, right before a fenced block, becomes the block's title bar. A `diff` block tints added and removed lines and keeps the plus and minus signs.

`file:_config.yml`

```yaml
theme: jekyll-theme-modootoday
```

```diff
- remote_theme: old/theme
+ theme: jekyll-theme-modootoday
```

## File tree

`status:available` In a `c: filetree` section, a nested list draws a folder tree. Items that hold a nested list are folders. Set `collapse: true` in `sections:` to fold folders with native `<details><summary>` (zero JavaScript, strict CSP safe); add `open: true` to start them expanded.

- docs
  - _config.yml
  - index.md
  - ko
    - index.md

## Quote

`status:available` In a `c: quote` section, a quote whose last line starts with an em dash gets that line as its attribution.

> The docs read well on github.com and on the site.
>
> — A theme user

## Media

Images, figures, diagrams, embedded frames and widgets.

## Embeds

`status:available` A paragraph holding only a code span that starts with embed and a colon, then an https URL and an optional title, becomes a lazy 16:9 frame that keeps its space while it loads. With `embed_consent: true` in the site settings, it shows a link naming the other site instead, and the frame loads only when the reader selects it (see [Configuration](../guides/configuration.md)).

`embed:https://modootoday.github.io/jekyll-theme-modootoday/assets/images/sample.svg Sample page drawing`

## Figure

`status:available` A paragraph with only an image, followed by a paragraph with only *emphasis*, becomes a figure with a caption. Alt text is required.

![A Markdown source on the left becomes a styled page on the right](../assets/images/sample.svg)

*Markdown on the left, the rendered page on the right.*

With `zoom: true` in front matter, or `modootoday.zoom: true` for the whole site, a photo or screenshot alone in its paragraph opens larger when selected (an image with empty alt text is decorative and stays as it is), in a popover that Esc, Close or a click outside closes. It needs no script; in a browser without popovers it stays a plain image.

![A sunlit room with a plant and an armchair](../assets/images/gallery/room.webp)

*Select the photo to see it larger.*

## Gallery

`status:available` In a `c: gallery` section, a list of images becomes a thumbnail grid. Each thumbnail opens a full-size view without JavaScript. Every image needs alt text.

- ![A sunlit room with a plant and an armchair](../assets/images/gallery/room.webp)
- ![Pink sand dunes under a low sun](../assets/images/gallery/dunes.webp)
- ![Tropical leaves around a still pond](../assets/images/gallery/leaves.webp)
- ![A wooden pier on a mountain lake](../assets/images/news/travel-sm.webp)
- ![Wind turbines and solar panels on green hills](../assets/images/news/energy-sm.webp)
- ![Fanned swatches in cream, violet and coral](../assets/images/projects/brand.webp)

## Widget

`status:available` In a `c: widget` section, the custom element named by `widget:` (registered with `element:` in `modootoday.scripts`) follows the heading, with `props` as JSON in `data-props`. The section text is its fallback, shown until the element runs; the site's module loads only on pages that contain the element.

A counter that starts at 3. Readers without JavaScript see this sentence instead.

## Data

Tables and charts, and the tools that help read them.

## Chart

`status:available` In a `c: chart` section, or after a line holding only `chart:bar` when `modootoday.chart.enabled` is on, a table becomes a chart figure. The table stays the chart's text: with `modootoday.chart.src` the site's Chart.js draws the chart and the table folds under it, otherwise readers see the table; an emphasis-only line after it is the caption.

| Quarter | Docs | Blog |
|---|---|---|
| Q1 | 4,160 | 2,030 |
| Q2 | 5,270 | 2,770 |
| Q3 | 5,910 | 3,120 |

*Visits per quarter*

## Filter

`status:available` `filter: true` on a `sections:` item puts a search field above the first list or table of that section: only the items that contain every word typed stay, and a count says how many are shown. `filter: {facet: 2}` also adds a button for each value in the table's second column, after an All button that shows every row. On a page without `sections:`, set `filter:` in its front matter; on a directory page, `filter_text: true`. Without JavaScript every item stays visible. See the [submit page of the marketplace starter](https://modootoday.github.io/jekyll-theme-modootoday-marketplace-starter/submit/) and the [Search recipe](../recipes/search.md).

## Parameter table

`status:available` In a `c: params` section, a table lists options: name, type, default, description. A cell holding only `required` shows a Required badge.

| Name | Type | Default | Description |
|---|---|---|---|
| `title` | string | `required` | Page title |
| `cols` | number | 2 | Card columns |

## Tables

`status:available` Every table sits in a scroll box (`div.mt-table`) that the theme adds when it renders the page. Tables of two or three columns wrap their cells, but each column stays at least 5rem wide (the last one 9rem) and the box scrolls past that; a word or code span breaks only when it is longer than its column. Tables of four or more columns get about 9rem per column, scroll, and keep the first column in view. Code in the first column and right- or center-aligned cells never break, and a shade at an edge, with the content fading there in browsers that support scroll-driven animations, shows there is more to scroll.

Below 40rem, `c: params` tables stack: each row becomes a block and each cell is labelled with its column name. Any other table stacks the same way by its shape, so a page stacks the same tables in every language: every table of three or more columns, and a two-column table when a word or code span in it would make the box scroll. So a page needs no markup for narrow screens.

Three classes are hooks for tables a site writes in its own layouts or includes, outside page bodies:

```text
table.mt-table--stack  rows become labelled blocks below 40rem
table.mt-table--dl     two columns: each key above its value below 40rem
table.mt-table--fixed  equal columns that wrap anywhere, for comparison grids
```

A page body cannot set them: a kramdown attribute list (`{: .mt-table--stack}`) is kramdown-only, GitHub shows it as text, and `modootoday-check` reports it. The stacked forms need JavaScript; without it the table scrolls. `mt-table--fixed` keeps a table from stacking.

| Key | Default | Description |
|---|---|---|
| `color_scheme` | `auto` | follow the OS or force light or dark |
| `badges` | `true` | turn status code spans into badges |

## Disclosure and sequence

Content that opens on request or reads in order.

## Accordion

`status:available` In a `c: accordion` section, each `###` heading becomes a button that shows or hides the content under it (`aria-expanded`). Enter or Space toggles it. Set `exclusive: true` to keep one panel open in that section, or `exclusive: <group>` to share the mutual-exclusion group across multiple accordion sections on the page (`data-accordion-exclusive`). Without JavaScript every answer stays visible.

### Does it work without JavaScript?

Yes. Every answer stays visible under its question.

### Can an answer hold code?

```sh
bundle exec jekyll serve
```

## Details

`status:available` In a `c: details` section, each `###` heading becomes a native disclosure. It opens and closes without JavaScript. With `exclusive: true` on the section, its items share one name, so opening one closes the one that was open; the FAQ below uses it. Pass a group string (`exclusive: <group>`) to share one `name="mt-x-<group>"` across multiple `c: details` or `c: faq` sections. Where the browser can animate to an automatic height, an item eases open, unless the reader asks for reduced motion.

### What does it need?

Nothing but the browser.

## FAQ

`status:available` A `c: faq` section works like details. With `schema: {faq: auto}`, which this page sets, its questions and answers also become the page's FAQPage structured data (see [Structured data](../guides/structured-data.md)).

### Is the theme free?

Yes, under the MIT license.

### Does it run on GitHub Pages?

Yes, with the github-pages gem.

## Steps

`status:available` In a `c: steps` section, an ordered list becomes numbered steps.

1. Add the theme to `_config.yml`.
2. Write `index.md` in plain Markdown.
3. Run `bundle exec jekyll build`.

## Steps as headings

Use `###` headings instead of a list when a step needs more than one line.

### Add the theme

Add `remote_theme` and the plugin.

### Publish

Push to `main` and turn on GitHub Pages.

## Tabs

`status:available` In a `c: tabs` section, each `###` heading followed by a code block becomes a tab. Use at least two. Keyboard: arrow keys move between tabs, and Home and End jump to the first and last. Without JavaScript every block stays visible under its heading. Give tab groups the same key with `group:`, such as `{c: tabs, name: install, group: os}`, and selecting a tab in one selects the tab of that name in the others on the page. With `modootoday.tabs_sync: page`, groups with the same tab names switch together without a key; with `true`, the reader's pick is also remembered on later pages (only the tab name is kept, in the browser's local storage, per site path). A remembered tab is restored once the page's script runs, so the first tab can show for a moment before it.

### macOS

```sh
brew install ruby
```

### Linux

```sh
sudo apt install ruby-full
```

## Timeline

`status:available` In a `c: timeline` section, `###` headings become points on a line.

### Build

Alerts, sections, cards and tabs.

### Check

Theme toggle, breadcrumb and table of contents.

## Timeline as a list

An ordered list works too.

1. Install: alerts, sections and cards.
2. Write: design tokens and navigation.
3. Check: theme toggle and steps.

## Page sections

Bands that build a landing page from `sections:` items and the hero.

## Buttons

`status:available` A paragraph that holds only links becomes buttons. The first link is the primary one. It works in the hero (before the first `##`) and in a `c: cta` section. Below 30rem the hero gives each action its own row on the start edge, and a long word in a hero title breaks with a hyphen by the rules of the page's language.

[Get started](../guides/install.md) [Read the configuration](../guides/configuration.md)

## Cards

`status:available` In a `c: features` section, each list item that starts with **bold** text becomes a card. The bold text is the card title; one separator after it (` — `, `: ` or the full-width `：`) is not shown, and colons later in the text stay. `cols: 2`, `cols: 3` or `cols: 4` sets the grid by the width of the section, not the screen: a column is added only when every card can stay at least 16rem wide. One column below 33rem, two from 33rem, `cols: 3` three across from 50rem and `cols: 4` four across from 67rem. In two columns, an odd last card of `cols: 3` spans the row. So in a text column like this one, `cols: 3` is two cards and one full-width card and `cols: 4` stays two by two; in a wider section, such as the docs home on a wide screen, `cols: 3` is three across.

- **Plain Markdown** — Pages read well on github.com too.
- **With a badge** — Cards can carry status. `status:available`

With `badge: bottom`, a status badge at the end of an item sits at the card's bottom edge, so badges line up across a row.

## Cards in 3 columns

The same list with `cols: 3`. With `reveal: true`, the section fades in as it scrolls into view, only in browsers with scroll-driven animations and when the reader allows motion; elsewhere it is shown as is, with no script.

- **Alerts** — Five alert types.
- **Tabs** — Accessible code tabs.
- **Search** — Client-side search.

## Cards in 4 columns

The same idea with `cols: 4`: two by two in this text column, four across in a section 67rem wide or more.

- **Alerts** — Five alert types.
- **Tabs** — Accessible code tabs.
- **Search** — Client-side search.
- **Cards** — Grids of two to four columns.

## Contributors

`status:available` A `c: contributors` section renders build-time repository figures and a contributor list from `_data/contributors.yml` (or `.json`, or a custom `data:` name) and falls back to `site.github` metadata. It emits zero client JavaScript and makes zero runtime network calls. Optional keys: `figures: false`, `limit:`, and `cols: 2|3|4`. URLs accept only `http://`, `https://`, or single-slash site paths; `modootoday-check` validates required fields and schemes.

People and numbers from the last build.

## Install

`status:available` A `c: install` section prints its text, an Install button and a hint. The button stays hidden until the browser offers to install the site, and it opens the browser's own dialog only when it is clicked; the hint covers browsers that install from their menu or share sheet. Inside the installed app the section hides. It needs `modootoday.pwa.enabled: true`, which this site has: in Chrome and Edge the button appears here, and other browsers show the hint. See [Installable site](../recipes/pwa.md#installing).

Keep these docs on your home screen and read them offline.

## Link cards

`status:available` In a `c: linkcards` section, list items that start with a link become cards. The whole card is the link target.

- [Install](../guides/install.md) — Add the theme to a site.
- [Configuration](../guides/configuration.md) — Every setting in one place.

## Pricing

`status:available` In a `c: pricing` section, each `###` heading is a plan with a price, a feature list and a link. The `recommended` parameter marks one plan with a Recommended label.

### Free

**$0**

- One site

[Start the Free plan](#)

### Team

**$12**

- Ten sites
- Support

[Choose Team](#)

## Push notifications

`status:available` A `c: push` section renders its text, an opt-in notification toggle button, a live status message, and an unsupported-browser hint. The button stays hidden until the browser supports `PushManager` and `modootoday.pwa.push` (`vapid_public_key` and `subscribe_url`) is configured with `modootoday.pwa.enabled: true`. Permission is requested only when the reader clicks the button, and zero network requests are made on load. See [Installable site](../recipes/pwa.md#web-push).

Receive release alerts in your browser.

## Split

`status:available` A `c: split` section puts its text and a picture side by side, both starting at the top, once the section itself is 56rem wide, and stacks them in a narrower column (a docs text column beside a sidebar or a table of contents, too). A split hero's title scales with the section. The picture is the `visual:` include; `side: start` moves it to the start side and `ratio: "5:7"` gives it the wider column. Any other key on the item, such as `label:` here, reaches the include as `include.section.label`. The picture here is an illustration: a `figure` with `class="mt-illustration"`, `role="img"` and an `aria-label`, plus an `.mt-illustration-tag` badge whose text is also in the label. `decor: decor-demo` adds the dots in the top corner as an `aria-hidden` ornament. The hero takes the same form: `hero: {c: split, visual: <name>, side: start, ratio: "5:7"}` puts the title, lead, check row and buttons in the text column and the include beside them.

`visual: code` on a `c: split` section or a split hero needs no include: the first fenced code block in that section, with its `file:` title if it has one, moves into the visual column and keeps the code styles and the copy button. `chrome: terminal` (its own small sheet, linked only where used) adds a border and a decorative bar that screen readers skip. Anywhere else, `visual: code` still means your site's `sections/code.html` include under `_includes/`.

Text on one side, the picture on the other.

## Subscribe

`status:available` A `c: subscribe` section prints its text and an email form that posts to the address in `modootoday.subscribe.action`. Without that setting it shows only the text. Here the item also has `bleed: true`: any section item or `hero:` can take it to get a full-width background band in `--mt-bleed-bg` (default the muted surface) while its content keeps the reading column, and `bleed: wide` also widens the content up to the container width. With a sidebar or table of contents the band stays inside the main column.

Get one email when a release ships.

## Site chrome

The parts every page shares, which the layouts add without any Markdown in the page.

## Breadcrumb and table of contents

`status:available` Doc pages get a breadcrumb from the URL, and a table of contents from the `##` and `###` headings: at the side on wide screens and in a folding box on narrow ones. Both are added by the layout, so there is no source to write. Leave out `breadcrumb` or `toc` from `components` to turn them off, or set `toc: false` on one page; on a page with a sidebar, the text column then also takes the contents column's space from 80rem, as the home page does. With JavaScript, the list marks the section you are reading as you scroll; without it, the list is plain links. The mark has no setting of its own: it comes with the list, and leaving `toc` out of `components` or setting `toc: false` also drops its small script. The result is at the top and side of this page.

```yaml
modootoday:
  components: [callout, badge, hero, cta, card, tabs, code-copy, nav, pagination, theme-toggle]
```

## Icons and logo

`status:available` The theme draws its icons (globe, sun and moon, search, alert types, copy, edit, previous and next, external link, breadcrumb arrows) as inline SVG in `currentColor`, so they follow the light or dark scheme and need no extra requests. Icons are hidden from screen readers; each icon-only button has its own name. Arrows that point a direction flip in right-to-left pages. Set `logo` to put the modootoday mark (or your own image) before the site title, and `favicon` to add the matching browser icons. The result is the header and footer of this page.

```yaml
modootoday:
  logo: brand        # brand | /assets/img/logo.svg
  favicon: brand     # brand | /favicon.ico
```

## Language switcher

`status:available` With `languages:` and `language_switcher: header`, the header gets a globe button that opens a list of languages. It stays the same width however many languages you add. Each language is named in its own language, and the current one has `aria-current`. Esc closes the list. The result is the globe in the header of this page.

```yaml
modootoday:
  languages: [en, ko, ja]
  language_switcher: header
```

## Navigation

`status:available` The header menu comes from `_data/nav/main.yml`. An entry with `items:` becomes a dropdown group on wide screens, and narrow screens get a menu button. Esc closes an open menu. The result is the header of this page.

```yaml
- {title: Install, url: /install/}
- {title: Components, url: /components/}
- title: More
  items:
    - {title: Public API, url: /api/}
```

## Posts and archives

`status:available` `layout: post` shows the date, author and tags (`p.mt-post-meta`).

```yaml
---
layout: post
title: Hello
date: 2026-10-30
author: Won
tags: [release]
---
```

## Previous and next

`status:available` Pages listed in the nav get previous and next links in nav order. Set `pagination: false` in front matter to hide them. Below 30rem the two links stack, so a long title is not split into a narrow half column. The result is at the bottom of this page.

```yaml
---
title: Components
pagination: false
---
```

## Search

`status:available` Client-side search over a `search.json` file, in the header (a `<search>` landmark). Press `kbd:Ctrl+K` or `kbd:/` to focus it. Add a `search.json` file at the site root to turn it on: copy [the one this site uses](https://github.com/modootoday/jekyll-theme-modootoday/blob/main/docs/search.json). The result is the search box in the header of this page.

## Theme toggle

`status:available` The header button switches between light and dark and remembers the choice. Use `color_scheme` to fix one scheme. The result is the button in the header of this page.

```yaml
modootoday:
  color_scheme: auto   # auto | light | dark
```
