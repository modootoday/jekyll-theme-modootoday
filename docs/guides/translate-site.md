---
nav_order: 85
title: Translate your site
description: The steps to publish your own site in more than one language, from the language list to the check that finds missing and outdated translations.
last_modified_at: 2026-12-19T19:07:06+00:00
---
# Translate your site

This page is for site authors. To translate the theme's own docs or interface strings, read [Translation rules](translation.md) instead. Each step below links the full rules in [Configuration](configuration.md#languages).

## Steps

1. List the languages in `_config.yml`. `lang:` is the default language; `languages` lists every language the site has, such as `[en, ko]`. Pages link their translations for search engines (`hreflang`) only when `url:` is set too; GitHub Pages fills it in, any other build needs it in `_config.yml`. The theme's own labels already come in 23 languages, so there is nothing to copy.
2. Translate each page as Markdown, beside its source (`guides/start.ko.md` next to `guides/start.md`, with `lang: ko` and `permalink: /ko/guides/start/`) or in a language folder (`ko/guides/start.md`, with a `defaults` scope that sets `lang: ko` for `path: ko`). Pages whose paths differ share a `ref:`. `translation_of: true` prints a note under the page's title (after the hero on a page that has one, in every layout) that it is a translation, with a link to the original: the default-language page with the same `ref:`, else the same address without the language prefix (a site path such as `/guides/start/` names another one). A `defaults` scope can set it for a whole language; leave it off pages that already carry a hand-written note, or the note shows twice.
3. Give every language a home page at `/<lang>/`, such as `index.ko.md` with `lang: ko` and `permalink: /ko/`. The language menu sends readers there from pages that have no translation.
4. Turn on the language menu with `language_switcher: header` or `footer`.
5. Put the labels that are your site's, such as `tabs.label`, in `_data/i18n/<lang>.yml` for each language, with any theme label you want to word differently. A dotted name is a nested key: `tabs.label` is written `tabs: {label: ...}`, as in the catalog example in [Configuration](configuration.md#languages). Post categories show as written; to translate them, give each category a label per language in `_data/categories.yml`, such as `guides: {ko: 가이드, ja: ガイド}`. Card kickers, the post footer and the category archive print the label, and links and anchors keep the name.
6. Set `full_languages` to the languages that translate every page, and run the check below after each build. It lists pages with no translation, and translations without `source_rev` or whose source changed since. It prints the current `source_rev` value; put it in the translation's front matter once the translation matches its source again. The offline pages that `modootoday-stubs --pwa` writes for each language need no `source_rev`; the check leaves them out.

```yaml
lang: en
modootoday:
  languages: [en, ko]
  full_languages: [ko]
  language_switcher: header
```

```sh
bundle exec modootoday-check . _site --i18n-pages
```

The findings are warnings; add `--strict` to make them fail, for example in CI. Add `--links` to find a language menu link to a missing home page.

To warn readers when a translation trails its default-language source, run `modootoday-stubs . --source-revs --write` to generate `_data/source_revs.yml` and set `modootoday.translation_lag: true` in `_config.yml` (you can also set `translation_outdated: true` on a single page). The notice uses `data-nosnippet` on `<span>` elements and zero client JavaScript.
