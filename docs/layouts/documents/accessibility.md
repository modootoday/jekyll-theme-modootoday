---
nav_order: 3
title: Accessibility statement
description: "This site's accessibility statement, built with the accessibility layout: standard, conformance status, known limitations and how to report a barrier."
layout: accessibility
twin: true
date: 2026-12-17
conformance: {standard: WCAG 2.2, level: AA, status: partial}
assessment: [self]
technologies: [HTML, CSS, WAI-ARIA, JavaScript, SVG]
compatible: [Chrome and other Chromium browsers, Safari]
limitations:
  - {content: Diagrams, reason: "they are images with a short text alternative, which can leave out detail", alternative: "the Markdown version of each page holds the diagram's source text", plan: "longer descriptions for complex diagrams"}
  - {content: Embedded videos, reason: "the player and its captions come from the other site", alternative: "each embed links to its source"}
contact: {url: "https://github.com/modootoday/jekyll-theme-modootoday/issues"}
last_modified_at: 2026-12-17T05:42:25+00:00
---
This page is the statement of this documentation site and the demo of the `accessibility` layout; [Documents](index.md) lists its front matter.

We want everyone to be able to read these docs, with a keyboard, a screen reader, a zoomed screen or high contrast. Every change is checked before release: axe on every page in light and dark mode, Lighthouse accessibility at 100 on sample pages, keyboard and focus checks, and contrast checks of the color tokens. The checks are automated and done by the people who make the theme; no outside audit has been made.

If something on this site gets in your way, open an issue and tell us the page, what you tried and what you use to browse.
