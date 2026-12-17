---
id: adr:modootoday/20261217001452
title: "Podcast feed layout, per-type JSON-LD from stated front matter, and status-page head"
status: active
created: 2026-12-17T00:14:52Z
updated: 2026-12-17T06:00:00Z
rel:
  governs: [_includes/modootoday/jsonld]
---

# Podcast feed layout, per-type JSON-LD from stated front matter, and status-page head

## Context

The audit after 1.12.0 (E2, E3, E5, E6, E9, E11, E12, E14 to E17) found that a podcast built from the theme has no feed a directory accepts: `layout: feed` writes Atom without `enclosure` or `itunes:*`. The detail layouts' JSON-LD gave a JobPosting the 150-character page description and a text address, gave an Event no status, organizer or postal address and printed its times in the build machine's zone, and gave an episode no series. The head printed "Example · Example" on homes, `og:locale` as a bare language code, no feed link unless `modootoday.feed: true`, no `hreflang` for translated posts, and a full head (canonical, `hreflang`, JSON-LD) on the 404 page, which hosts serve under every missing address.

## Decision

- **Podcast feed layout.** `layout: podcast-feed` on a page such as `feed.xml` writes RSS 2.0 with the iTunes (`http://www.itunes.com/dtds/podcast-1.0.dtd`) and Podcast Index (`https://podcastindex.org/namespace/1.0`) namespaces, with no plugin. The channel comes from that page's front matter (title, description, `image`, `author`, `owner`, `category`, `explicit`, `type`, `guid`, `locked`, `home`); the items are the `layout: episode` pages and documents with a `date` and an `audio`, newest first. Each item has `enclosure url length type` (`audio_length` in bytes, else 0 as RSS allows; `audio_type`, else from the file extension), `guid` (the page URL), `pubDate` (RFC 822), `itunes:duration` in seconds from `duration` minutes, and `itunes:episode`, `itunes:season`, `itunes:episodeType`, `itunes:explicit`, `itunes:image` and `podcast:transcript` (typed by `transcript_type` or the file extension) only when the episode states them; `lastBuildDate` is the newest episode in the feed. The checker warns when the channel lacks artwork, a category or the explicit flag, and when an episode has no `audio_length`. Text is XML-escaped and the checker parses every built RSS and Atom feed.
- **Feed links follow the feed page.** Without `modootoday.feed`, the head links `/feed.xml` (or `/<lang>/feed.xml`) when that page is in the build; `true` keeps the 1.7 behaviour, `false` removes the link. A `podcast-feed` page is linked as `application/rss+xml`, other feeds as `application/atom+xml`.
- **JSON-LD prints only what the page states.** Each per-type property comes from a front matter key the page sets, and the front matter `schema:` map still wins:
  - JobPosting: `description` is the rendered body (HTML) of the job page; `address:` (text, or `{street, locality, region, postal_code, country}`) or `location:` gives `jobLocation.address` as a PostalAddress; the checker warns when a non-remote job has no `address.country`.
  - Event: `starts` and `ends` keep the offset they were written with, a date alone prints as `YYYY-MM-DD`, and a YAML time that had no offset (read as UTC) prints in the site time zone, the facts showing the same time; the checker warns about such a time; `event_status` (scheduled, cancelled, postponed, rescheduled, moved-online), `organizer` (a name or `{name, url}`; the site publisher when unset, as `hiringOrganization` already is) and `performers` map to schema.org; an `address:` map is a PostalAddress, a text address stays text, and without one the venue name is the address, as in 1.12 (Google requires `location.address`).
  - SoftwareApplication (through `schema.type` or `modootoday.schema.layouts`): `app_category`, `os`, `version` (as written; the checker warns about a version YAML read as a number), and `price` (a number, numeric text or "free") with `currency` as one Offer; another text price makes no Offer and a checker warning. A `layout: pricing` page whose `schema.type` names the product gets one Offer per plan with a number price or numeric text ("9.90"), in `currency_code`; other text prices are left out.
  - PodcastEpisode: `partOfSeries` is the show of the site's `podcast-feed` page (with `webFeed`), else the site; `audio_type` is the media's `encodingFormat`.
  - Person authors: `url` is the on-site author page (`page:`); an external `url:` moves to `sameAs`.
- **Head.** The home page, and a page titled like the site, print the site title once in `<title>`, `og:title` and the page node's name. `og:locale` is a territory form (`ko_KR`, `ja_JP`, `en_US`, a region code as written), with `og:locale:alternate` for each language the page's `hreflang` set links. Posts get `hreflang` from a shared `ref:` or `translation_key:`, else from a `-<lang>` slug suffix that the post in another language really has; a slug two posts share is settled by the year, and a pair links only when each side picks the other. `og:locale` upper-cases the region, reads `zh-Hant` and `zh-Hans` as `zh_TW` and `zh_CN`, and gives a numeric region (`es-419`) the language default. The error layout is `noindex` with no canonical, `og:url`, `hreflang` or JSON-LD.

## Consequences

- A podcast starter adds one `feed.xml` page and can submit it to podcast directories; episodes add `audio_length` for exact enclosure sizes.
- Sites that left `modootoday.feed` unset and have a `feed.xml` page gain the feed link and the blog Subscribe link; `feed: false` turns both off.
- Starters that relied on the venue name as the event address lose that address until they state `address:`; jobs warn until they state a country.
- The 404 page no longer counts as an indexable page with a canonical address.
