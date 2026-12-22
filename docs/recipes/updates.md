---
nav_order: 28
title: Tell readers about updates
description: Feeds, GitHub release notifications, an email form and the app's notice tell readers what changed; rebuild the site when a release is published.
last_modified_at: 2026-12-22T23:34:15+00:00
---
# Tell readers about updates

A static site cannot reach its readers on its own, so the theme gives readers ways to pick up the news when they want it. Choose the channels that suit your readers; each one works without the others.

| Channel | Who it suits | What you set up |
|---|---|---|
| Atom feed | readers with a feed reader, and tools that watch sites | a `feed.xml` page per language |
| GitHub release notifications | people who use your project on GitHub | nothing beyond publishing releases on GitHub |
| Email form | readers who want an email when something ships | a `c: subscribe` section and a mail service |
| Update notice | readers of the installed app | `modootoday.pwa` |
| Release banner | every visitor, on every page | `banner: {release: latest}` |

## Feeds

Add a `feed.xml` page with `layout: feed` at the site root and in each language folder; the theme writes the feed itself, so no plugin is needed. With `modootoday.feed: true`, every page then links its language's feed in the head, so a feed reader finds it from any page address. Blog, author and archive pages also show a Subscribe link to their feed (front matter `feed:`). See [Authors and feeds](../layouts/blog-news/index.md#authors-and-feeds). A feed is a file on your site: nobody signs up, and you learn nothing about who reads it.

A changelog page can have a feed of its own, one entry per release: a `changelog.xml` with `layout: feed` and `feed_source:`, linked from the changelog page with `feed:`. See [Changelog](../layouts/docs-extra/index.md#changelog) in Docs extras for the two files.

When you publish releases on GitHub, GitHub keeps a feed of them at `https://github.com/OWNER/REPO/releases.atom`. Front matter `releases_feed: true` on your changelog or download page links it for readers who want releases only.

## GitHub release notifications

Readers with a GitHub account can open your repository, choose Watch, then Custom, and tick Releases. GitHub then tells them about each release you publish, on GitHub or by email, as they set in their [notification settings](https://docs.github.com/en/subscriptions-and-notifications/get-started/configuring-notifications). Say so on your install or changelog page.

## An email form

A `c: subscribe` section prints your text and an email form that posts to your mail service (`modootoday.subscribe.action`). The service keeps the addresses and sends the emails; the theme only draws the form. See [Subscribe](../components/index.md#subscribe).

## The installed app

With `modootoday.pwa` on, an open app shows a short notice when a deploy changes the theme files, and pages always come from the network first. See [Updates](pwa.md#updates) in the installable site recipe. The notice reaches only readers who have the site open; it is not a notification.

## A release banner

`modootoday.banner: {release: latest}` puts "X.Y.Z is out." (the release version) and a What's new link to the release on every page, read from `site.github` when the site is built; prereleases are left out. The field is `site.github.latest_release` (its `tag_name` and `html_url`); a leading `v` of the tag is dropped, so `vX.Y.Z` also shows as X.Y.Z. When the build has no latest release, because the repository has published none yet or the build has no GitHub metadata, no banner is shown, and `modootoday-check` warns that the built home page has no release banner. It changes only when the site is rebuilt, so pair it with a rebuild on each release (below). Outside GitHub Pages, either set a `github:` map with `latest_release` in `_config.yml`, which stands in for `site.github` (see [the example in Head and SEO](../guides/configuration.md#head-and-seo)), or give `release: {version, url}` instead.

## Push notifications (opt-in)

The theme ships no push server of its own, so the channels above need no backend and stay off by default. If you operate your own Web Push endpoint, opt in with `modootoday.pwa.push` and a `c: push` section (see [Installable site](pwa.md#web-push)). The browser requests permission only when a reader clicks the button, and zero push code runs when the setting is omitted.

## Rebuild when a release is published

GitHub Pages builds your site when you push. Data the build reads from GitHub, such as releases or repository details in `site.github`, therefore stays as it was at the last push: publishing a release does not rebuild the site.

The starters' Pages workflow (`.github/workflows/pages.yml`) rebuilds the default branch when a release is published, and it carries a weekly rebuild you turn on by uncommenting `schedule`. In your own [Pages workflow](https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages), add the same triggers:

```yaml
on:
  push:
    branches: [main]
  release:
    types: [published]
  schedule:
    - cron: "17 3 * * 1"   # Mondays at 03:17 UTC
```

- A release run starts on the release's tag, and the `github-pages` environment usually lets only the default branch deploy. The starters' workflow therefore starts itself again on the default branch (`gh workflow run pages.yml --ref main`, which needs `permissions: actions: write`) instead of building the tag.
- GitHub turns a scheduled workflow off after 60 days without activity in a public repository. Turn it back on in the Actions tab.
- A site that GitHub builds from a branch (Settings, Pages, Deploy from a branch) has no workflow to add triggers to. Push a commit after the release, or switch the Pages source to GitHub Actions.
