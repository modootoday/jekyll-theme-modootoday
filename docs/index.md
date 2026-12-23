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
last_modified_at: 2026-12-23T06:12:38+00:00
---
# Docs that stay plain Markdown

jekyll-theme-modootoday turns standard GitHub Flavored Markdown into a clean documentation site. The same file reads well on github.com, on GitHub Pages and as a Markdown twin for AI agents.

[Get started](guides/install.md) [Browse components](components/index.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## Why modoo.today theme

- **Only standard Markdown** — Alerts, tables, lists and code blocks. No HTML, no Liquid, no kramdown extras in your pages.
- **Works on GitHub Pages** — Liquid-only theme for the classic `github-pages` build, and Jekyll 4 for everything else.
- **Agent-readable** — Every page has a Markdown twin of its source text, plus `llms.txt` and `llms-full.txt`.
- **Presets and starters** — Five [presets](guides/customize.md#presets) restyle a site from one key, and thirteen [starter sites](guides/install.md#starter-sites) run as template repositories with live demos.

## Quick start

### remote_theme

```yaml
remote_theme: modootoday/jekyll-theme-modootoday@v1.21.0
plugins: [jekyll-remote-theme]
```

### Gemfile

```ruby
gem "jekyll-theme-modootoday", "~> 1.21"
```

### _config.yml

```yaml
theme: jekyll-theme-modootoday
permalink: pretty
```

## Your path through the docs

1. [Install](guides/install.md) the theme on GitHub Pages or Jekyll 4, or copy one of the thirteen [starter sites](guides/install.md#starter-sites) and its live demo.
2. [Write your first page](guides/first-page.md) with plain Markdown.
3. Pick from the [components](components/index.md) and the [kitchen sink](components/kitchen-sink.md).
4. Tune it in [configuration](guides/configuration.md), pick one of five [presets](guides/customize.md#presets), and [customize](guides/customize.md) the look with tokens and `_sass`.
5. Make it [readable by agents](guides/agents.md) with twins and `llms.txt`.

## Start now

[Install the theme](guides/install.md) [See every component](components/kitchen-sink.md)
