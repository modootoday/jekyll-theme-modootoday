---
nav_order: 30
title: Detail pages
description: One page per project, case study, job, event or podcast episode, with a facts list, one call to action and structured data.
last_modified_at: 2026-12-17T11:51:52+00:00
---
# Detail pages

A detail page shows one item: a header, a list of facts read from front matter, the body and one call to action. These layouts load `modootoday-detail.css` only on their own pages and add no JavaScript. Each one prints a schema.org main entity built from the same front matter; a `schema:` map overrides any property. An optional `image: {path, alt, width, height}` shows a cover under the header.

| Layout | Facts | Call to action | Structured data | Demo |
|---|---|---|---|---|
| `project` | client, role, year, stack, links | `cta` | CreativeWork | [Project](project.md) |
| `case-study` | client, role, year, stack, links | `cta` | Article | [Case study](case-study.md) |
| `job` | location, employment, salary, posted, deadline | Apply (`apply`) | JobPosting | [Job](job.md) |
| `event` | starts, ends, venue, online, price | Tickets and an .ics file | Event | [Event](event.md) |
| `episode` | season and episode, posted, duration; audio player | `cta` | PodcastEpisode | [Episode](episode.md) |

## Job

```yaml
---
layout: job
title: Technical writer
description: Write and maintain the product documentation.
date: 2026-10-01          # datePosted
deadline: 2026-12-01      # validThrough
employment: full-time     # full-time, part-time, contractor (or contract), temporary, intern (or internship), volunteer, per-diem, other, or a list
location: Seoul           # or remote: South Korea (the country applicants must live in)
address: {locality: Seoul, country: KR}   # also street, region, postal_code
salary: {min: 50000, max: 70000, currency: USD, unit: year}
apply: mailto:jobs@example.com
---
```

The hiring organization is the site publisher (`modootoday.schema.publisher`). The JobPosting `description` is the page body as HTML, as Google asks, and `address:` becomes the job location's PostalAddress (without it, `location` is its locality). `modootoday-check` reports a job without `date`, without `location` or `remote`, or with an unknown `employment`, and warns when a job that is not remote has no `address.country`, which Google requires.

The facts list writes a salary of five or more digits in groups of three, split by a narrow no-break space (`50 000–70 000 USD / year`), as SI and ISO 80000-1 advise, so it reads the same in every language. When one end of a range has five digits, both ends are grouped (`9 500–12 000`). A `min` alone reads "From 50 000 USD" and a `max` alone "Up to 70 000 USD". A value that is not plain digits, such as `50,000`, prints as written. The JobPosting data keeps the plain numbers.

## Event

```yaml
---
layout: event
title: Theme meetup
starts: 2026-11-20 19:00:00 +0900
ends: 2026-11-20 21:00:00 +0900
venue: Hall A             # a place, an online URL, or both
address: {street: 1 Main St, locality: Seoul, country: KR}   # or one line of text
online: https://example.com/live
event_status: scheduled   # cancelled, postponed, rescheduled or moved-online
organizer: Example Inc.   # or {name, url}; default: the site publisher
performers: [Ana Kim]
tickets: {url: https://example.com/tickets, price: 15000, currency: KRW}   # or only the URL
---
```

The calendar link is an .ics file in a `data:` URL, so it works without a server. `starts` and `ends` keep the offset they are written with, in the facts and in the structured data; a date alone (`2026-11-20`) stays a date. Write a time with its offset (`2026-11-20 19:00:00 +0900`) or as quoted text (`"2026-11-20 19:00"`, read in the site's `timezone`): YAML reads an unquoted time with seconds and no offset as UTC, and `modootoday-check` warns about it. An `address:` map is printed as one line and becomes a PostalAddress; without `address:` the venue name is the address. `tickets:` is the link of the Get tickets button and the event's `offers`. As a map, its `price` (a number, 0 or more) and `currency` (an ISO 4217 code such as KRW or USD) go into the offer and into a Price row of the facts, which reads Free for 0; give both or neither. With only a URL the offer has no price: `modootoday-check` warns about it (an error in the next major version) and names the map. To state more of the offer, such as `availability` or sale dates, write it yourself: `schema: {offers: {type: Offer, price: 0, priceCurrency: KRW, availability: https://schema.org/InStock, url: https://example.com/tickets}}` replaces the offer made from `tickets:`. The [Event demo](event.md) shows its own front matter.

## Episode

```yaml
---
layout: episode
title: Pilot
date: 2026-10-10
season: 1
episode: 3
duration: 42              # minutes
audio: /media/ep3.mp3
audio_length: 40370112    # bytes, for the feed's enclosure
audio_type: audio/mpeg    # default: from the file extension
explicit: false
transcript: /podcast/3/transcript/
---
```

The player is the browser's own `<audio controls>`; it loads nothing until it is played. Search engines read the episode as a schema.org PodcastEpisode, part of the show a `podcast-feed` page describes (else the site).

### Podcast feed

Podcast apps and directories read an RSS feed with one enclosure per episode. A page with `layout: podcast-feed` writes it with no plugin; every `episode` page or document with a `date` and an `audio` file becomes an item, newest first:

```yaml
---
layout: podcast-feed      # in feed.xml
title: Example Radio
description: A show about small websites.
image: /assets/cover.jpg  # square, 1400 to 3000 px
author: Example Radio
owner: {name: Example Radio, email: radio@example.com}
category: Technology      # an Apple category; "Parent/Child" or a list
explicit: false
---
```

`show_type` (`episodic` or `serial`), `guid` (`podcast:guid`), `locked` (needs `owner.email`), `copyright` and `home` (the show's page) are optional. An item prints only what its episode states: `audio_length` (else a length of 0, which RSS allows), `audio_type`, `duration` (as seconds), `season`, `episode`, `episode_type` (`full`, `trailer` or `bonus`), `explicit`, `image` and `transcript` (its type is `transcript_type`, else read from the extension: `.vtt`, `.srt`, `.json`, `.txt`, else `text/html`). `modootoday-check` warns when the feed page has no `image`, `category` or `explicit`, which Apple Podcasts requires, and when an episode with `audio` has no `audio_length`. The head of every page links `/feed.xml` as RSS once that page exists ([Configuration](../../guides/configuration.md)). `modootoday-check` reports a feed that is not well-formed XML.

## Project and case study

```yaml
---
layout: project           # or case-study (an Article with author and dates)
title: Atlas
client: ACME
role: Design and build
year: 2026
stack: [Jekyll, Sass]
links:
  - {label: Repository, url: "https://example.com/atlas"}
cta: {label: Contact us, url: /contact/}
---
```

## Cover and breadcrumb

The cover box is the column width at 4:3, and 21:9 from 48rem, cropped to fit. The column is up to 1152px wide, so give a cover at least 2304px wide for a sharp 21:9 cover on a 2x screen. When `image.width` is below 1152, the image shows at its own size instead, centred and not cropped, so a small screenshot is neither enlarged nor cut.

Every detail page shows the breadcrumb above the title, as doc and blog pages do; `breadcrumb: false` hides it. A record page takes its call to action from its record ([Generated pages](../../recipes/generated-pages.md)).

## Accessibility

The article is labelled by its heading, facts are a description list, and links that repeat (Apply, Tickets) name the page for screen readers. Print hides the call to action and the player.
