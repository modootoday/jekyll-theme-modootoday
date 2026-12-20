---
id: plan:modootoday/20261216223000
title: 1.13 fixes every finding of the post-1.12 audit and ships one release
status: archived
created: 2026-12-16T22:30:00Z
updated: 2026-12-20T18:15:00Z
rel:
  evidence: [audit:modootoday/20261216215241, research:modootoday/20261216220134]
  governs: [_sass/modootoday, _layouts, _includes/modootoday, lib/modootoday, script/release, docs, example/starters.yml]
---

# 1.13 fixes every finding of the post-1.12 audit and ships one release

## Goal

[[audit:modootoday/20261216215241]] lists 134 defects (15 high, 59 medium, 60 low) across the theme, the docs site, the
thirteen starters, the release tooling and the search surface. [[research:modootoday/20261216220134]] gives the
standards each fix answers to. Every defect is fixed, the low ones included; none is closed as "polish" or deferred.
Items the audit marks "needs recheck" are rechecked first and then fixed or closed with the evidence.

The operator asked for fewer releases (2026-12-16). All theme changes land on `main` unreleased, and 1.13.0 ships once,
after the last work package and a full re-audit. Starter repositories change through their own pull requests; changes
that depend on new theme output follow the 1.13.0 theme update.

## Decisions

The audit's open questions, decided by the maintainer's recommendation (operator rule: decide, record, continue).

1. Studio and editorial primary actions: every primary action that is a link takes the preset's text-link look,
   including detail and marketing pages (P1). A form submit stays a `<button>` with a filled look in the preset's
   shape, because a submit drawn as a link loses its affordance; the plan's token table gains that row.
2. Stage dark page keeps the shared dark background. Stage differs by type, radius and the brand button, not by page
   color; a second dark ramp would add tokens for no reader gain.
3. Marketing page titles use the preset's h1 scale. The hero size is reserved for heroes with a lede or actions (P2,
   L6).
4. Content alignment: start-aligned with the header logo on every bundle (L5).
5. Demo banner: one style for all thirteen demos, the top bar, which never covers content (S14).
6. Sitemap and feed: the starters turn them on now (E1, E5); the theme default stays opt-in in 1.x and is reconsidered
   for 2.0, because a default change alters every existing site's output.
7. Analytics and comments stay out of the theme (feature candidates 14 and 15): the theme's documented stance is no
   tracking, and both need third-party hosts in the CSP. A docs recipe may show how a site adds them itself.

## Work packages

Each package is one or more pull requests through CI, merged with rebase. Ids are the audit's.

### WP0: rechecks and the docs sweep (no output change)

- Finish the 271-URL docs-site sweep (axe, reflow at 360, console and CSP errors, images) and add its findings to the
  audit as D/L/A items before WP1 starts.
- Recheck and resolve each "needs recheck" item with a live browser measurement: the saas features pager at 360, the
  copy button size, target sizes A1 to A3 (24 px rule, WCAG 2.5.8), the second rule in Related posts (L10), the docs
  ko/ja heading gap (A4), the duplicate "Email" label (S15), the ar footer source (S17), the timed-out kornorms link, and
  every other row under the audit's "Needs recheck" (CJK heading weight on macOS and Windows, the RTL sidebar chevron,
  L32, L33, L38, L40, L41).
- Add a page-shot check per preset that covers a detail page, a marketing page and a form, so P1 cannot come back.

### WP1: presets and design tokens (theme, release)

- P1 one primary-action selector list per preset covering `.mt-actions > a:first-child`, `.mt-mk-btn:first-child`,
  `.mt-detail-btn:first-child` and `.mt-search-submit`, with decision 1 for form submits.
- P2 `.mt-mk-head h1` reads the heading weight token and a preset-scalable size.
- P3 a `--mt-radius-pill` and a brand-mark radius token; every pill, chip, badge, tag, share button, plan flag and
  billing switch reads it; studio, editorial and terminal set it.
- P4 the reading measure applies to running text on `layout: wide`.
- P5 only the recommended plan keeps the primary button; the others are secondary; the recommended plan gets a ring.
- P6 editorial h1 and h2 at 1.05x. P7 preset header comments name the current starters.

### WP2: layouts and components (theme, release)

L1 download rows as cards below the container width; L2 swatch SVG scaling; L3 section spacing; L4 page-actions slot;
L5 start alignment (decision 4); L6 hero size only for real heroes; L7 chrome-less layouts keep a brand link or drop
the footer too; L8 archive turns off docs-only chrome; L9 reserved cover box; L10 one divider in Related posts; L11 nav
marks the section of a child page (`aria-current`); L12 audio duration (`preload="metadata"`); L13 underline only the
text span; L14 table edge only on overflow; L15 header title on one line at 360; L16 meta spacing; L17 one lede color;
L18 matched card heights. L19 to L41 from the docs sweep: table cells wrap at word boundaries and stack the same way in
every language, figure crop, diff tint to the line end, no orphaned punctuation after inline code, ja kinsoku, page
actions out of the ja h1 line, LTR tokens isolated in RTL text and tab labels, the RTL search field, scroll cues for long
code and for the TOC and tab strips, a visible current-language label on the switcher, the split section's container
breakpoint, and the low items as listed. A1 to A4 after the WP0 measurements: targets at least 24 px, focus ring 3:1.

### WP3: search, feeds and structured data (theme and checker, release)

- E2 a podcast feed layout (RSS 2.0 with enclosure and the podcast namespace tags) and the starter stub.
- E3, E9, E12, E14 per-type JSON-LD: JobPosting full description and PostalAddress, Event status, organizer and
  PostalAddress with local offset, SoftwareApplication and Offer where the page states them, PodcastSeries on episodes.
- E5 feed autodiscovery when a feed page exists. E6 hreflang for translated posts. E7 and feature 2: `modootoday-check`
  stamps `last_modified_at` from git; sitemap `lastmod`, `dateModified` and the visible date read it.
- E8 llms index and twins cover posts and collections. E11 home title printed once. E15 author url defaults to the
  on-site author page. E16 og:locale in territory form with alternates. E17 the 404 layout is `noindex` with no
  canonical, hreflang or JSON-LD.
- E10 measure render-blocking sheets with PageSpeed Insights first; the bundling itself is WP8.
- Feature 6: a structured-data rule set in the checker (Google's required properties per type; retired rich results
  flagged). Feature 12: snippet controls from front matter. Feature 8: a `robots` layout with AI-crawler policy presets,
  documented as effective only at a host root (E4).
- M4 `modootoday-stubs --version` prints the gem and rules versions. M5 the color contrast warning in the checker help. M8 a checker rule that
  flags a table left as a paragraph of pipes.

### WP4: docs site and repository text (no release for docs; README and gemspec ship with 1.13)

D1 Upgrade rows 1.8 to 1.12 with the 1.11 output-change note; D2 Roadmap rebuilt from the open ADRs; D3 PR template
matches CONTRIBUTING; D4 README and gem description name the presets and live demos; D5 to D17 as the audit lists them
(install starter list, configuration version marks, Customize preset rows, ko/ja translation drift, accessibility
guide additions, disambiguation, terms, anchors, translations, URLs, CHANGELOG link targets, issue form). E4 robots
recipe; E13 FAQ markup note. D18 to D39 from the docs sweep: the raw pipe tables in Rules and CLI (blank lines in
`RULES.md` and after the `script/readme-commands` marker), kitchen-sink prose that matches its demos, the layout preview
images (no baked-in demo pill, dark variants, the missing news-article preview), the interface strings of the twenty
localized homes and ml/ro, ko/ja breadcrumbs, changelog, author, news and tag pages, one translation note, the ja
filler text, the ur-Latn strings, and the low items as listed. Every change in en, ko and ja together, then `script/docs-index --stamp`.

### WP5: tooling and metadata (no release)

M1 `script/release/pins.rb` covers `docs/home/index.*.md` and the twenty localized homes move to 1.12 now; a test fails
when any install snippet pins an older version than the gemspec. M2 repository homepage to the docs site; M3
`documentation_uri` in the gemspec (ships); M6 topics; M7 release-notes layout.

### WP6: starters (thirteen repositories, no theme release)

S1 to S17 and E1, E18 in each starter's repository: sitemap plugin in all thirteen, og images, the duplicate h1 in docs,
real home actions for company and saas, pricing links, course pagination, oss changelog text, saas brand color,
marketplace and help-center content, docs ko/ja homes, visitor-facing copy, 2x assets, episode cards, one demo banner,
newsroom sections, ar labels. Changes that need WP1 to WP3 output wait for the 1.13.0 theme update.

### WP7: feature extensions in 1.13

From the research ranking, the ones that close real gaps at small cost: synced and remembered tabs (1), script-free
image zoom with popover and invoker commands (9), reading progress with scroll-driven animation (10), `light-dark()`
token refactor and `<search>` (11), answer-first summary and Sources block for AEO and GEO (13), accessibility
statement layout (20), `content-visibility` on long pages (21), IndexNow key file and the documented Actions step
(18). Each gets an ADR where it adds public behavior, a gzip cap in the registry, and a docs page in three languages.

### WP8: the next batch (planned here, not in 1.13)

Versioned docs (4), search v2 with per-language shards (5), OG card generation (22), OpenAPI reference (23), CSS
bundles per layout (25, after the E10 measurement), speculation rules (19), and the expression layers. The layers need
their own ADR first: WCAG 2.2.2 requires a visible pause control for motion that runs longer than five seconds, the
poster must be a real `<img>` that stays the LCP element, scripts animate through classes and custom properties only
under the strict CSP, and data saver is detectable on Chromium only. 2.0 keeps code line marks and script-free tabs
([[adr:modootoday/20261216141824]]).

## Release and verification

1. Each pull request: the gates (changelog check, commit check, specfold guard and check, pre-push, leak grep), CI,
   and the visual run with every difference explained before `visual-ok`.
2. After WP7: the full audit method again (all starter pages at 360 and 1440 in both schemes, axe, the docs sweep, the
   search checks). Every audit id must read fixed with its pull request, or closed with evidence for a "needs recheck"
   that proved not to be a defect.
3. The operator approves 1.13.0. Then the thirteen starters update, the starter pull requests that waited on theme
   output land, and the demos are checked live.

## Record

- 2026-12-16: audit, research and this plan written after 1.12.0. Operator: fewer releases; every finding is a fix
  target, low severity included.
