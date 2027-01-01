---
nav_order: 20
title: Section builder
description: Assemble md-components v1 landing, docs, and product pages visually and copy clean sections YAML and Markdown with zero raw HTML or Liquid.
sections:
  - c: widget
    name: section_builder
    widget: section-builder
    props: {lang: en}
  - how
last_modified_at: 2027-01-01T01:17:18+00:00
---
# Section builder

Compose paired `sections:` front matter and matching `## Heading` Markdown blocks directly in your browser under a strict Content Security Policy. Every update renders with DOM nodes only—zero inline styles, zero network calls, and zero local storage.

## Interactive builder

Enable JavaScript to use the live section builder controls. Without JavaScript, write `sections:` front matter directly in your page using the 12 supported section types: `hero`, `cards`, `features`, `split`, `steps`, `stats`, `faq`, `cta`, `pricing`, `timeline`, `tabs`, and `callout`.

## Workflow

1. Choose a starter preset (`landing`, `docs`, or `product`) or add, duplicate, reorder, and edit individual sections.
2. Inspect the live structure preview to verify headings, slugs, and item ordering.
3. Copy the `sections:` YAML snippet, the full page Markdown (zero raw HTML or Liquid), or a validated `#hash` share link (up to 4096 characters). Tune presets and color tokens in the [Theme customizer](theme-customizer.md).
