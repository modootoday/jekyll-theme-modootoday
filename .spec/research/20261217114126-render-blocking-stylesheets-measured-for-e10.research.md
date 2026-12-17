---
id: research:modootoday/20261217114126
title: Render-blocking stylesheets measured for E10
status: active
created: 2026-12-17T11:41:26Z
updated: 2026-12-17T11:41:26Z
rel:
  governs: [_includes/modootoday/assets]
---

# Render-blocking stylesheets measured for E10

Date: 2026-12-17. Base: the docs site and the starter demos as published from v1.12.0 (every stylesheet URL carries
`?v=1.12.0`). Read-only measurement: nothing in the repository was edited or built.

Finding E10 of the audit [[audit:modootoday/20261216215241]] counts the `<link rel="stylesheet">` elements on the
docs-site home (13), on the docs starter home (15) and on the other starters (4-9). The plan
[[plan:modootoday/20261216223000]] asks for a measurement before WP8 bundles the sheets per layout. This document is
that measurement.

## 1. Method

- Pages, all on GitHub Pages (HTTP/2 for every request; `cache-control: max-age=600`):
  - docs home: `https://modootoday.github.io/jekyll-theme-modootoday/`
  - docs kitchen sink, the heaviest page: `https://modootoday.github.io/jekyll-theme-modootoday/components/kitchen-sink/`
  - docs starter home: `https://modootoday.github.io/jekyll-theme-modootoday-docs-starter/`
  - blog starter home: `https://modootoday.github.io/jekyll-theme-modootoday-blog-starter/`
  - landing starter home: `https://modootoday.github.io/jekyll-theme-modootoday-landing-starter/`
- PageSpeed Insights API v5 without a key answered HTTP 429 ("Quota exceeded ... Queries per day") on the first call,
  so the plan's fallback was used: a local Lighthouse run against the live pages.
- Lighthouse 13.9.0 (the current release), headless Chrome 156, performance category only. Mobile uses the default
  emulation and simulated throttling (Lantern: 150 ms RTT, 1.6 Mbps down, 4x CPU slowdown), the same settings
  PageSpeed Insights uses. Desktop uses `--preset=desktop`. Three runs per page and form factor; the tables give the
  median of each metric over the three runs.
- Lighthouse 13 replaced the `render-blocking-resources` audit with the `render-blocking-insight` insight. To get the
  older audit's per-stylesheet "wasted ms" as well, the same 30 runs were repeated with Lighthouse 12.8.2.
- Counterfactual upper bound: three more mobile runs per page with Lighthouse 13.9.0 and
  `--blocked-url-patterns='*.css*'`, so that no stylesheet loads at all. The difference to the normal runs is the
  most that any change to stylesheet delivery (bundling, inlining or deferring) could save.
- Runs took place between 11:26 and 11:41 UTC on 2026-12-17. All 75 runs exited with code 0.

## 2. Lab results (Lighthouse 13.9.0, medians of three runs)

"Blocking sheets" counts the stylesheets in the render-blocking insight; "CSS" is the total transfer size of all
stylesheet requests. "RB savings" is the insight's estimated LCP saving (FCP saving in parentheses) from removing the
render-blocking requests.

### Mobile

| Page | Score | FCP ms | LCP ms | TBT ms | CLS | Blocking sheets | CSS KB | RB savings ms (runs) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| docs home | 100 | 948 | 948 | 0.5 | 0 | 13 | 16.7 | 0 (FCP 0); runs 0, 0, 0 |
| docs starter home | 100 | 909 | 909 | 2 | 0 | 15 | 16.9 | 0 (FCP 0); runs 0, 0, 0 |
| blog starter home | 100 | 930 | 976 | 6.5 | 0 | 7 | 10.7 | 0 (FCP 50); runs 0, 0, 0 |
| landing starter home | 100 | 905 | 905 | 0 | 0 | 7 | 10.0 | 100 (FCP 100); runs 100, 50, 100 |
| docs kitchen sink | 100 | 1265 | 1265 | 0 | 0 | 38 | 33.7 | 50 (FCP 50); runs 0, 100, 50 |

### Desktop

| Page | Score | FCP ms | LCP ms | TBT ms | CLS | Blocking sheets | CSS KB | RB savings ms |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| docs home | 100 | 244 | 262 | 0 | 0 | 13 | 16.9 | 0 |
| docs starter home | 100 | 263 | 274 | 0 | 0 | 15 | 17.2 | 0 |
| blog starter home | 100 | 246 | 249 | 0 | 0 | 7 | 10.7 | 0 |
| landing starter home | 100 | 264 | 264 | 0 | 0 | 7 | 10.1 | 0 |
| docs kitchen sink | 100 | 348 | 391 | 0 | 0.0001 | 38 | 33.7 | 0 |

Every page passes the Core Web Vitals lab thresholds (LCP at most 2.5 s, CLS at most 0.1) by a wide margin: the worst
mobile LCP is 1265 ms, on a page with 38 blocking sheets.

The live counts match the audit: the docs home links 14 sheets, one of them with a `media` attribute (not blocking);
the kitchen sink links 39, one with `media`. No sheet uses `@import`, so every sheet is discovered in the HTML and
fetched in parallel over one HTTP/2 connection.

### Per-stylesheet wasted ms

- Lighthouse 13 (`render-blocking-insight`, mobile): the insight lists every blocking sheet with its transfer size but
  gives a duration only for the sheets that end last; that value is 150 ms (one RTT) for `modootoday.css` on every
  mobile page and also for `params.css` on the kitchen sink. Desktop lists no duration.
- Lighthouse 12.8.2 (`render-blocking-resources`, mobile): one sheet per page carries `wastedMs`, always 150 ms, and the
  audit total is "Est savings of 0 ms" on every page:

| Page (mobile) | LH12 LCP ms | Sheet with wastedMs | wastedMs | Audit total |
| --- | --- | --- | --- | --- |
| docs home | 1055 | `content/code.css` | 150 | 0 |
| docs starter home | 906 | `showcase.css` | 150 | 0 |
| blog starter home | 961 | none | - | 0 |
| landing starter home | 961 | none | - | 0 |
| docs kitchen sink | 1307 | `steps.css` (2 runs), `accordion.css` (1 run) | 150 | 0 |

  On desktop the audit lists no sheet and totals 0 ms on every page.

## 3. Upper bound: no stylesheets at all (mobile, medians of three runs)

| Page | FCP with CSS | FCP no CSS | LCP with CSS | LCP no CSS | LCP saved |
| --- | --- | --- | --- | --- | --- |
| docs home | 948 | 977 | 948 | 977 | -29 |
| docs starter home | 909 | 970 | 909 | 970 | -61 |
| blog starter home | 930 | 811 | 976 | 811 | 165 |
| landing starter home | 905 | 795 | 905 | 795 | 110 |
| docs kitchen sink | 1265 | 1150 | 1265 | 1315 | -50 |

Without CSS the page lays out differently and the LCP element can change (the docs homes' LCP element is the hero
image, which grows when unstyled), so negative values are noise plus layout change, not a cost of removing CSS. The
largest saving is 165 ms, on a page with 7 sheets. Single runs in this set spread by up to about 400 ms, more than any median difference.

## 4. Field data

None was obtained. The keyless PageSpeed Insights API, which returns CrUX `loadingExperience` and
`originLoadingExperience`, was over its shared daily quota, and the CrUX API needs a key, which this measurement does
not use. CrUX publishes only origins and URLs with enough Chrome traffic; for project sites with low traffic under the
shared `modootoday.github.io` origin, no URL-level record is expected. Re-check with PageSpeed Insights when the quota
allows; until then the lab numbers above are the only evidence.

## 5. Conclusion for WP8

- Render-blocking CSS does not cost meaningful LCP on mobile. Lighthouse estimates 0-100 ms of LCP saving per page
  (0 ms in the Lighthouse 12 audit total); removing every stylesheet saves at most 165 ms. Both are below the 300 ms
  threshold the plan set, and every page already scores 100 with mobile LCP between 905 and 1265 ms.
- Bundling saves less than either number. Over HTTP/2 the sheets already travel in parallel on one connection, so the
  cost is about one round trip plus the bytes (17 KB on the docs homes, 34 KB on the kitchen sink), and a bundle pays
  the same round trip and the same bytes. Only inlining critical CSS removes the round trip, and that conflicts with
  the theme's strict CSP rule (no inline styles).
- Decision: CSS bundles per layout are not justified on performance grounds. Drop item 25 from WP8, or keep it only for
  a non-performance reason (fewer requests in the audit counts, cache reuse), and record that reason in its ADR. E10 is
  closed as measured: no defect.
- Re-measure if a page grows well past the kitchen sink's 38 sheets and 34 KB, or if field data appears and shows LCP
  above 2.5 s.

## 6. Sources

1. PageSpeed Insights API v5, `runPagespeed` (keyless call answered 429 on 2026-12-17).
2. Lighthouse 13.9.0 and 12.8.2 from the npm registry, run with `npx`.
3. Chrome for Developers, "Render-blocking requests" insight:
   https://developer.chrome.com/docs/performance/insights/render-blocking
4. web.dev, "Largest Contentful Paint (LCP)" thresholds: https://web.dev/articles/lcp
