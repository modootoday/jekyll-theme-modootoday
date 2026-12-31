---
toc: false
hero: {visual: showcase}
title: Home
description: Plain Markdown in, polished docs out — on GitHub, GitHub Pages and for AI agents.
sections:
  - {c: features, name: why, cols: 2}
  - {c: tabs, name: quickstart}
  - journey
  - {c: cta, name: start}
last_modified_at: 2026-12-31T06:53:45+00:00
---
# Docs that stay plain Markdown

Turn standard GitHub Flavored Markdown into a fast docs site. One source file reads well on github.com, on GitHub Pages, and for AI agents.

[Get started](guides/install.md) [Browse components](components/index.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## Why modoo.today theme

- **Only standard Markdown** — Alerts, tables, lists and code blocks. No HTML, Liquid, or kramdown extras in your pages.
- **Works on GitHub Pages** — Liquid-only for classic `github-pages` builds, and full Jekyll 4 support everywhere else.
- **Agent-readable** — Every page publishes a source-text Markdown twin alongside `llms.txt` and `llms-full.txt`.
- **Presets and starters** — Five [presets](guides/customize.md#presets) restyle a site from one key; fourteen [starter sites](guides/install.md#starter-sites) ship with live demos.

![One plain Markdown file renders natively on GitHub, builds into an HTML and CSS site, and publishes Markdown twins, llms.txt, and SKILL.md for AI agents.](assets/images/diagrams/one-source-pipeline.svg#light)

*One GFM source outputs GitHub docs, the web site, and AI twin files.*

## Quick start

### remote_theme

```yaml
remote_theme: modootoday/jekyll-theme-modootoday@v2.20.0
plugins: [jekyll-remote-theme]
```

### Gemfile

```ruby
gem "jekyll-theme-modootoday", "~> 2.20"
```

### _config.yml

```yaml
theme: jekyll-theme-modootoday
permalink: pretty
```

## Your path through the docs

1. [Install](guides/install.md) the theme on GitHub Pages or Jekyll 4, or copy one of the fourteen [starter sites](guides/install.md#starter-sites) and its live demo.
2. [Write your first page](guides/first-page.md) with plain Markdown.
3. Pick from the [components](components/index.md) and the [kitchen sink](components/kitchen-sink.md).
4. Tune it in [configuration](guides/configuration.md), pick one of five [presets](guides/customize.md#presets), and [customize](guides/customize.md) the look with tokens and `_sass`.
5. Make it [readable by agents](guides/agents.md) with twins and `llms.txt`.

## Start now

[Install the theme](guides/install.md) [See every component](components/kitchen-sink.md)
