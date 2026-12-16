---
id: research:modootoday/20261216220134
title: Standards, search and feature research for the post-1.12 plan
status: active
created: 2026-12-16T22:01:34Z
updated: 2026-12-16T22:01:34Z
rel:
  governs: [_sass/modootoday/presets, _includes/modootoday, docs]
---

# Standards, search and feature research for the post-1.12 plan

Date: 2026-12-16. Base: the theme at v1.12.0. Read-only research: nothing in the repository was edited.

Every source was fetched on 2026-12-16 unless marked otherwise. Quotes come from the page at the URL in section 7. Browser support figures come from `@mdn/browser-compat-data` 8.1.13 (2026-12-10) [33]. Baseline statuses come from web-features 3.50.0 [34], the dataset behind webstatus.dev; webstatus.dev itself returned an empty page to the fetcher. Lines that start with "Implication" are this document's reading for the theme, not text from the source. Anything not backed by a fetched page is marked "unverified".

Findings about specific pages of the docs site and the starters are not repeated here. They live in the audit [[audit:modootoday/20261216215241]], which this document supplies with sources.

## 1. Accessibility requirements that bind the presets and expression layers

### 1.1 Contrast and color
- 1.4.3 Contrast (Minimum), AA [1]: "The visual presentation of text and images of text has a contrast ratio of at least 4.5:1"; large text ("at least 18 point or 14 point bold", about 24px or 18.5px bold) needs 3:1. Ratios are not rounded, so 4.499:1 fails. Exempt: incidental text, "pure decoration", logotypes. Contrast "is measured with respect to the specified background over which the text is rendered"; F83 is the failure for text over background images.
- Implication: hero text over a poster or canvas scene must reach 4.5:1 against the worst pixels beneath it in every animation frame. Use a scrim or a solid text panel. The dark-first stage preset must be checked in both schemes.
- 1.4.11 Non-text Contrast, AA [2]: "contrast ratio of at least 3:1 against adjacent color(s)" for component identification, states and graphical objects needed to understand content. The SC "does not require that controls have a visual boundary"; a boundary-free control "will still need to have a sufficiently contrasting focus indication."
- 1.4.1 Use of Color, A [3]: "Color is not used as the only visual means of conveying information". Technique G183 [4] in its 2.2 wording: the contrast "between the link text and the static text must be at least 3:1". The 2.2 page says nothing about hover or focus cues; it says authors "may still consider ... an underline or bold text".
- Implication: an inline link with no underline needs 3:1 against body text and 4.5:1 against the background. The standalone studio CTA (zero padding, text only) needs no border, but needs a non-color cue (underline or arrow) and a focus ring at 3:1.

### 1.2 Focus and targets
- 2.4.7 Focus Visible, AA [5]: "Any keyboard operable user interface has a mode of operation where the keyboard focus indicator is visible." F78 is the failure for styles that remove the outline.
- 2.4.11 Focus Not Obscured (Minimum), AA [6]: the focused component "is not entirely hidden due to author-created content". The page names sticky headers, sticky footers and non-modal dialogs. Partial covering is allowed.
- 2.4.13 Focus Appearance, AAA [7]: the indicator is "at least as large as the area of a 2 CSS pixel thick perimeter of the unfocused component" with "a contrast ratio of at least 3:1 between the same pixels in the focused and unfocused states."
- 2.5.8 Target Size (Minimum), AA [8]: "at least 24 by 24 CSS pixels", except for spacing (a 24px circle centred on each undersized target does not intersect another), an equivalent control, inline targets ("Links within paragraphs of text do not need to meet the 24 by 24 CSS pixels requirements"), user agent controls and essential cases.
- Implication: every preset ships a 2px or wider outline with an offset at 3:1, built from `outline` so it survives forced colors. Sticky headers need `scroll-padding-top`. A standalone CTA is not "inline", so it needs a 24px box (min-block-size, or a line height of 1.5 or more on body-size text) or must pass the spacing exception.

### 1.3 Motion
- 2.2.2 Pause, Stop, Hide, Level A [10]: for moving content that "(1) starts automatically, (2) lasts more than five seconds, (3) is presented in parallel with other content, there is a mechanism for the user to pause, stop, or hide it". The Understanding page has no exemption for decorative motion; preloaders are exempt (Note 4).
- 2.3.3 Animation from Interactions, AAA [9]: "Motion animation triggered by interaction can be disabled, unless the animation is essential". C39 (`prefers-reduced-motion`) is a sufficient technique. Hover and scroll parallax count as interaction-triggered.
- Implication (binding): honouring `prefers-reduced-motion` alone does not meet 2.2.2. A scene that loops or runs past 5s beside page content needs a visible pause control (a module file, no inline handler), or must stop by itself within 5s on its poster or final frame. A typing effect that ends in under 5s passes; an endless wave does not.

### 1.4 Text spacing, reflow and measure
- 1.4.12 Text Spacing, AA [11]: with line height 1.5, paragraph spacing 2x, letter spacing 0.12 and word spacing 0.16 there must be "no loss of content or functionality".
- 1.4.10 Reflow, AA [12]: content works "at a width equivalent to 320 CSS pixels" without two-dimensional scrolling, except content that needs "two-dimensional layout for usage or meaning" (code blocks may scroll on their own).
- 1.4.8 Visual Presentation, AAA [13]: "Width is no more than 80 characters or glyphs (40 if CJK)"; line spacing "at least space-and-a-half". It is a maximum, not an optimum. Chrome's typography guidance [31]: "Cap paragraph blocks to a maximum of 80 characters width", with `max-width: 60ch` as the example (1ch is the width of "0").
- The 45 to 75 character range has no W3C, WHATWG, MDN or web.dev source. It traces to print typography (Bringhurst) through secondary citations only: unverified as a web standard.
- Implication: no fixed heights on CTA, hero, headline or caption boxes. Text drawn on a canvas must also exist in the DOM. Korean prose should set its measure in `em` or `ic` (about 40 syllables), not only in `ch`.

## 2. Platform and hosting constraints

### 2.1 User-preference media features and color scheme
- Media Queries 5 (Working Draft, 19 Feb 2026) [14]: `prefers-reduced-motion: reduce` asks for an interface that "removes or replaces the types of motion-based animation" that cause discomfort (Chrome 74, Firefox 63, Safari 10.1). `prefers-contrast: more` asks for "a higher level of contrast"; `custom` also matches forced-colors users on a moderate palette (Chrome 96, Firefox 101, Safari 14.1). `forced-colors: active` means "a user-chosen limited color palette" and "does not necessarily indicate a preference for more contrast"; Safari 16 never matches `active` [33].
- `prefers-color-scheme: light` covers a light preference or no preference; the spec advises negation such as `(not (prefers-color-scheme: dark))`.
- CSS Color Adjust 1 (CR Snapshot, 16 Dec 2025) [15]: `color-scheme` affects scrollbars, form controls and UA UI, and on the root sets "the surface color of the canvas". `forced-color-adjust: auto | none | preserve-parent-color`.
- HTML `<meta name="color-scheme">` [16] lets the browser paint the right background before CSS loads; one per document.
- Implication: in forced-colors mode a canvas keeps its own colors, so hide the scene and show the poster. A dark-first preset should send `<meta name="color-scheme" content="dark light">` to avoid a white flash; it is CSP-safe.

### 2.2 Save-Data and reduced data
- `prefers-reduced-data` [14] [17]: defined as "the preference for lightweight alternate content". MDN: "This feature is not supported by any user agent". BCD: Chromium 85 behind a flag only. The spec flags fingerprinting risk.
- `navigator.connection.saveData` [18]: "returns true if the user has set a reduced data usage option"; Chrome 65 and Edge 79 only. The `Save-Data: on` request header [19] is Chromium-only and experimental.
- Implication: GitHub Pages cannot vary a response by request header (inference: MDN's example relies on `Vary: Save-Data`). The only working signal is a script check of `navigator.connection?.saveData`, Chromium only. Keep the CSS query as progressive enhancement; it matches nowhere today.

### 2.3 LCP, CLS and fetch priority
- web.dev LCP [20] and the spec editor's draft (15 Dec 2026) [21]: good is "2.5 seconds or less" at p75. Candidates are `<img>`, `<image>` in SVG, `<video>` poster or first frame, `url()` background images and block-level text; "restricting the elements to this limited set was intentional". `<canvas>` is not in the list.
- Excluded: elements with "opacity of 0", elements that "cover the full viewport", and low-entropy images (content length below "layoutArea * 0.004" bytes). "Content that is removed is still considered by the algorithm". Reporting stops "as soon as the user interacts with the page".
- Fetch priority [22]: `fetchpriority="high"` lets an image "start at High immediately"; it "is a hint, not a directive". CSS backgrounds need a preload link. Support: Chrome 101, Safari 17.2, Firefox 132.
- CLS [23]: good is "0.1 or less"; shifts "within 500 milliseconds of user input" are excluded; `transform` animations do not shift layout.
- Google's Core Web Vitals page [56] repeats the thresholds: LCP "within the first 2.5 seconds", INP "under 200 milliseconds", CLS "less than 0.1".
- Implication: the hero poster is a real `<img fetchpriority="high">` with width and height, visible from first paint, never at opacity 0 before load. The canvas sits absolutely over the poster's sized box and never changes its height.

### 2.4 Content Security Policy
- CSP3 (WD, 8 Dec 2026) [24] and MDN `style-src` [25]: `style-src-attr` "governs the behaviour of style attributes"; nonces "only apply to inline script and inline style, not to attributes"; `'unsafe-hashes'` "should be avoided".
- MDN: blocked without `'unsafe-inline'` are `style="..."`, `setAttribute("style", ...)` and `el.style.cssText`. "styles properties that are set directly on the element's style property will not be blocked".
- CSP3 gates "cssText setters and insertRule" on `'unsafe-eval'`; its own editor's note says this "needs to be better explained".
- Meta delivery [24]: a `<meta http-equiv>` policy drops `report-uri`, `frame-ancestors` and `sandbox`; Report-Only is not supported; resources fetched before the meta "are not guaranteed to be blocked".
- Implication: expression modules may write single properties and custom properties per frame (`el.style.setProperty('--t', v)`), toggle classes and data attributes, and draw on canvas. They must not use `cssText`, style attributes, injected `<style>`, `insertRule` or `replaceSync`. The CSP meta goes first in `<head>`.

### 2.5 GitHub Pages versions and plugin list
- Versions [26]: github-pages 232, jekyll 3.10.0, kramdown 2.4.0, kramdown-parser-gfm 1.1.0, rouge 3.30.0, liquid 4.0.4, jekyll-sass-converter 1.5.2 (Ruby Sass 3.7.4: no `@use`, no modern Dart Sass), ruby 3.3.4.
- Plugin allow-list [26]: jekyll-avatar, coffeescript, commonmark-ghpages, default-layout, feed 0.17.0, gist, github-metadata, include-cache, mentions, optional-front-matter, paginate, readme-index, redirect-from 0.16.0, relative-links, remote-theme 0.4.3, seo-tag 2.8.0, sitemap 1.4.0, swiss, titles-from-headings, jemoji.
- Docs [27]: some plugins are "enabled by default and cannot be disabled"; "GitHub Pages cannot build sites using unsupported plugins." Limits [28]: 1 GB site, 100 GB a month soft bandwidth, 10 builds an hour soft (not for custom Actions workflows), 10 minute deploy timeout.
- Neither Pages page documents custom HTTP headers, so CSP can only be sent by meta, and `frame-ancestors` and violation reports are unavailable.

### 2.6 Cross-document view transitions
- CSS View Transitions Level 2 (WD, 13 Nov 2024) [29]: `@view-transition { navigation: auto | none }`, initial `none`; it "must be present on both the old and new document"; same origin, no cross-origin redirects.
- Chrome [30]: "supported in Chrome from Chrome 126". The page gives no reduced-motion guidance. `pagereveal` needs a parser-blocking head script or `blocking=render`; under a strict CSP that must be an external file.
- BCD [33]: `@view-transition` in Chrome and Edge 126, Safari 18.2, Firefox 162.
- Implication: keep it a pure CSS opt-in inside `@media (prefers-reduced-motion: no-preference)`. That wrapper is the theme's choice; no source requires it.

### 2.7 Dark themes
- web.dev [32] uses near-black rgb(5,5,5) and off-white rgb(250,250,250) ("I don't use pure white") and suggests dimming photos, since users prefer "slightly less vibrant and brilliant images".
- Material's #121212 guidance: unverified (the pages rendered empty). No standard forbids pure black; only the 1.4.3 and 1.4.11 floors apply.

### 2.8 Baseline table (web-features 3.50.0 [34])
"CSP without JS" means the feature works under the theme's strict CSP with no theme script.

| Feature | Baseline | Since | Theme today | Use | CSP without JS |
|---|---|---|---|---|---|
| popover | newly | 2025-01-27 | none (menus are `<details>`) | menus, image zoom, glossary previews | yes |
| Invoker commands | newly | 2025-12-12 | none | open dialog or popover without script | yes |
| `@starting-style` | newly | 2024-08-06 | none | enter animations for popover and dialog | yes |
| Anchor positioning | newly | 2026-12-08 | none | tooltips, menus next to trigger; enhancement only | yes |
| Container size queries | widely | 2023-02-14 | 3 files | components that adapt to their column | yes |
| Container style queries | newly | 2026-05-19 | none | variant switching by custom property | yes |
| light-dark() | widely | 2024-05-13 | none | one token block instead of two | yes |
| `@scope` | newly | 2026-03-24 | none | 2.0 component isolation | yes |
| Cascade layers | widely | 2022-03-14 | opt-in | default in 2.0 (breaking for overrides) | yes |
| Same-document VT | newly | 2025-10-14 | none | tabs, toggle crossfade | needs a module |
| Cross-document VT | newly | 2026-12-08 | on by default | `view-transition-class` morphs | yes |
| Scroll-driven animations | newly | 2026-10-27 | 2 files in `@supports` | reading progress, TOC progress | yes |
| content-visibility | newly | 2025-09-15 | 1 file | long pages (llms-full, changelog, archives) | yes |
| Speculation rules | limited (Chromium) | n/a | none | prerender same-site links | needs a published hash |
| text-wrap: pretty | limited (not Firefox) | n/a | table cells | body paragraphs | yes |
| Exclusive `<details name>` | newly | 2024-09-03 | exclusive groups | script-free tabs in 2.0 | yes |
| `<search>` element | widely | 2023-10-13 | none (`role="search"`) | free semantics | yes |
| hidden="until-found" | limited (not Safari) | n/a | none | findable tab panels | partial |
| Customizable select | limited (not Firefox) | n/a | none | language or version switcher | navigation needs script |

## 3. Search: SEO, AEO and GEO

### 3.1 What Google Search Central says
- Titles [35]: "Write descriptive and concise text for your <title> elements"; "Avoid repeated or boilerplate text".
- Descriptions [36]: Google uses the "meta description element when it describes the page better than" page text.
- Canonical [37]: "Do include a rel="canonical" link on the canonical page"; it is the preferred method.
- hreflang [38]: "Each language version must list itself as well as all other language versions"; `x-default` serves any language "not explicitly listed".
- Sitemaps [39]: Google uses `<lastmod>` "if it's consistently and verifiably ... accurate"; 50 MB or 50,000 URLs per file.
- robots.txt [40]: "The robots.txt file must be located at the root of the site host"; a file in a subdirectory is not valid.
- Robots meta [41]: `noindex`, `nosnippet`, `max-snippet`, `max-image-preview`, `data-nosnippet`; the most restrictive rule wins.
- Structured data policy [42]: "Don't mark up content that is not visible to readers"; "Items that are missing required properties are not eligible for rich results."
- Article [43]: "There are no required properties"; `author.url` should be "a web page that uniquely identifies the author". Dates [44]: a visible date plus `datePublished` or `dateModified`. Site name [45]: "WebSite structured data to your home page", also read from `og:site_name` and `<title>`.
- Type requirements: Organization `logo` optional, at least 112x112 [47]; BreadcrumbList items need name, item and position [48]; JobPosting needs `datePosted`, `description` ("The full description of the job in HTML format"), `hiringOrganization`, `jobLocation` ("you must include the addressCountry property") and `title` [49]; Event needs `location` with a PostalAddress, `name` and `startDate` [50]; ProfilePage needs `mainEntity` [52]; SoftwareApplication needs `name`, `offers.price` and a rating or review [53]; Product splits into snippets and merchant listings [54].
- Helpful content [57]: "Is it self-evident to your visitors who authored your content? ... Do bylines lead to further information about the author". Images [58]: descriptive `alt`, no keyword stuffing. Errors [59]: 4xx pages are not indexed; error content served with 200 is a soft 404.

### 3.2 What is retired or inert
- Sitelinks search box: "no longer available in Google Search results" (changelog, 2024-11-29) [46].
- FAQ rich result: "no longer shown in Google Search results" (deprecated May 2026, docs removed June 2026) [46]. HowTo rich results ended in 2023 [46].
- Course info documentation removed 2025-09-09; Course list remains (`name`, `description`, recommended `provider`, an ItemList on a summary page) [46] [51].
- Speakable "is in beta and subject to change", aimed at news publishers [55]. Not worth a theme default.
- Podcast: no Google rich result (Google Podcasts closed in 2024); schema.org PodcastEpisode is semantics only. Unverified: no Google page was fetched for this.

### 3.3 Bing and IndexNow
- Bing webmaster blog, July 2025 [62]: sitemaps "remain a foundational signal"; `lastmod` must be "the true last modification time of the page content"; IndexNow notifies "when individual URLs are added, updated, or removed".
- IndexNow [63]: a key of 8 to 128 hex characters; the key file at the host root, or `keyLocation` on the same host; one ping is shared by participating engines (Bing, Yandex, Seznam, Naver and others; not Google).
- The Bing Webmaster Guidelines page [83] is rendered by script and could not be quoted. Reports that it was rewritten to cover Copilot answers: unverified.

### 3.4 AEO: answer engines
- Google, "Optimizing for generative AI features" [60] (the older "AI features and your website" page redirects here): "You don't need to create new machine readable files, AI text files, markup, or Markdown to appear in Google Search ... as Google Search itself doesn't use them ... It's completely fine if you decide to create and maintain LLMS.txt files ... for other services". "Structured data isn't required for generative AI search, and there's no special schema.org markup". "There's no requirement to break your content into tiny pieces". AI Overviews and AI Mode follow the normal snippet controls; `Google-Extended` "has no effect on Google Search".
- Microsoft's October 2025 guidance on inclusion in AI answers (block structure, self-contained Q&A, IndexNow plus lastmod for freshness) and Bing's "AI Performance" report: unverified (search snippets only; the blog page returned "Not found").

### 3.5 GEO findings
- Aggarwal et al., "GEO: Generative Engine Optimization" (KDD '24) [64]: "Cite Sources, Quotation Addition, and Statistics Addition, achieved a relative improvement of 30-40% on the Position-Adjusted Word Count metric and 15-30% on the Subjective Impression"; keyword stuffing performed poorly; "GEO can boost visibility by up to 40%".
- Implication: the cheapest GEO lever for a theme is authoring support for citations, quotations and sourced figures, not new metadata.

### 3.6 AI crawler tokens (robots.txt)
| Operator | Search or answer | Training | User-initiated | Source |
|---|---|---|---|---|
| OpenAI | `OAI-SearchBot` | `GPTBot` ("Each setting is independent") | `ChatGPT-User`, "not used for crawling the web in an automatic fashion" | [66] |
| Anthropic | `Claude-SearchBot` (blocking "may reduce your site's visibility") | `ClaudeBot` | `Claude-User` | [67] |
| Perplexity | `PerplexityBot`, "not used to crawl content for AI foundation models" | none | `Perplexity-User` | [68] |
| Google | Googlebot (Search) | `Google-Extended` token, no own user agent; planned `user-agent: __usage_ai-training` in early 2027 | n/a | [61] |
| Apple | `Applebot` | `Applebot-Extended` opts out of training | n/a | [69] |
| Common Crawl | n/a | `CCBot` honours robots.txt | n/a | [70] |

### 3.7 llms.txt status
- llmstxt.org [65]: a Markdown `/llms.txt` "at the site root, or at any path within it"; per-page `.md` copies (`index.md` for directory URLs); recommends `rel="alternate" type="text/markdown"` and `rel="describedby"`.
- Google does not use it for Search [60]. No search engine documents it as a ranking or indexing input. Its value is for agents that fetch pages on a user's behalf; it should not be marketed as SEO.

### 3.8 robots.txt on project pages
- Because robots.txt must sit at the host root [40], a file at `owner.github.io/repo/robots.txt` is ignored. Project sites therefore cannot set crawler or AI policy, nor announce a `Sitemap:` line, through robots.txt.
- Options: a custom domain; or an `owner.github.io` user or organization site whose root robots.txt lists each project sitemap; plus direct sitemap submission in Search Console and Bing Webmaster Tools.

### 3.9 Social cards
- Open Graph [71]: `og:title`, `og:type`, `og:image`, `og:url` are required; `og:locale` is "Of the format language_TERRITORY. Default is en_US"; `og:locale:alternate` exists; "If the page specifies an og:image it should specify og:image:alt".
- X `summary_large_image` limits (2:1, at least 300x157, under 5 MB) and the fallback to `og:*`: unverified (the X developer pages returned "Page Not Found" or a generic overview). 1200x630 is common practice, not a sourced rule.

## 4. Feature landscape

### 4.1 Competitor matrix
Y = has, P = partial, N = missing, plug = only through a plugin. A cell ending in `~` was not confirmed on a page fetched for this research (vendor claims or earlier notes): unverified. MT = modootoday 1.12.0, from its own docs and ADRs. Columns: JTD Just the Docs [72], MM Minimal Mistakes [73], Chr Chirpy [74], Docu Docusaurus [75], Star Starlight [76], Mat Material for MkDocs [77], VP VitePress [78], Nx Nextra [79], Dsy Docsy [80], PM PaperMod [81], Mint Mintlify [82].

| Feature | JTD | MM | Chr | Docu | Star | Mat | VP | Nx | Dsy | PM | Mint | MT |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Client-side search | Y | Y | Y~ | plug | Y | Y | Y~ | Y~ | Y~ | Y | Y | P (one index, no heading hits) |
| Versioned docs | N | N | N | Y | plug~ | Y | N | N | Y | N | Y~ | N |
| i18n and RTL | N | Y | Y~ | Y~ | Y | Y~ | Y | Y | Y~ | Y | Y~ | Y (23 languages) |
| Dark mode | P | P | Y | Y~ | Y | Y | Y | Y~ | Y~ | Y | Y | Y |
| Page feedback | N | N | N | N | N | Y | N | Y | Y | N | Y~ | Y (prefilled links, no counts) |
| Last updated from git | N | N | Y~ | Y | Y | plug | Y | Y | Y~ | P~ | Y~ | P (front matter only) |
| Code line highlight | N | N | N | Y | Y | Y | Y | Y~ | N | N | Y | N (2.0) |
| Synced code tabs | N | N | N | Y | Y~ | Y~ | P | P~ | P~ | N | Y~ | P (no sync) |
| OG image generation | N | P | P | N~ | plug~ | Y | N | P~ | N | P | Y~ | P (static) |
| Privacy-friendly analytics | P | P | Y | P | P | Y~ | N | N | P~ | P | Y~ | N (by design) |
| Comments | N | Y~ | Y~ | N | N | Y~ | N | N | N | Y~ | N~ | N |
| PWA or offline | N | N | Y | plug | N~ | Y | N | N | N | N | N | Y |
| API reference | N | N | N | plug | plug~ | plug~ | N | P~ | P~ | N | Y | P (table only) |
| llms.txt and Markdown | N | N | N | plug~ | plug~ | plug~ | plug~ | P | N | N | Y | Y |
| Performance budgets | N | N | N | N | N | N | N | N | N | N | N | Y (CI caps) |

Where the theme leads: performance budgets, a strict CSP, Markdown twins and llms.txt on plain Pages, script-free feedback, PWA on Pages, 23-language RTL, one validated JSON-LD graph, and the checker CLI. Gaps: versioned docs, git-based last updated, line highlighting, synced tabs, OG image generation, an analytics hook, comments, OpenAPI reference, and Pagefind-class search.

### 4.2 Ranked extension candidates
Ranked by impact over cost, 1 first. "Pages" means it builds on classic GitHub Pages with no extra plugin. Byte figures are gzip estimates by analogy, not measurements.

| # | Candidate | Impact | Cost | Budget | Pages | CSP |
|---|---|---|---|---|---|---|
| 1 | Synced, remembered code tabs (`group:` on `c: tabs`, `localStorage`) | H | S | +~0.3 KiB JS, tabs module only | yes | yes |
| 2 | Last updated from git, written by the checker into `last_modified_at`; feeds sitemap `lastmod`, `dateModified`, visible date [39] [44] [62] | H | S-M | ~0 | yes (committed data) | yes |
| 3 | Starter defaults: `jekyll-sitemap`, feed autodiscovery when a feed exists, `og_image`, robots stub [26] [39] | H | S | 0 | yes (allow-listed) | yes |
| 4 | Versioned docs: `_data/versions.yml`, switcher, older-version banner, canonical and `noindex` to latest | H | M-L | ~0.2 KiB CSS | yes | yes |
| 5 | Search v2: per-language shards with heading anchors | H | M | +~0.5 KiB JS, smaller downloads | yes | yes |
| 6 | Structured-data checker: Google required properties per type, retired features flagged [42] [46] [49] [50] | M-H | M | 0 (CI-time Ruby) | yes | yes |
| 7 | Per-type JSON-LD builders: JobPosting HTML description and PostalAddress, Event status and organizer, SoftwareApplication, Offer, PodcastSeries [49] [50] [53] | M | M | 0 | yes | yes |
| 8 | `robots` layout with AI policy presets and a `Sitemap:` line; effective only at a host root [40] [60]-[70] | M | S | 0 | yes | yes |
| 9 | Script-free dialogs (popover, invoker commands, `@starting-style`): image zoom now, menus in 2.0 [34] | M-H | M (zoom S) | ~0.4 KiB CSS; JS shrinks in 2.0 | yes | yes, less JS |
| 10 | Reading and TOC progress with scroll-driven animations [34] | M | S | ~0.15 KiB CSS | yes | yes |
| 11 | `light-dark()` token refactor plus `<search>` element [34] | M | S | core sheet shrinks | yes | yes |
| 12 | Snippet controls (`nosnippet`, `max-snippet`, `max-image-preview`, `data-nosnippet`) from front matter [41] [60] | M | S | 0 | yes | yes |
| 13 | AEO and GEO authoring: answer-first summary, visible Q&A, a Sources block, cited figures to JSON-LD `citation` [64] | M | S-M | small CSS | yes | yes |
| 14 | Privacy-friendly analytics include, opt-in, one external `defer` script | M-H | S | 0 theme bytes | yes | host allow-list |
| 15 | Comments (giscus) behind `embed_consent` | M | S | ~0 core | yes | frame and script hosts |
| 16 | og:locale territory map and `og:locale:alternate` [71]; home title rule [35] [45]; 404 `noindex` [59] | L-M | S | 0 | yes | yes |
| 17 | llms.txt for posts and collections, `/.well-known/llms.txt`, size-split llms-full [65] | M | S-M | 0 | yes (twins need stubs) | yes |
| 18 | IndexNow key file plus a documented Actions step after deploy [63] | L-M | S-M | 0 | key file yes; ping needs Actions | yes |
| 19 | Speculation rules with a fixed inline JSON and a published hash [34] | M (Chromium) | S | ~150 B HTML | yes | needs hash |
| 20 | Accessibility statement layout (WCAG 2.2 AA claims, test method, contact) [1]-[12] | M | S | 0 | yes | yes |
| 21 | content-visibility on long pages [34] | L-M | S | ~60 B CSS | yes | yes |
| 22 | OG card generation in the checker (committed PNGs) | M | M | 0 page bytes; repo grows | yes | yes |
| 23 | OpenAPI or JSON Schema reference from `_data` | M-H for API sites | M-L | reuses param table | yes | yes |
| 24 | Podcast RSS layout with enclosure and `itunes:*` (spec source unverified) | M | M | 0 | yes | yes |
| 25 | CSS bundles per layout or preset to cut blocking requests [20] [56] | M | M-L | fewer requests | yes (Sass `@import`) | yes |
| 26 | 2.0 only: code line marks; script-free tabs on `<details name>`; layers and `@scope` by default | M | L | varies | hard on Pages | yes |

Not recommended: Speakable [55] (beta, news only); SearchAction for a sitelinks search box [46] (retired, keep only as harmless markup); FAQ markup sold as a rich result [46].

## 5. Implications for the theme

Decisions the plan must take, each tied to a source.

- Every preset ships a focus outline of 2px or more at 3:1 built on `outline`, and no preset removes underlines from prose links unless the link-to-text contrast is 3:1; standalone CTAs get a 24px target box or pass the spacing test [3] [4] [5] [7] [8] [14].
- Any expression layer that moves for more than 5s beside content ships a visible pause control or stops by itself within 5s; reduced motion is an additional switch, not the conformance mechanism [9] [10].
- Text over scenes is measured against the worst frame; a scrim or panel is part of the preset, not left to sites [1].
- Scenes hide in `forced-colors: active` and fall back to the poster; text drawn on canvas is mirrored in the DOM; dark-first presets send `<meta name="color-scheme">` [11] [14] [15] [16].
- The poster is the LCP element: a sized `<img fetchpriority="high">`, never hidden at first paint; the canvas never changes layout [20] [21] [22] [23].
- Data saving is a Chromium-only script check; `prefers-reduced-data` stays an inert enhancement [17] [18] [19].
- Expression modules write only per-property styles, custom properties, classes and canvas; no `cssText`, style attributes, `insertRule` or `replaceSync` [24] [25].
- Sass stays within Ruby Sass 3.7.4 for the classic Pages build; new dependencies come only from the allow-list [26] [27].
- Cross-document view transitions stay CSS-only and wrapped in a reduced-motion query [29] [30].
- Prose measure: at most 80 characters, about 40 for Korean, set in `ch` and `em` or `ic` [13] [31].
- Freshness comes from a checker-stamped `last_modified_at` that feeds sitemap, JSON-LD and the visible date [39] [44] [62].
- Docs state that robots.txt and AI-crawler policy work only at a host root, and describe the custom-domain and user-site routes [40].
- llms.txt and Markdown twins are documented as agent features with no Google Search effect [60] [65].
- Retired features (FAQ rich result, sitelinks search box, Course info) are documented as semantics only; structured data follows visible content, with required properties checked offline [42] [46].
- GEO support is authoring support for citations, quotations and sourced numbers, not more metadata [64].

## 6. Open questions

1. CSSOM under CSP. MDN blocks `cssText` through `style-src`; CSP3 gates `cssText` and `insertRule` on `'unsafe-eval'` and calls itself underspecified. Constructable sheets and Web Animations keyframes are covered by neither. Verify in Chrome, Firefox and Safari with the theme's real policy [24] [25].
2. LCP with a canvas over the poster. No source says whether covering a candidate withdraws it; removal does not, so the poster probably stays LCP. Verify with a `largest-contentful-paint` observer [20] [21].
3. G183 and hover or focus cues. The 2.2 technique has none; older wording did (not re-fetched). The theme keeps underlines regardless [4].
4. Should analytics and comments enter the theme at all, given the documented "no analytics" stance? Both would be opt-in and need CSP host entries.
5. Bing and Microsoft AI-answer guidance, the X card limits and Material's #121212 surface are unverified; re-fetch before any doc cites them.
6. Google's planned `__usage_ai-training` token (early 2027): add it to a robots preset now, or wait for launch [61].
7. Line length beyond the 80-character maximum: the 45 to 75 range and screen-reading studies are unverified.

## 7. Sources

1. https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html
2. https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html
3. https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html
4. https://www.w3.org/WAI/WCAG22/Techniques/general/G183
5. https://www.w3.org/WAI/WCAG22/Understanding/focus-visible.html
6. https://www.w3.org/WAI/WCAG22/Understanding/focus-not-obscured-minimum.html
7. https://www.w3.org/WAI/WCAG22/Understanding/focus-appearance.html
8. https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html
9. https://www.w3.org/WAI/WCAG22/Understanding/animation-from-interactions.html
10. https://www.w3.org/WAI/WCAG22/Understanding/pause-stop-hide.html
11. https://www.w3.org/WAI/WCAG22/Understanding/text-spacing.html
12. https://www.w3.org/WAI/WCAG22/Understanding/reflow.html
13. https://www.w3.org/WAI/WCAG22/Understanding/visual-presentation.html
14. https://www.w3.org/TR/mediaqueries-5/
15. https://www.w3.org/TR/css-color-adjust-1/
16. https://html.spec.whatwg.org/multipage/semantics.html
17. https://developer.mozilla.org/en-US/docs/Web/CSS/@media/prefers-reduced-data
18. https://developer.mozilla.org/en-US/docs/Web/API/NetworkInformation/saveData
19. https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Save-Data
20. https://web.dev/articles/lcp
21. https://w3c.github.io/largest-contentful-paint/
22. https://web.dev/articles/fetch-priority
23. https://web.dev/articles/cls
24. https://www.w3.org/TR/CSP3/
25. https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Content-Security-Policy/style-src
26. https://pages.github.com/versions/
27. https://docs.github.com/en/pages/setting-up-a-github-pages-site-with-jekyll/about-github-pages-and-jekyll
28. https://docs.github.com/en/pages/getting-started-with-github-pages/github-pages-limits
29. https://www.w3.org/TR/css-view-transitions-2/
30. https://developer.chrome.com/docs/web-platform/view-transitions/cross-document
31. https://developer.chrome.com/docs/modern-web-guidance/guides/visual-design/typography
32. https://web.dev/articles/prefers-color-scheme
33. https://github.com/mdn/browser-compat-data (package version 8.1.13)
34. https://unpkg.com/web-features@3.50.0/data.json
35. https://developers.google.com/search/docs/appearance/title-link
36. https://developers.google.com/search/docs/appearance/snippet
37. https://developers.google.com/search/docs/crawling-indexing/consolidate-duplicate-urls
38. https://developers.google.com/search/docs/specialty/international/localized-versions
39. https://developers.google.com/search/docs/crawling-indexing/sitemaps/build-sitemap
40. https://developers.google.com/search/docs/crawling-indexing/robots/create-robots-txt
41. https://developers.google.com/search/docs/crawling-indexing/robots-meta-tag
42. https://developers.google.com/search/docs/appearance/structured-data/sd-policies
43. https://developers.google.com/search/docs/appearance/structured-data/article
44. https://developers.google.com/search/docs/appearance/publication-dates
45. https://developers.google.com/search/docs/appearance/site-names
46. https://developers.google.com/search/updates
47. https://developers.google.com/search/docs/appearance/structured-data/organization
48. https://developers.google.com/search/docs/appearance/structured-data/breadcrumb
49. https://developers.google.com/search/docs/appearance/structured-data/job-posting
50. https://developers.google.com/search/docs/appearance/structured-data/event
51. https://developers.google.com/search/docs/appearance/structured-data/course
52. https://developers.google.com/search/docs/appearance/structured-data/profile-page
53. https://developers.google.com/search/docs/appearance/structured-data/software-app
54. https://developers.google.com/search/docs/appearance/structured-data/product
55. https://developers.google.com/search/docs/appearance/structured-data/speakable
56. https://developers.google.com/search/docs/appearance/core-web-vitals
57. https://developers.google.com/search/docs/fundamentals/creating-helpful-content
58. https://developers.google.com/search/docs/appearance/google-images
59. https://developers.google.com/search/docs/crawling-indexing/http-network-errors
60. https://developers.google.com/search/docs/fundamentals/ai-optimization-guide
61. https://developers.google.com/search/docs/crawling-indexing/google-common-crawlers
62. https://blogs.bing.com/webmaster/July-2025/Keeping-Content-Discoverable-with-Sitemaps-in-AI-Powered-Search
63. https://www.indexnow.org/documentation
64. https://arxiv.org/abs/2311.09735
65. https://llmstxt.org/
66. https://developers.openai.com/api/docs/bots
67. https://support.claude.com/en/articles/8896518-does-anthropic-crawl-data-from-the-web-and-how-can-site-owners-block-the-crawler
68. https://docs.perplexity.ai/docs/resources/perplexity-crawlers
69. https://support.apple.com/en-us/119829
70. https://commoncrawl.org/ccbot
71. https://ogp.me/
72. https://just-the-docs.com/docs/configuration/
73. https://mmistakes.github.io/minimal-mistakes/docs/configuration/
74. https://github.com/cotes2020/jekyll-theme-chirpy
75. https://docusaurus.io/docs/markdown-features/code-blocks and https://docusaurus.io/docs/api/plugins
76. https://starlight.astro.build/reference/configuration/
77. https://squidfunk.github.io/mkdocs-material/setup/ and https://squidfunk.github.io/mkdocs-material/setup/ensuring-data-privacy/
78. https://vitepress.dev/reference/default-theme-config and https://vitepress.dev/guide/markdown
79. https://nextra.site/docs
80. https://www.docsy.dev/docs/adding-content/navigation/
81. https://github.com/adityatelange/hugo-PaperMod/wiki/Features
82. https://www.mintlify.com/docs/ai/llmstxt
83. https://www.bing.com/webmasters/help/webmaster-guidelines-30fba23a (rendered by script; not quotable)
