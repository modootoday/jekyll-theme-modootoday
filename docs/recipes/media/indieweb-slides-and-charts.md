---
nav_order: 40
title: IndieWeb, slides, and charts
description: Enable opt-in Fediverse and Webmention head tags, author Markdown decks with layout slides, and enhance static charts with click-to-load tooltips.
last_modified_at: 2026-12-25T03:15:00+00:00
---
# IndieWeb, slides, and charts

All three capabilities stay off by default with zero runtime plugins, strict CSP compliance, and zero external CDN dependencies.

## 1. Opt-in IndieWeb and Fediverse metadata

Configure `modootoday.indieweb` in `_config.yml`:

```yaml
modootoday:
  indieweb:
    fediverse_creator: "@docs@example.org"
    webmention: "https://webmention.example.org/receive"
    h_card: true
```

- `modootoday-check` validates `fediverse_creator` (`@user@host`) and enforces HTTPS-only `webmention` URLs (zero server process bundled).
- `_includes/modootoday/head/indieweb.html` emits `<meta name="fediverse:creator">` and `<link rel="webmention">` only when configured.

## 2. Markdown presentations (`layout: slides`)

Write slides separated by `---` using `layout: slides`:

- `assets/js/modootoday/doc/slides.js` adds strict-CSP keyboard navigation (`ArrowLeft`, `ArrowRight`, `Space`, `Home`, `End`, `Escape`), `aria-live` slide status announcements, and zero `innerHTML`.
- Print stylesheets show all slides cleanly as a handout (`@media print`).

## 3. Interactive chart facade and 30 theme locales

- **Interactive charts**: `assets/js/modootoday/data/chart-interactive.js` progressively enhances static chart data on click with pure SVG/DOM tooltips and series toggles (zero CDN, zero `eval`, zero `innerHTML`).
- **30 built-in theme locales**: theme UI catalogs add `nl`, `sv`, `cs`, `hu`, `he` (RTL), `bn`, and `hi` with 100% key and placeholder parity checked by `ruby script/i18n-build --check`.

See [Configuration](../../guides/configuration.md), [Charts](../charts.md), and [Translate your site](../../guides/translate-site.md).
