---
nav_order: 50
title: Roadmap
description: What the theme supports today, which stacks it runs on, and the themes of the work planned next.
last_modified_at: 2026-12-17T03:21:18+00:00
---
# Roadmap

## Supported now

- Every component on the [Components](../components/index.md) page, in light and dark, from inline text to page sections and site chrome.
- Every layout in the [Public API](api.md#layouts) list: `doc`, Page shells, Directory layouts, Detail pages, Marketing pages, Blog and news, Docs extras and Documents.
- Content rules (`md-components v1`) that stay plain GitHub Markdown, and a stable [public API](api.md).
- Canonical, `hreflang` and Open Graph tags by default; sitemap and feed when you add the plugins.
- A language switcher, interface labels in every language of the language list, and right-to-left scripts (see the [RTL kitchen sink](../components/kitchen-sink-rtl.md)).
- Markdown twins and `llms.txt` for AI agents ([AI agents](../guides/agents.md)).
- Diagrams, math and charts as static figures, and your own interactive elements ([Figures and widgets](../recipes/figures/index.md)).
- Pages generated from data files on classic GitHub Pages ([Generated pages](../recipes/generated-pages.md)), and header search with a list filter ([Search](../recipes/search.md)).
- A strict Content Security Policy ([CSP](../recipes/csp.md)).
- Documentation in English, Korean and Japanese.
- Five presets that restyle the whole site from one key, and three color inputs (accent, neutral, contrast); see [Presets](../guides/customize.md#presets) and [Brand tokens](../recipes/brand-tokens.md#three-color-inputs).
- Thirteen starter sites, each a template repository with a live demo ([Starter sites](../guides/install.md#starter-sites)).
- An installable site that can be read offline ([Installable site](../recipes/pwa.md)), feeds for blogs and releases, release pages and download tables.
- Heading anchor links, page footer links (edit this page, report an issue, a feedback question), a print stylesheet and crossfading page transitions.

## Compatibility

- The stacks the theme runs on are listed under [Install > Requirements](../guides/install.md#requirements).
- Changes to the public API are listed in the [Changelog](changelog.md); [Migrate and upgrade](../guides/upgrade.md) says what to change in a site.

## Next

The work planned next, in no promised order. New components and options are added without breaking existing sites.

- Search controls: per-page snippet controls, a `robots.txt` with a choice of AI crawler policies, a last-updated date stamped from git, and checker warnings where structured data misses what Google Search asks for a rich result.
- A podcast RSS feed written from episode pages, in the next release.
- A notice on a translated page that lags its source.
- Search results that open at the matching heading.
- Image zoom and a reading progress bar without script, and "make available offline" in the page actions menu.
- A contributors section and repository figures built at build time; comments only behind a click-to-load facade, after a decision on its CSP and privacy.

Later, each with its own design decision first: versioned docs, a command palette and web push.

Held for the next major version, when the markup contract can change: code line marks and a script-free tab switch ([the decision](https://github.com/modootoday/jekyll-theme-modootoday/blob/main/.spec/adr/20261216141824-code-line-marks-and-script-free-tabs-stay-out-of-1-x.adr.md)), and nested structured-data problems reported as errors instead of warnings.
