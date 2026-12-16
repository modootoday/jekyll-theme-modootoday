---
id: adr:modootoday/20261216135932
title: Chart series follow the color accent
status: active
created: 2026-12-16T13:59:32Z
updated: 2026-12-16T14:04:07Z
rel:
  governs: [_sass/modootoday/components/data/_chart.scss]
---

# Chart series follow the color accent

## Context

Since 1.11.0 a site can set its color from three inputs ([[adr:modootoday/20261215152921]]). The chart sheet still prints a fixed eight-color palette, so a site with a teal accent draws its first series in blue, and an accent can look almost the same as one of the default series. With a `warm` or `cool` neutral, or with more contrast, the grid and text hooks are already `color-mix()` values. The chart module passes hook values to Chart.js as they are and makes the area fill translucent only for a `#rrggbb` value.

## Decision

- **Series 1 is the primary.** With `modootoday.color.accent` set, series 1 is `var(--mt-primary)` and series 8 is `var(--mt-muted-foreground)`, in both schemes. Series 2 to 7 are the default colors in their order, without the one nearest the accent. Nearness is a weighted RGB distance (2, 4 and 3 for red, green and blue), which needs no division or color function and so prints no Dart Sass deprecation warning. That color is found at compile time, from the light palette, and the same position drops out of the dark palette, so a series keeps its color family across schemes. Without an accent the sheet prints the same bytes as before.
- **The chart sheet gets the inputs.** `assets/css/modootoday/data/chart.scss` sets `$mt-color` from `_config.yml`, the route the core sheet uses. The accent arrives as a `#hex` string, and a small function in the chart partial reads it as a color.
- **Colors reach Chart.js as hex.** `data/chart.js` draws each hook value once on a 1-pixel canvas and passes Chart.js the `#rrggbb` it reads back. `color-mix()` and other CSS color syntax then reach Chart.js's own color math as plain hex, and an area fill stays translucent. Where no canvas context exists, as in jsdom, the value passes unchanged.
- **Contrast.** The checker already fails a primary below 4.5:1 against its text. Without `accent_foreground` that text color is the page background, so series 1 is at least 4.5:1 on the page. With `accent_foreground` set, `modootoday-check` warns when the primary is below 3:1 against the page background in either scheme (WCAG 1.4.11). The default series keep the palette test: 3:1 on the background, and adjacent series 15 or more apart in CIELAB with and without simulated color-vision deficiency, for every dropped position.
- **Site hooks still win.** `--mt-chart-1` to `--mt-chart-8`, `--mt-chart-grid` and `--mt-chart-text` override the resolved values as before.

## Consequences

- A site with an accent draws its charts in its brand color first, without setting any chart hook.
- Series 1 and its nearest default never meet. Series 1 and series 2 can still be close for some accents; a site that needs more can set `--mt-chart-2`.
- The chart module grows by the canvas read (within its cap). The chart sheet grows only for sites with an accent.
