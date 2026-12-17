---
id: adr:modootoday/20261217053059
title: Front matter summary and sources print an answer-first summary and a Sources section
status: active
created: 2026-12-17T05:30:59Z
updated: 2026-12-17T05:30:59Z
rel:
  governs: [_layouts]
---

# Front matter summary and sources print an answer-first summary and a Sources section

## Context

Research 20261216220134 (item 13, sections 3.4 and 3.5) found that the cheapest lever a theme has for answer engines and generative search is authoring support, not new metadata: Aggarwal et al., "GEO: Generative Engine Optimization" (KDD '24, https://arxiv.org/abs/2311.09735) measured the largest gains from citing sources, adding quotations and adding statistics, and Google says no special markup or files are needed for its AI features (https://developers.google.com/search/docs/fundamentals/ai-optimization-guide). Google's structured data policy says not to mark up content readers cannot see. News articles already printed `sources:` at their end; docs and other posts had no way to.

## Decision

- Front matter `summary:` (one line of plain text) prints under the title of a docs page (any layout built on `doc`) and of a post, in a `p.mt-summary` block that starts with the label "Summary" from the interface catalogs (key `answer.summary`). The text is escaped; it is not Markdown.
- Front matter `sources:` (a list of `{title, url}` maps or strings) prints at the end of the article as `section.mt-sources` with an `h2` (the existing `blog.sources` label) and an ordered list. A title is a `cite`, linked when `url` is an `http(s)` address or a site path; strings print as escaped text. News articles keep their end notes (`news/notes.html`), and a page never prints two Sources sections.
- JSON-LD: `summary:` is the main node's `abstract` and `sources:` its `citation` (a `CreativeWork` with `name` and `url` per map, text per string), on `#main` for article types and on `#webpage` otherwise, unless front matter `schema:` sets them. They are printed only when the rendered page holds the visible block (the `data-part` markers in the content `default.html` receives), so a layout that does not print the blocks gets no markup; `modootoday-check` warns when the keys are set on a layout whose chain does not reach `doc`. `description` keeps its sources (`description:`, the excerpt, the site), so it still agrees with Open Graph.
- The Markdown twin and `llms-full.txt` frame the source body: a first line `> **Summary:** <text>` and a blank line before it, and after it a blank line, `## Sources` and a numbered list of `[title](<url>)` links (site paths made absolute when `url:` is set). `modootoday-check --twins` removes the frame before it compares the body.
- Both keys are opt-in. A sheet of its own (`content/answer.css`, gzip cap in the registry) is linked only by pages that print either block.
- `modootoday-check` reports a `summary:` that is not text, warns past 300 characters, and reports a `sources:` that is not a list, an empty item, a map without `title:` or `url:`, unknown keys, and a `url` that is not an `http(s)` URL or a site path.

## Consequences

- Authors get a visible, sourced answer and the same text in the machine-readable copies, with nothing marked up that readers do not see.
- News articles' `sources:` also become `citation` in their JSON-LD.
- A twin of a page with these keys is no longer the byte-exact source body; the checker knows the frame.
