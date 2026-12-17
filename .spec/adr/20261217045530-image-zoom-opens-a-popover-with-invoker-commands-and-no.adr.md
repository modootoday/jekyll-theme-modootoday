---
id: adr:modootoday/20261217045530
title: Image zoom opens a popover with invoker commands and no script, opt in
status: active
created: 2026-12-17T04:55:30Z
updated: 2026-12-17T06:00:00Z
rel:
  governs: [_includes/modootoday/markdown/figures/zoom.html, _includes/modootoday/markdown/components.html, _sass/modootoday/media/_zoom-popover.scss]
---

# Image zoom opens a popover with invoker commands and no script, opt in

## Context

Candidate 9 of [[research:modootoday/20261216220134]] (section 4.2): screenshots in docs and posts are often shown smaller than they were taken, and readers want to see them at full size. The usual lightbox is a script, which the strict CSP allows only as a theme module. The platform now covers it: `popover` is Baseline since 2025-01-27, invoker commands (`commandfor`, `command`) since 2025-12-12, and `@starting-style` since 2024-08-06 (web-features 3.50.0, research section 2.8). A popover opened by a button gets Esc and outside-click closing, top-layer stacking and focus return from the browser.

## Decision

- **Opt in.** `modootoday.zoom: true` turns it on for the site; front matter `zoom: true` or `zoom: false` sets one page and wins. Off by default, so sites build byte for byte as before. It runs in the figure step of the doc pipeline (doc, post and reference layouts), so a `components:` list without `figure` turns it off, and the checker warns when the setting is on but the list leaves `figure` out.
- **Which images.** A raster image with alt text alone in its paragraph, or in a figure with a caption. An image with empty or no alt text, or alt text of only spaces and non-breaking spaces (`&nbsp;`, `&#160;`, U+00A0), is decorative and gets no control (a button around it would have no name, WCAG 4.1.2), whether written inline, reference-style or as raw `<img>`. An `.svg` figure keeps its scroll region; an image inside a link or beside text stays as it is.
- **Markup.** The image moves into `<button class="mt-zoom" commandfor="mt-zoom-<n>" command="show-popover" popovertarget="mt-zoom-<n>" popovertargetaction="show">`, named by `aria-label` "[alt], view larger" (the `zoom.open` label in all 23 catalogs), so the name says what activating it does. The popover `div.mt-zoom-pop[popover]` (inside the figure before its caption, or right after the paragraph) holds a Close button (`command="hide-popover"`, the `gallery.close` label, `autofocus`, so focus moves into the popover when it opens) and the image again with the same alt text, `loading="lazy"`, so it costs nothing until opened. Where both attributes are known, `commandfor` wins; a browser with popovers but no invoker commands uses `popovertarget`.
- **Closing and focus.** Esc, the Close button and a click on the dimmed page close it (popover `auto`); the browser returns focus to the image button.
- **Fallback.** The sheet hides `.mt-zoom-pop` and shows it only under `:popover-open`, a selector a browser without popovers drops, so there the popover never shows. The button gets `visibility: hidden` with its image `visibility: visible`, and a rule whose selector names `:popover-open` (`.mt-zoom:not(:popover-open)`) makes the button visible again and adds the zoom cursor; a browser without popovers drops that rule, so there the button is hidden, which removes it from the Tab order and the accessibility tree, and only the image shows, with its alt text. `@supports selector()` would say this more directly, but it is a syntax error in Ruby Sass 3.7.4.
- **Motion.** A short fade in, from `@starting-style`, only under `prefers-reduced-motion: no-preference`.
- **Look.** A context sheet `media/zoom` (registry row `zoom`, probe `class="mt-zoom"`, Sass part `/media/zoom-popover`, outside `components/` since zoom is a setting of the figure component, not a component of its own), linked only by pages that have a zoomable image. Its cap is 640 B: the unminified Jekyll 4 build measured 537 B gzip.

## Consequences

- In a browser with no popover support the image is a plain image: no Tab stop, no control, no cursor.
- The enlarged image is the same file shown up to 96% of the viewport; there is no separate high-resolution source.
- The image is in the HTML twice. Search engines and the Markdown twins read the source, where it is once.
