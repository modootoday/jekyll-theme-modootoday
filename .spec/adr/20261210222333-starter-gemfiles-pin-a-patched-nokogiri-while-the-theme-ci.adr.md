---
id: adr:modootoday/20261210222333
title: Starter Gemfiles pin a patched nokogiri while the theme CI keeps the GitHub Pages one
status: active
created: 2026-12-10T22:23:33Z
updated: 2026-12-10T22:23:43Z
rel:
  governs: [script/starters/theme.rb]
  depends_on: [adr:modootoday/20261110020841]
---

# Starter Gemfiles pin a patched nokogiri while the theme CI keeps the GitHub Pages one

## Context

`gemfiles/github-pages.gemfile` pins nokogiri 1.16.7 because the GitHub Pages builder (pages.github.com/versions.json, `actions/jekyll-build-pages` v1.0.13) still runs it, and [[adr:modootoday/20261110020841]] keeps that set out of Dependabot. The starters' github-pages Gemfile took the same line. That Gemfile is used only for local builds (`bundle exec jekyll serve`, the checker's `--links`): the published Pages build reads no Gemfile. 1.16.7 sits in the ranges of eighteen nokogiri advisories (libxml2 and libxslt CVEs among them, fixed by 1.19.5), so every starter repository, and every site created from one, carried them.

## Decision

- **Starters:** the rendered github-pages starter Gemfile pins nokogiri 1.19.7, the newest release older than two weeks and outside every published advisory range. `Starters::Theme::STARTER_PINS` holds the override; every other gem line still comes from the stack's Gemfile.
- **Theme CI:** `gemfiles/github-pages.gemfile` keeps 1.16.7, so the github-pages job still tests the set GitHub Pages runs. nokogiri stays ignored by Dependabot there.
- **Moving the pin:** raise it when an advisory covers it, to the newest release older than two weeks; drop the override once GitHub Pages runs a nokogiri outside every advisory range.

## Consequences

- A local starter build no longer uses the exact nokogiri of GitHub Pages. nokogiri only parses HTML for plugins and the checker; Jekyll's output does not depend on its version.
- nokogiri 1.19 needs Ruby 3.2 or newer; the theme already needs 3.3.
