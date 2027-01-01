---
nav_order: 25
title: Search
description: Turn on the header search, choose what the index holds and how queries match, and let readers filter a long list or table.
last_modified_at: 2027-01-01T09:29:28+00:00
---
# Search

The header search reads one `search.json` file that Liquid builds, so it works on classic GitHub Pages with no plugin and no outside service. The search script and the file load the first time a reader focuses the search box or presses `/` or Ctrl+K, so a visit that never searches loads neither. The shortcut works anywhere except while typing in a field; from 48rem, with a mouse or trackpad, the empty box shows a `/` hint that hides once it has focus or text.

## Turn it on

Add a `search.json` file at the site root, with `layout: null` in its front matter and one line that includes `modootoday/search.json`. Copy [the one this site uses](https://github.com/modootoday/jekyll-theme-modootoday/blob/main/docs/search.json).

The search box appears in the header of every page. Pages with `search: false` in their front matter, and pages without a title, are left out.

On multilingual sites, add per-language shards such as `en/search.json`, `ko/search.json` and `ja/search.json` with `lang: <lang>` in their front matter and the same include; each page loads only its own language shard and falls back to `/search.json` when no shard exists.

By default, Liquid also indexes `h2` and `h3` headings (`url#id`, heading text, parent page title and a 25-word excerpt) so results link directly to matching sections. Set `headings: false` under `modootoday.search` to emit page-level entries only.

## Choose what is indexed

```yaml
modootoday:
  search:
    words: 2000                 # words of each page's text; 0 keeps all of it (default 300)
    collections: [skills]       # collections with output: true, indexed after the posts
    fields: [description, tags] # front matter searched together with the text
    exclude: [/v1/]             # URL prefixes left out, such as an old version of the docs
    headings: false             # optional: disable h2/h3 heading anchor entries (default true)
```

A longer text finds more, but every reader downloads the whole index on the first search. `modootoday-check` warns when the built `search.json` is over 1.5 MB.

## Choose how queries match

```yaml
modootoday:
  search:
    match: terms   # every word, in any order (default substring: the query as typed)
    compact: true  # also compare with the spaces taken out
    results: 12    # default 8
```

Matching ignores case and compares text in Unicode NFC, so an accent or a Hangul syllable written in two ways matches. `compact: true` is for languages such as Korean where spacing varies: 검색량조회 finds 검색량 조회 and the other way round. Pages whose title matches come first, and results in the page's language come before the others. There is no stemming and no search by initial consonants.

Without these keys the search works as before: the query as typed, 8 results, 300 words per page.

## Offline hybrid search

Set `hybrid: true` under `modootoday.search` to emit `data-search-hybrid="1"` and lazily import `assets/js/modootoday/chrome/search/hybrid.js` on the first search:

```yaml
modootoday:
  search:
    hybrid: true
```

Ranking combines BM25F (`k1=1.2`, `b=0.75`, weights `title: 4`, `headings: 2.5`, `parent: 2`, `tags: 2`, `text: 1`) with cosine similarity over an optional Int8-quantized `search-vec.json` (or `search-<lang>-vec.json`) vector shard. When no vector shard is shipped, it falls back cleanly to BM25F plus character bigram overlap with zero external dependencies, zero `innerHTML`, and zero inline styles. Generate deterministic Int8 shards offline with `modootoday-stubs SRC --search-vectors --write` (Ruby) or `jekyll-modootoday build --emit-vectors` (Rust native).

A query starts at two characters, or at one Han, kana or Hangul character (표, 表). In the results, every matched word in the title and the snippet is a `mark`, underlined on a light tint of the primary color (in the one-line snippet, underlined only, so a match cut by the ellipsis leaves no tint); restyle it with `.mt-search-results mark`. The results close when Tab moves focus out of the search box, and Esc clears the query.

To log zero-result queries without cookies, set `modootoday.search.zero_endpoint` to a site-relative path (such as `/_analytics/search-zero`) or an `https://` URL without credentials. When configured, `assets/js/modootoday/chrome/search.js` lazily loads `assets/js/modootoday/chrome/search/zero.js`, debounces (`600ms`), deduplicates (max 32 per page load), and sends `{ "query": "..." }` (capped at 80 chars) with `credentials: "omit"` for header search, the search page, and the command palette. See [Edge AI, MCP, and search-zero analytics](system/edge-ai-analytics.md) for the matching Worker endpoint.

## Filter a list or table

For a long list or table on one page, add `filter:` to its `sections:` item, or to the front matter of a page without `sections:`:

```yaml
sections:
  - {name: tools, filter: true}
  - {name: plans, filter: {facet: 3}}
```

A field above the first list or table of that section shows only the items that contain every word typed, with the same matching as `compact: true`, and says how many are shown. `facet: 3` adds a button for each value in the table's third column. On a directory page, `filter_text: true` adds the same field above the cards. Without JavaScript every item stays visible. The [components page](../components/index.md) lists every `filter:` option, and the [submit page of the marketplace starter](https://modootoday.github.io/jekyll-theme-modootoday-marketplace-starter/submit/) shows both filters.
