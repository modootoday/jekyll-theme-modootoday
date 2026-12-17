---
nav_order: 50
title: Blog and news
description: Blog indexes, news front pages, article bylines, author pages and Atom feeds.
last_modified_at: 2026-12-17T01:34:27+00:00
---
# Blog and news

Six layouts turn the theme into a blog or a newsroom. They are Liquid only, so they build on classic GitHub Pages and on Jekyll 4. They load `modootoday-blog.css` and `share.js` on their own pages only. Docs pages do not download either file.

| Layout | Use it for |
| --- | --- |
| `blog` | A list of posts, with pagination, in `list`, `grid` or `magazine` style |
| `post` | One post: byline, reading time, cover, series, previous and next, related posts |
| `news` | A front page: lead story, secondary stories, the latest list, one section per category |
| `news-article` | A post with a deck, breaking or live badge, corrections and sources |
| `author` | One author's bio and posts |
| `feed` | An Atom feed for one language |

## Demos

Each demo below is a real page built with one layout, outside the docs. Open it here or in a new window; the blog, post and archive demo pages here show a preview and link the live demo in the blog starter. Links inside the demos that would leave the sample point to `#`.

| Demo | Layout | New window |
| --- | --- | --- |
| [Blog index](blog.md) | `blog` | [Open in new window](https://modootoday.github.io/jekyll-theme-modootoday-blog-starter/ "new-window") |
| [Blog post](post.md) | `post` | [Open in new window](https://modootoday.github.io/jekyll-theme-modootoday-blog-starter/notes/2026/10/20/hello-blog/ "new-window") |
| [News front page](news.md) | `news` | [Open in new window][news-demo] |
| [News article](article.md) | `news-article` | [Open in new window][article-demo] |
| [Yearly archive](archive.md) | `archive` | [Open in new window](https://modootoday.github.io/jekyll-theme-modootoday-blog-starter/archive/ "new-window") |

The Atom feed for English posts is at [feed.xml](../../feed.xml); [Korean](../../feed.ko.xml) and [Japanese](../../feed.ja.xml) have their own.

## Blog index

```markdown
---
title: Blog
layout: blog
variant: grid      # list | grid | magazine
category: guides   # optional filter; tag: works too
---
```

See it rendered on the [sample blog](../../blog/index.md), which lists the posts on this site.


With `jekyll-paginate` on and `paginate:` set, the root `index.html` blog page shows pager links. Otherwise the page shows `per_page` posts and a link to `archive_url`.

## Posts

```markdown
---
title: Shipping 1.0
author: kim            # or authors: [kim, lee], ids from _data/authors.yml, or {name, url, picture}
image: /assets/cover.png
image_alt: The release dashboard
series: launch         # posts with the same series get "Part 2 of 3" and links
last_modified_at: 2026-10-30
---
```

Author data lives in `_data/authors.yml`:

```yaml
kim: {name: Kim, url: "https://example.com", page: /authors/kim/, bio: Writes the docs.}
```

An id without an entry prints as written, so `author: Kim Lee` works without the file. `author:` may also be a comma list or a map with `name`, `url` and `picture` (the jekyll-seo-tag shape). A post without either falls back to `modootoday.schema.author`, then to the site's `author:` (a name or a map such as minima's `{name, email}`). The byline, the Atom feed and JSON-LD read the same list.

Each post emits `BlogPosting` JSON-LD and `article:*` Open Graph tags. Related posts are scored by shared tags and categories.

## News

```markdown
---
title: News
layout: news
news_sections: [releases, guides]
---
```

Each category section shows only stories not already on the page above it, up to four, and a section with none left is skipped, so a small newsroom shows each story once. An article uses `layout: news-article` and adds `deck:`, `breaking: true` or `live: true`, `correction:`, `sources: [...]` and `credits:`. It emits `NewsArticle` JSON-LD. See the [sample front page](../../news/index.md) and the [sample article](../../_posts/2026-10-29-blog-news-layouts.md).

## Authors and feeds

```markdown
---
layout: author
author: kim
---
```

A feed is a page with `layout: feed`. The theme writes it in Liquid, so it needs no plugin and builds on GitHub Pages. Add a `feed.xml` at the site root that holds only front matter, and one in each language folder (`/ko/feed.xml`) to get one Atom feed per language. Set `feed_content: full` for full text.

```yaml
---
layout: feed
---
```

`modootoday.feed: true` links that feed in the head of every page (the language's own feed when it has one) and does not write a feed itself. Do not add `jekyll-feed` as well: it writes `/feed.xml` too.

A changelog can be a feed too, one entry per release: [Changelog](../docs-extra/index.md#changelog) in Docs extras shows the two files, `feed_source:` and `releases_feed:`.

A blog index without `category` or `tag` links its language feed in the head and with a Subscribe link under its intro when `modootoday.feed` is `true`. Any blog, author or archive page, and any changelog or other Docs extras page, names its own feed with `feed:`: a site path to a `layout: feed` page, or `false` for none. Those layouts show it as a Subscribe link; on any other page, such as a download page, `feed:` adds only the head link. For one author's posts, add a page such as `/authors/kim.xml` with `layout: feed` and `author: kim`, and set `feed: /authors/kim.xml` on the author page. `modootoday-check` reports a `feed:` whose page is not in the build.

## Settings

```yaml
modootoday:
  blog:
    variant: list       # default list style
    per_page: 10
    excerpt: true
    reading_time: true
    related: 3          # 0 hides related posts
    share: true         # copy-link button
  news:
    sections: [releases]  # default news_sections
```

| Front matter | Layouts | Meaning |
| --- | --- | --- |
| `variant` | blog, author | `list`, `grid` or `magazine` |
| `category`, `tag` | blog, news, feed | Filter posts |
| `feed` | blog, author, archive, changelog and the other Docs extras; download and any page for the head link only | The page's Atom feed, linked in the head and, on the layouts named first, with a Subscribe link: a site path such as `/authors/kim.xml`, or `false` |
| `news_sections`, `secondary`, `latest` | news | Category sections and story counts |
| `posts_lang` | blog, news, author | `all` lists every language |
| `featured` | blog, post | On a blog page, `true` makes the first card lead; on a post, pins it as the lead card |
| `archive_url` | blog | Where the older-posts link after the last card goes, such as `/archive/` |
| `hidden`, `list: false` | post | Leaves the post out of lists |
| `author`, `authors` | post, author, feed | Ids from `_data/authors.yml`, names, or `{name, url, picture}`; default: the site's `author` |
| `series` | post | Groups posts into numbered parts |
| `image`, `image_alt`, `image_caption` | post | The cover (a path, or `{path, alt, width, height}`), its text alternative and its caption; in card lists a post without one is a text card |
| `categories`, `tags` | post | Listed under the post and used to pick related posts |
| `last_modified_at` | post | The date of the last update |
| `deck` | post, news-article | A sentence under the title |
| `breaking`, `live`, `correction`, `sources`, `credits` | news-article | News details |
| `feed_lang`, `limit`, `feed_content` | feed | Feed scope |
| `feed_source`, `home` | feed | A changelog as the feed: `data` or a `layout: changelog` page URL, and where entries link |
| `releases_feed` | changelog, download, any page | `true` (from `site.github`) or a URL: GitHub's `releases.atom` in the head, and under the title on changelog and the other Docs extras |

[news-demo]: news.md
  "new-window"
[article-demo]: article.md
  "new-window"
