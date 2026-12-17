---
nav_order: 70
title: Accessibility
description: Keyboard use, screen readers, safe areas, touch targets, high contrast and reduced motion.
last_modified_at: 2026-12-17T05:29:34+00:00
---
# Accessibility

The theme aims for WCAG 2.2 AA with no setup. This page lists what it does for readers and the two settings that change it.

## Keyboard

| Key | Where | Action |
|---|---|---|
| `Tab` | any page | the first stop is "Skip to content", which moves focus to the main text (on a doc page, past the sidebar) |
| `/` or `Ctrl`+`K` (`Cmd`+`K` on macOS) | any page with search | focus the search box (`/` is ignored while you type in a field) |
| `↓` `↑` | search results | move between results and back to the box |
| `Esc` | search | leave the results, or clear the box |
| `Esc` | the update and offline notices of an [installable site](../recipes/pwa.md#updates) | close the notice (focus never moves to it) |
| `←` `→` `Home` `End` | tabs | switch tabs; left and right follow the reading direction in right-to-left pages |
| `↓` `↑` `Esc` | language menu, nav "More" menu, page actions | move between items; `Esc` closes and returns focus |
| `Tab` | wide code blocks and tables | a block that scrolls sideways becomes a region you can focus and scroll with the arrow keys. Each has its own name: "Code" or "Table" with the file name, caption or language, else the nearest heading, and a number when two would match |
| `Tab` | headings, with [`heading_anchors`](configuration.md) | each `##` and `###` heading adds one stop: the link to that heading, which shows while it has focus |

On a starter demo with the [showcase](../reference/showcase.md), its links and its hide button come right after "Skip to content"; hiding it moves focus back to "Skip to content".

Focus is always visible. Inside tabs, panels and scroll regions the focus ring is drawn inside the box so it is not clipped. The ring is one outline set by `--mt-focus-color`, `--mt-focus-width` and `--mt-focus-offset`, which your own stylesheet can change (see [Brand tokens](../recipes/brand-tokens.md#three-color-inputs)).

## Screen readers

Landmarks (header, navigation, main, footer), the current page in navigation, breadcrumbs and the language menu (`aria-current`), and labels for icon buttons, code blocks and tables are built in. Labels follow `lang:` in 23 languages (see [Configuration](configuration.md#languages)). Icons are decorative unless they carry a label.

The "On this page" list marks the section you are reading with `aria-current="location"`, so a screen reader says "current location" when it reaches that link. The mark is not announced as it moves, because a reader scrolling the page would otherwise hear every heading go by.

With `heading_anchors: true`, each `##` and `###` heading ends with a link to itself named "Link to section: [heading]". The link sits inside the heading, so a screen reader that reads the heading also reads that name after the text; the link holds only a hidden icon, so the table of contents and region names keep the plain heading text.

The Install button of a `c: install` section is a plain button that appears only when the browser offers to install the site, and it opens the browser's own dialog only when pressed. Once the reader answers, the button hides and focus moves to the hint below it, so it is not lost.

## Phones and tablets

- **Safe areas.** Pages extend under the notch, rounded corners and home indicator, and the header, side padding and footer move clear of them.
- **Touch targets.** On touch screens, links in the header, menus, tabs, copy buttons and pagination are at least 44 px tall, and the search box uses 16 px text so iOS does not zoom. Heading anchor links, which a touch screen cannot reveal by hovering, are always shown there, at least 24 px square.
- **Browser color.** The address bar matches the page background in light and dark mode.

## High contrast and motion

- With Windows high contrast (forced colors), icon buttons and the search box keep visible borders, and heading anchor links take the system link color. The showcase keeps a border around its bar or pill and its links.
- With "reduce motion" turned on, transitions and animations are off.
- When the reader asks the system for more contrast, every site switches to a more-contrast scheme: stronger borders and secondary text, and a focus ring widened to 3px. `modootoday.color: {contrast: more}` turns it on for everyone (see [Brand tokens](../recipes/brand-tokens.md#three-color-inputs)).
- Reduced motion also turns off the crossfade between pages of the site (the cross-document view transition); `modootoday.view_transitions: false` turns it off for everyone.

## Reading progress

With `modootoday.reading_progress: true`, a thin bar in the primary color runs along the top edge of the window and fills as the reader scrolls down the page. It is drawn by CSS alone (a scroll-driven animation), so it adds no element: screen readers do not announce it, and it never takes focus. It shows only on screens and in browsers with scroll-driven animations, and stays empty on a page too short to scroll. It also shows when the reader asks for less motion, because it moves only as the reader scrolls, like the scrollbar. Front matter `reading_progress: false` turns it off on one page.

## Settings

```yaml
modootoday:
  viewport_fit: auto           # default: cover (draw under the notch with safe-area padding)
  theme_color: {light: "#ffffff", dark: "#0a0a0a"}  # or one "#hex", or false
```

| Key | Default | Effect |
|---|---|---|
| `viewport_fit` | `cover` | `auto` keeps the page inside the safe area, letting the browser add the margins |
| `theme_color` | page background | color of the browser bar; one `"#hex"`, `{light, dark}`, or `false` to drop the tags |

Your own CSS can read the insets as `--mt-safe-top`, `--mt-safe-right`, `--mt-safe-bottom` and `--mt-safe-left`.

## Your content

The theme cannot fix the content itself. `modootoday-check` reports the common problems before you publish:

- **Images:** give every image `alt` text that says what it shows (`![Sales doubled in May](chart.png)`). Use empty `alt` only when the image adds nothing; an HTML `<img>` without `alt` is an error.
- **Illustrations and ornaments:** a drawn scene in an include is `<figure class="mt-illustration" role="img" aria-label="…">`; the label says what it shows and repeats any `.mt-illustration-tag` text, because screen readers skip the children of `role=img`. `modootoday-check` reports an `.mt-illustration` without them. Pure decoration goes in `decor:`, which the theme hides from assistive technology.
- **Links:** the text must name the destination, so it makes sense when read alone. Empty links are an error; "click here" or "read more" is a warning. Mention the file type for downloads, for example `[Price list (PDF, 2 MB)](prices.pdf)`.
- **Headings:** the page title is the only `#` heading; start content at `##` and do not skip a level (`##` then `####` is a warning). Screen-reader users jump between headings by level.
- **Tables:** give every table a header row, and introduce it with a sentence or heading that says what it lists.
- **IDs:** an `id` used twice on one page is an error; it breaks anchors and labels.
- **Language:** set `lang:` on every translated page, so screen readers pick the right voice. Right-to-left languages get `dir="rtl"` automatically.

Search results are announced as they appear, and copy buttons announce when the text has been copied.
