---
nav_order: 80
title: Structured data
description: The schema.org JSON-LD graph the theme prints on every page, and how to configure it.
summary: "With url: set in _config.yml, every page gets one schema.org JSON-LD graph, typed by its layout; front matter schema: adds or overrides properties."
sources:
  - {title: "schema.org vocabulary", url: "https://schema.org/docs/full.html"}
  - {title: "Google Search Central: General structured data guidelines", url: "https://developers.google.com/search/docs/appearance/structured-data/sd-policies"}
last_modified_at: 2026-12-21T09:15:45+00:00
---
# Structured data

When `url:` is set in `_config.yml`, every page gets one `<script type="application/ld+json">` block holding a schema.org `@graph`. Search engines and AI tools read it to learn what the page is. Without `url:` nothing is printed, because schema.org URLs must be absolute.

## What the graph contains

| Node | `@id` | Contents |
|---|---|---|
| `WebSite` | `<url>/#website` | site name, URL, language, publisher; a `SearchAction` when `schema.search_url` is set |
| `Organization` or `Person` | `<url>/#publisher` | `schema.publisher` (name, URL, logo, `same_as`) |
| page type (`WebPage` and subtypes) | `<page>#webpage` | name, URL, description, `inLanguage`, image, breadcrumb |
| main entity | `<page>#main` | the article, job, event or other thing the page is about |
| `BreadcrumbList` | `<page>#breadcrumb` | the same trail as the visible breadcrumb |

Dates are ISO 8601 with the site time zone; text is escaped so the block is safe under a strict [CSP](../recipes/csp.md).

## Type per layout

| Layout | Type |
|---|---|
| `post` | `BlogPosting` (`NewsArticle` with `layout: news-article` or `kind: news`) |
| `doc` | `TechArticle` |
| `archive`, `blog`, `news` | `CollectionPage` |
| `author`, `profile`, `resume` | `ProfilePage` |
| `contact` | `ContactPage` |
| `search` | `SearchResultsPage` |
| `faq` | `FAQPage` |
| any page with a `c: faq` section and `schema.faq: auto` | `FAQPage` |
| `glossary` | `DefinedTermSet`; a page with `schema: {type: DefinedTerm}` is one `DefinedTerm` |
| `course` | `Course`; `LearningResource` through `schema.type` or `schema.layouts` |
| others | `WebPage` |

Authors come from `author`/`authors` in front matter (ids looked up in `_data/authors.yml`, names, or a `{name, url}` map), else from `modootoday.schema.author`, else from the site's `author:`; the byline and the Atom feed show the same people. A Person's `url` is the on-site author page (`page:` in `_data/authors.yml`) when there is one, and its `@id` links to `<page>#main`; an external `url:` and the `same_as:` entries become `sameAs`. `author` and `profile` pages emit the same `Person` as their `ProfilePage` `mainEntity` (`adr:modootoday/20261219133601`). Non-body chrome (translation notes, showcase banners, sidebars, TOCs, page actions, and feedback rows) carries `data-nosnippet` so snippets come from page content (`adr:modootoday/20261219133602`).

## Configuration

```yaml
modootoday:
  schema:
    publisher:
      type: Organization        # or Person
      name: Example Inc.
      url: https://example.com/
      logo: /assets/logo.png
      same_as: [https://github.com/example]
    search_url: /search/?q={search_term_string}   # optional SearchAction
    faq: auto                                    # FAQPage from c: faq sections (default off)
    layouts:
      landing: SoftwareApplication               # override the type for a layout
```

Turn it off with `modootoday.schema: false` (or `schema: {enabled: false}`), or for one page with `schema: false` in front matter. `seo: false` also removes it.

With `seo: false` and `jekyll-seo-tag`, the plugin writes its own JSON-LD between the `<!-- Begin Jekyll SEO tag` and `<!-- End Jekyll SEO tag -->` comments. `modootoday-check` checks that block only for valid JSON and reports a warning, not errors: the kit does not write it, and its `WebPage` has `headline` but no `name`. schema.org marks no property as required, and Google lists no required properties for `WebPage`; the required-property list is the kit's own rule for the markup it writes. To have the page checked in full, move to the kit's tags ([Migrate](upgrade.md#from-jekyll-seo-tag)).

## Per-page entities

Set `schema.type` and any schema.org properties in front matter; `type:` keys become `@type`. The theme fills `name`, `description`, `url` and `image` from the page.

```yaml
schema:
  type: JobPosting
  datePosted: 2026-10-01
  hiringOrganization: {type: Organization, name: Example Inc.}
  jobLocation: {type: Place, address: {type: PostalAddress, addressCountry: KR}}
```

Other supported types include `SoftwareApplication` with `offers: {type: Offer, price: 0, priceCurrency: USD}`, `Event`, `Course`, `PodcastEpisode`, `DefinedTermSet`, `ItemList` and `FAQPage` (`mainEntity:` list of `Question`). Top-level URLs starting with `/` are made absolute; URLs inside nested values must already be absolute.

## Entities from front matter

The layouts in [Detail pages](../layouts/detail/index.md) build their main entity from the front matter they show: a JobPosting with the page body as its HTML `description` and a PostalAddress, an Event with its own time offset, `eventStatus`, `organizer` and `performer`, and a PodcastEpisode in the PodcastSeries of the site's `podcast-feed` page. A property is printed only when the page states it.

A page typed `SoftwareApplication` (through `schema.type`, or `schema.layouts` for its layout) takes `app_category` (applicationCategory), `os` (operatingSystem), `version` (softwareVersion), and `price` (a number, or `Free`) with `currency` (an ISO 4217 code) as its `Offer`; quote a version such as `version: "1.10"`, since YAML reads 1.10 as the number 1.1, and `modootoday-check` warns about a number version or a text price. A `layout: pricing` page whose `schema.type` is `Product` or `SoftwareApplication` gets one `Offer` per plan with a number price (`15` or `"9.90"`), in `currency_code` (ISO 4217; `currency:` stays the symbol shown on the page). Plans with a text price, such as "Custom", are left out.

## FAQ, terms and learning resources

**FAQPage from the page.** Set `faq: auto` under `modootoday.schema` for every page, or `schema: {faq: auto}` in one page's front matter. A page with a `c: faq` section then becomes an `FAQPage`: each `###` question of that section is a `Question`, and the text under it is the `Answer`. The visible text is the only source, so the structured data always matches what readers see; code blocks are left out of the answer, and `c: details` sections are not read. `schema.type` and `schema.mainEntity` in front matter still win, and `schema: {faq: false}` turns it off for one page. The [Components](../components/index.md) page uses it.

**No rich result follows.** The markup describes the page; Google Search decides what it shows. Since August 2023 it has shown FAQ rich results only for well-known government and health sites, and in 2026 it stopped showing them. The sitelinks search box that `SearchAction` fed was retired in November 2024, and the Course info rich result in 2025 (a Course list on a summary page remains). The theme keeps `FAQPage`, `SearchAction` and `Course` because they still describe the page to other readers of schema.org.

**A page per term.** `schema: {type: DefinedTerm}` makes the page a `DefinedTerm` named by its title. `term_set:` with the glossary page's path links it to that page's `DefinedTermSet` (an absolute URL is printed as it is), and `term_code:` adds `termCode`. On the glossary, `url:` on an entry of `terms:` adds the term page's URL to that `DefinedTerm`.

```yaml
title: Token
description: A named value for one design decision.
schema: {type: DefinedTerm}
term_set: /glossary/
```

**LearningResource.** Set it for one page with `schema: {type: LearningResource}`, or for a layout with `schema.layouts: {doc: LearningResource}`. It reads the same front matter as the `course` layout: `level` (`educationalLevel`), `minutes` (`timeRequired`), `teaches` and `resource_type` (`learningResourceType`), with the site publisher as `provider`.

## Checking

`modootoday-check` validates every block in the built site offline: one block per page, valid JSON, known schema.org types and properties, required properties (Google's list), unique `@id`s, absolute URLs, ISO 8601 dates, and agreement with `og:url`, `og:title`, `og:image` and `<html lang>`. An `FAQPage` without questions, a question with an empty answer, and a `DefinedTerm` whose `term_set` is not a built page holding a `DefinedTermSet` are errors, and so is a `modootoday.schema.faq` other than `auto` or `false`. Add `--schema-recommended` to also list missing recommended properties.

A single object under a property, such as `offers`, `organizer` or `acceptedAnswer`, is checked with the rules of its `@type` like a top-level node. What it breaks (a missing required property, an unknown type or property, a relative URL, a date that is not ISO 8601) is reported as a warning ending in "(a warning in a nested object, an error in the next major version)"; the next major version makes it an error. Pass `--strict-schema` to `modootoday-check` or set `modootoday.schema.strict: true` in `_config.yml` to opt into those errors inside `1.x` (`adr:modootoday/20261220181503`). A nested object without `@type` is not asked for one, and a question with an empty answer stays an error. For example, an event's `offers` with a `url` but no `price` and `priceCurrency` is a warning. On the `event` layout, `tickets: {url, price, currency}` writes both and shows the price on the page (see the [event example](../layouts/detail/index.md#event)); elsewhere give the offer in front matter, `schema: {offers: {type: Offer, price: 0, priceCurrency: KRW, url: ...}}`, and show the price on the page too, so the markup states nothing the reader cannot see.

Add `--rich-results` to also hear what Google Search asks before it shows a rich result, as warnings: a job posting's `jobLocation` with `addressCountry` (or remote work with `applicantLocationRequirements`), an event's location as a postal address or an online URL, a name, position and link on every breadcrumb item, a software application's price and rating or review, a product's review, rating or offer, and a profile page's named main entity. It also notes markup for rich results Google has retired: FAQ (limited to government and health sites since 2023, gone in 2026), HowTo, the sitelinks search box, and the June 2025 phase-outs (Course info, ClaimReview, estimated salary, learning video, special announcement, Book Actions; not the vehicle listing, whose Car with offers still makes a product snippet). That markup is still valid and stays as semantics; only the rich result is gone. Article, Organization, Person and podcast episode nodes have no extra Google requirements (adr:modootoday/20261217004557).

## Schema.org v30 and NLWeb Schema Feeds

Schema.org v30.0/v30.1 moved `Quantity` from `Intangible` to `DataType`, dropping inherited `Thing` properties on `Distance`, `Duration`, `Energy` and `Mass`. `modootoday-check` flags `name`, `description`, `url` or `identifier` on those types (`adr:modootoday/20261219144503`).

For static NLWeb bulk discovery (no server required), add a `schemamap.xml` stub (`layout: schemamap`), one or more `.jsonl` stubs (`layout: schema-feed`, optional `collection:`, `section:`, `feed_lang:`), and `schemamap: /schemamap.xml` in `robots.txt`. `modootoday-check` validates `schemamap*.xml` namespaces, `sf:contentType`, and every JSON-LD line (`@context`, `@type`, `@id`, `url`, absolute `https://` URLs). Dynamic NLWeb query endpoints (`/ask`, `/mcp`) require an external Worker or server sidecar outside GitHub Pages.
