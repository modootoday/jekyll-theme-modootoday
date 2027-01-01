---
nav_order: 10
title: Install
description: Add the theme to a classic GitHub Pages site or a Jekyll 4 site, start from a starter template, and check the build with the theme's checker.
summary: "Set remote_theme on classic GitHub Pages or add the gem for Jekyll 4, then verify the built site with modootoday-check."
sources:
  - {title: "GitHub Pages dependency versions", url: "https://pages.github.com/versions/"}
  - {title: "Jekyll installation docs", url: "https://jekyllrb.com/docs/installation/"}
sections:
  - requirements
  - {c: tabs, name: methods}
  - minimal
  - check
  - starters
  - next
last_modified_at: 2027-01-01T09:46:10+00:00
---
# Install

Pick the build you already use. All three read the same Markdown.

## Requirements

- GitHub Pages with `remote_theme`: the classic build (`github-pages` 232, Jekyll 3.10).
- Jekyll 4.4 with the theme gem, on Ruby 3.3 or 3.4.
- The oldest Jekyll the tests run on is 3.9.

![Comparison of Track A classic GitHub Pages using remote_theme and Track B Jekyll 4 or Actions using the theme gem.](../assets/images/diagrams/install-tracks.svg#light)

*Pick Track A for classic GitHub Pages or Track B for Jekyll 4 and custom CI.*

## Choose a method

### GitHub Pages

```yaml
# _config.yml (to build locally, see the github-pages gem tab)
remote_theme: modootoday/jekyll-theme-modootoday@v2.23.1
plugins: [jekyll-remote-theme]
```

### Jekyll 4

```ruby
# Gemfile
source "https://rubygems.org"
gem "jekyll", "~> 4.4"
gem "jekyll-theme-modootoday", "~> 2.23"
gem "jekyll-relative-links", group: :jekyll_plugins   # .md links become page URLs, as on GitHub Pages
```

### github-pages gem

```ruby
# Gemfile (reproduce GitHub Pages locally)
source "https://rubygems.org"
gem "github-pages", "~> 232", group: :jekyll_plugins
```

## Minimal configuration

Use pretty permalinks and the `doc` layout for every page:

```yaml
theme: jekyll-theme-modootoday
lang: en
permalink: pretty
markdown: kramdown
kramdown: {input: GFM}
sass: {style: compressed, silence_deprecations: [import, global-builtin]}   # compressed CSS; Jekyll 4: no @import notices
relative_links: {collections: true}                      # .md links in posts become URLs too
defaults:
  - {scope: {path: ""}, values: {layout: doc}}
```

> [!TIP]
> With `remote_theme`, replace the `theme:` line with the two `remote_theme` lines from the GitHub Pages tab.
>
> To build that site on your machine with the github-pages gem, also add `repository: <owner>/<name>` (your GitHub repository), or set the environment variable `PAGES_REPO_NWO=<owner>/<name>`. Without either, outside a clone with a GitHub `origin` remote, the build stops with "No repo name found. Specify using PAGES_REPO_NWO environment variables, 'repository' in your configuration, or set up an 'origin' git remote pointing to your github.com repository." GitHub Pages itself sets it.

The `sass:` line writes compressed CSS, which the theme's size caps and the page weights in [Performance](performance.md) assume; left out, a Jekyll 4 build writes expanded CSS and a local Jekyll 3 build compact CSS, both larger, while GitHub Pages compresses on its own. It also keeps a Jekyll 4 build from printing thousands of Dart Sass notices about `@import`.

Links that name a Markdown file, such as `upgrade.md`, open on github.com, and the jekyll-relative-links plugin turns them into page URLs in the build. GitHub Pages runs it by itself, but Jekyll 4 does not, so the Jekyll 4 tab's Gemfile adds it: without it those links stay `.md` in the HTML and reach no page, which `modootoday-check --links` reports.

## Verify the build

`--twins` also checks the files the theme publishes for AI agents ([AI agents](agents.md)): a Markdown twin of each page, and `llms.txt` and `llms-full.txt`. On Jekyll 4, add `plugins: [jekyll-theme-modootoday]` and the build makes them. On classic GitHub Pages, run `modootoday-stubs . --twins --write` once to add a twin stub beside each page, and add two files at the site root that hold only front matter: `llms.txt` with `layout: llms` and `llms-full.txt` with `layout: llms-full`. Error pages (`layout: error`, such as `404.md`) never get a twin; any other page that should not have one sets `twin: false`. To check only the Markdown, leave `--twins` out.

```sh
bundle exec jekyll build
bundle exec modootoday-check . _site --twins
```

The checker reports any syntax that would not render the same on github.com.

Add `--links` to also check the built site's links: same-site links to missing pages and `#` links to missing anchors. It needs the nokogiri gem, which the `github-pages` bundle already includes; elsewhere add `gem "nokogiri"` to the Gemfile and run `bundle install`. A checker run without Bundler, such as one installed with `gem install`, needs `gem install nokogiri` instead. Without nokogiri, `--links` fails the run with an error that says to add `gem "nokogiri"`.

A `remote_theme` site has no Gemfile entry for the theme, so `bundle exec modootoday-check` is not available. Install the gem once, at the same minor version as the theme tag, and run the checker on the built site:

```sh
gem install jekyll-theme-modootoday -v '~> 2.23'
modootoday-check . _site --twins
```

If the shell cannot find `modootoday-check`, the gem's bin directory is not on `PATH`: run `ruby -S modootoday-check . _site --twins`. If it stops with `can't find gem jekyll-theme-modootoday (Gem::GemNotFoundException)`, the script on `PATH` belongs to another gem location (another Ruby, or `GEM_HOME`/`GEM_PATH` set by a version manager). Point Ruby at the place `gem install` used:

```sh
GEM_PATH="$(gem env gemdir)" ruby -S modootoday-check . _site --twins
```

Without installing a gem, run the checker from the release source. It needs only Ruby:

```sh
curl -sL https://github.com/modootoday/jekyll-theme-modootoday/archive/refs/tags/v2.23.1.tar.gz | tar xz -C /tmp
ruby /tmp/jekyll-theme-modootoday-2.23.1/exe/modootoday-check . _site --twins
```

Use the tag your `remote_theme` line names.

In GitHub Actions, add the same two lines as a step after the build, for example `run: gem install jekyll-theme-modootoday -v '~> 2.23' && modootoday-check docs docs/_site --twins`.

Two warnings from the `github-pages` gem are harmless: `To use retry middleware with Faraday v2.0+, install faraday-retry gem` (the remote theme download still works), and Sass notices about `@import`. GitHub Pages uses an older Sass that does not read the `sass: silence_deprecations` option, so the notices appear even when your `_config.yml` sets it. The build output is correct either way.

## Starter sites

The theme has fourteen starter sites. Each is a template repository on GitHub with its own live demo, and most set one of the [presets](customize.md#presets):

| Starter | What it shows | Preset | Live demo |
| --- | --- | --- | --- |
| [docs](https://github.com/modootoday/jekyll-theme-modootoday-docs-starter) | a guide, pages from data, Korean and Japanese in `ko/` and `ja/` | `terminal` | [Demo](https://modootoday.github.io/jekyll-theme-modootoday-docs-starter/ "new-window") |
| [blog](https://github.com/modootoday/jekyll-theme-modootoday-blog-starter) | posts, an author page, an archive and a feed | `editorial` | [Demo](https://modootoday.github.io/jekyll-theme-modootoday-blog-starter/ "new-window") |
| [landing](https://github.com/modootoday/jekyll-theme-modootoday-landing-starter) | a hero, pricing and a legal page | `product` | [Demo](https://modootoday.github.io/jekyll-theme-modootoday-landing-starter/ "new-window") |
| [saas](https://github.com/modootoday/jekyll-theme-modootoday-saas-starter) | features, pricing, customers, a changelog and a roadmap | `product` | [Demo](https://modootoday.github.io/jekyll-theme-modootoday-saas-starter/ "new-window") |
| [help-center](https://github.com/modootoday/jekyll-theme-modootoday-help-center-starter) | topic hubs, articles, questions and a glossary in English, Korean and Japanese | none (base look) | [Demo](https://modootoday.github.io/jekyll-theme-modootoday-help-center-starter/ "new-window") |
| [portfolio](https://github.com/modootoday/jekyll-theme-modootoday-portfolio-starter) | work with project pages, a resume, a link page and a contact form | `studio` | [Demo](https://modootoday.github.io/jekyll-theme-modootoday-portfolio-starter/ "new-window") |
| [company](https://github.com/modootoday/jekyll-theme-modootoday-company-starter) | a team page and open positions | `studio` | [Demo](https://modootoday.github.io/jekyll-theme-modootoday-company-starter/ "new-window") |
| [oss](https://github.com/modootoday/jekyll-theme-modootoday-oss-starter) | install steps, releases and sponsors | `terminal` | [Demo](https://modootoday.github.io/jekyll-theme-modootoday-oss-starter/ "new-window") |
| [course](https://github.com/modootoday/jekyll-theme-modootoday-course-starter) | a syllabus, lessons and a handbook | none (base look) | [Demo](https://modootoday.github.io/jekyll-theme-modootoday-course-starter/ "new-window") |
| [newsroom](https://github.com/modootoday/jekyll-theme-modootoday-newsroom-starter) | a front page, sections and articles | `editorial` | [Demo](https://modootoday.github.io/jekyll-theme-modootoday-newsroom-starter/ "new-window") |
| [conference](https://github.com/modootoday/jekyll-theme-modootoday-conference-starter) | a schedule, session pages and a venue | `stage` | [Demo](https://modootoday.github.io/jekyll-theme-modootoday-conference-starter/ "new-window") |
| [podcast](https://github.com/modootoday/jekyll-theme-modootoday-podcast-starter) | episodes with audio, show notes and a subscribe page | `stage` | [Demo](https://modootoday.github.io/jekyll-theme-modootoday-podcast-starter/ "new-window") |
| [marketplace](https://github.com/modootoday/jekyll-theme-modootoday-marketplace-starter) | plugins and skills with filters, publishers and a policy | `product` | [Demo](https://modootoday.github.io/jekyll-theme-modootoday-marketplace-starter/ "new-window") |
| [print](https://github.com/modootoday/jekyll-theme-modootoday-print-starter) | a workbook and a paper that read on the web and print on A4 or Letter | none (base look) | [Demo](https://modootoday.github.io/jekyll-theme-modootoday-print-starter/ "new-window") |

To start from one, open its repository, choose **Use this template** and turn on GitHub Pages with GitHub Actions as the source. The copy loads the theme with `remote_theme` and has a `Gemfile`, a `README.md`, the stubs, and a Pages workflow that builds the site, runs `modootoday-check` and deploys it. It also has `_config.demo.yml`, the settings of that starter's own live demo (the [showcase](../reference/showcase.md) bar or pill and `noindex`). The workflow merges them into the build only in the starter's own repository, so your copy builds without them, and you can delete the file. For Jekyll 4 with the theme gem, run `bundle exec rake starters:render` in a clone of the theme repository (with `--recurse-submodules`) and copy `pkg/starters/jekyll4/<name>/` instead.

## Try the next release

This is optional. To try changes that are on the main branch but not released yet, point the theme at `main` instead of a release. Replace the theme's existing line with this one rather than adding it: Bundler refuses a Gemfile that lists the same gem twice.

```ruby
# Gemfile
gem "jekyll-theme-modootoday", git: "https://github.com/modootoday/jekyll-theme-modootoday", branch: "main"
```

```yaml
# _config.yml with remote_theme
remote_theme: modootoday/jekyll-theme-modootoday@main
```

Run `bundle install`, and later `bundle update jekyll-theme-modootoday` to move to the newest commit. `bundle info jekyll-theme-modootoday` shows the version and the short commit you have; the full commit is the `revision:` line under `GIT` in `Gemfile.lock`. With the Gemfile line, `bundle exec modootoday-check` runs the checker from the same commit. The main branch can change at any time, so pin a release again before you publish the site.
