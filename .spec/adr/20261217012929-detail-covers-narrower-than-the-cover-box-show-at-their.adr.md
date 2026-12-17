---
id: adr:modootoday/20261217012929
title: Detail covers narrower than the cover box show at their natural size
status: active
created: 2026-12-17T01:29:29Z
updated: 2026-12-17T01:29:29Z
rel:
  governs: [_includes, _sass]
---

# Detail covers narrower than the cover box show at their natural size

## Context

The detail cover box is the column width at 4:3, and 21:9 from 48rem, with `object-fit: cover`. The column is at most
1152px wide on a wide screen, so a cover needs 2304px at 2x to stay sharp. A smaller image, such as a 800px screenshot,
was scaled up and cropped to the ratio: blurred and missing its edges.

## Decision

- `detail/cover.html` adds `.mt-detail-cover--fit` when `image.width` is set and below 1152. The image then shows at
  its natural size, at most the column width, centred, with its own aspect ratio and no crop.
- Without `image.width`, or at 1152 and wider, the cover keeps the cropped 4:3 / 21:9 box.
- The docs recommend covers at least 2304px wide for a sharp 21:9 cover at 2x.

## Consequences

A detail page whose cover is narrower than 1152px and states its width shows the whole picture at its size instead of
a cropped, enlarged one; its box is no longer the column-wide 21:9 band. A site that wants the band gives a wider
image, or leaves `width` out.
