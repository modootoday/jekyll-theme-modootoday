---
nav_order: 40
title: Marketing pages
description: Feature, pricing, download, brand, link and contact pages with a shared optional stylesheet.
last_modified_at: 2026-12-17T01:18:09+00:00
---
# Marketing pages

These layouts build the pages around a product: what it does, what it costs, where to get it, how to show it and how to reach you. They load `modootoday-marketing.css` only on their own pages and add no JavaScript. Every layout reads a title, a `description:` (the lead) and optional `actions: [{label, url}]` buttons.

| Layout | Front matter | Structured data | Demo |
|---|---|---|---|
| `feature` | `features: [{title, text}]`, `cta` | WebPage | [Feature](feature.md) |
| `pricing` | `plans: [{name, monthly, yearly, features, recommended, cta}]`, `currency` | WebPage | [Pricing](pricing.md) |
| `download` | `version`, `date`, `downloads: [{label, url, size, checksum}]` | WebPage | [Download](download.md) |
| `brand` | `colors: [{name, hex}]`, `assets: [{label, url, format}]` | WebPage | [Brand](brand.md) |
| `links` | `image`, `display_name`, `links: [{label, url}]` | ProfilePage | [Links](links.md) |
| `contact` | `contacts: [{label, value, url}]`, `form: {action, fields}` | ContactPage | [Contact](contact.md) |

For product data, add a `schema:` map (for example `type: SoftwareApplication` with `offers`) and the page prints it as the main entity.

## Feature

```yaml
---
layout: feature
actions: [{label: Start free, url: /signup/}]
features:
  - {title: Reports, text: Weekly numbers by e-mail.}
cta: {label: See pricing, url: /pricing/}
---
```

The header shows the title, the `description:` lead and the `actions`. Each item of `features:` becomes a card in a grid, the body follows, and `cta` closes the page with one button.

## Pricing

```yaml
---
layout: pricing
currency: $
plans:
  - {name: Free, monthly: 0, yearly: 0, features: [One site]}
  - {name: Team, monthly: 12, yearly: 120, recommended: true, features: [Ten sites, Support], cta: {label: Choose Team, url: /buy/}}
---
```

Plan cards use the pricing component styles. When plans have `yearly`, a Monthly/Yearly switch made of two radio buttons changes the prices with CSS alone. Set `yearly` on every plan or none; only one plan can be `recommended`, and it is labelled in text.

## Download

```yaml
---
layout: download
version: 2.4.0
date: 2026-12-01
downloads:
  - {label: macOS, url: /files/app-2.4.0.dmg, size: 48 MB, checksum: "sha256:..."}
---
```

The version and its date sit under the title. `downloads:` becomes a table with one row per file: its label, size, checksum (shortened) and a download link. The body follows the table, for example the install steps.

## Brand

Swatches are SVG fills, so the page needs no inline style under a strict Content Security Policy, and each color also shows its hex code as text. `modootoday-check` reports a color that is not `#rgb` or `#rrggbb`.

## Links

A link page has no site header or footer. `links:` become large buttons; their full URLs become `sameAs` of the Person (or `profile: organization`) in the ProfilePage data, named by `display_name` (the title when it is missing).

## Contact

```yaml
---
layout: contact
contacts:
  - {label: Email, value: hello@example.com, url: "mailto:hello@example.com"}
form:
  action: https://forms.example.com/your-form   # an external form service; https only
  fields: [name, email, message]
---
```

GitHub Pages cannot receive form posts, so the form appears only when `form.action` is set. Every field has a visible label and `autocomplete`.
