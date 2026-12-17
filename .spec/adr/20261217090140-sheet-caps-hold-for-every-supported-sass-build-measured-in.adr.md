---
id: adr:modootoday/20261217090140
title: "Sheet caps hold for every supported Sass build, measured in the test suite"
status: active
created: 2026-12-17T09:01:40Z
updated: 2026-12-17T09:01:40Z
rel:
  governs: [test/theme/assets, _includes/modootoday/assets/registry.html]
  depends_on: [adr:modootoday/20261104053146]
---

# Sheet caps hold for every supported Sass build, measured in the test suite

## Context

adr:modootoday/20261104053146 sets each registry cap from the docs QA build: github-pages (Ruby Sass), `css_layers` off. A site on Jekyll 4 compiles with Dart Sass, which also writes a source map comment, and `modootoday.css_layers: true` wraps each sheet in `@layer`. Measured the same way, the timeline sheet was 483 B gzip in the docs build but 547 B on Jekyll 4 with layers, over its 512 B cap, and six more sheets were within 5% of theirs. No check saw it, because only the docs build was measured.

## Decision

- A cap holds for every supported build: github-pages and Jekyll 4, each with `css_layers` off and on, with `sass: {style: compressed}`. The cap formula is unchanged and takes the largest of the four sizes.
- `test/theme/assets/sheet_caps_test.rb` builds a site with no pages from the theme twice (layers off, on) and fails when a registry file's gzip size passes its cap, printing the cap to use. `rake test` runs on both stacks in CI, so the two Sass compilers are covered without a second docs build; the two builds take a few seconds per stack.
- Compressed CSS is the supported, measured configuration: the install guide's minimal configuration sets `sass: {style: compressed}`, and the install and performance guides say that the caps and page weights assume it. Expanded and compact output are not measured.
- `modootoday.css: bundle` has no cap: it trades the per-sheet caps for one request, and its size is the sum of the components the site turns on. The performance guide says so.
- The docs QA check of adr:modootoday/20261104053146 stays as it is: it measures what the docs site ships, warns near a cap and catches files without a row.
- The test gzips with Ruby's zlib, which reads a few bytes above Node's for the same file, so it errs on the strict side.

## Consequences

Seven caps rose by the formula to their worst build: `marketing/hero.css`, `chrome/footer.css`, `chrome/search.css`, `showcase/card.css`, `structure/timeline.css`, `presets/editorial.css` and `modootoday-pages.css`. A change that fits the docs build but not a Jekyll 4 or layered build now fails in the stack that builds it. A site that leaves `sass: style` at its default ships larger CSS from a local build (expanded on Jekyll 4, compact on Jekyll 3); GitHub Pages builds, including the starters' demos built by actions/jekyll-build-pages, are compressed by the github-pages defaults.
