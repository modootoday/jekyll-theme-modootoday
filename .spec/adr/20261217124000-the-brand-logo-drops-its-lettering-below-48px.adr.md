---
id: adr:modootoday/20261217124000
title: The brand logo drops its lettering below 48px
status: active
created: 2026-12-17T12:40:00Z
updated: 2026-12-17T12:40:00Z
rel:
  governs: [_includes/modootoday/brand]
---

# The brand logo drops its lettering below 48px

## Context

The `brand` logo draws "MODOO TODAY" as paths inside the hexagon; at the 16-28px header and footer sizes the lettering cannot be read (audit L39).

## Decision

`modootoday/brand/icon.html` gains `brand-mark`, the hexagon ring and a solid inner hexagon without lettering. `modootoday/brand/logo.html` draws `brand-mark` below 48px and the lettered `brand` from 48px. The favicon is unchanged.

## Consequences

Headers with `logo: brand` show a clean mark. A site that wants the lettering at a small size includes `name="brand"` itself.
