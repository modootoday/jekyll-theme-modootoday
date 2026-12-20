---
lang: pl
permalink: /pl/
source_rev: sha256:819c86ebc0b1
toc: false
hero: {visual: showcase}
title: Strona główna
description: Dokumentacja w zwykłym Markdownie, czytelna na GitHubie, w GitHub Pages i dla agentów AI.
sections:
  - {c: features, name: why, cols: 2}
  - {c: tabs, name: quickstart}
  - journey
  - {c: cta, name: start}
last_modified_at: 2026-12-20T07:20:49+00:00
---
# Dokumentacja, która pozostaje zwykłym Markdownem

jekyll-theme-modootoday zamienia standardowy GitHub Flavored Markdown w przejrzystą witrynę z dokumentacją. Ten sam plik dobrze się czyta na github.com, w GitHub Pages i jako wersja Markdown dla agentów AI.

[Zacznij](../guides/install.md) [Przeglądaj komponenty](../components/index.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## Dlaczego motyw modoo.today

- **Tylko standardowy Markdown** — Alerty, tabele, listy i bloki kodu. Bez HTML, Liquid i rozszerzeń kramdown na stronach.
- **Działa w GitHub Pages** — Motyw oparty wyłącznie na Liquid dla klasycznej kompilacji `github-pages`, a w pozostałych przypadkach Jekyll 4.
- **Czytelna dla agentów** — Każda strona ma identyczną co do bajtu wersję Markdown oraz pliki `llms.txt` i `llms-full.txt`.
- **Presety i strony startowe** — Pięć [presetów](../guides/customize.md#presets) zmienia wygląd strony jednym kluczem, a trzynaście [stron startowych](../guides/install.md#starter-sites) działa jako repozytoria szablonów z wersjami demo na żywo.

## Szybki start

### remote_theme

```yaml
remote_theme: modootoday/jekyll-theme-modootoday@v1.14.0
plugins: [jekyll-remote-theme]
```

### Gemfile

```ruby
gem "jekyll-theme-modootoday", "~> 1.14"
```

### _config.yml

```yaml
theme: jekyll-theme-modootoday
permalink: pretty
```

## Jak czytać dokumentację

1. [Zainstaluj](../guides/install.md) motyw w GitHub Pages lub Jekyll 4 albo skopiuj jedną z trzynastu [stron startowych](../guides/install.md#starter-sites) razem z jej wersją demo.
2. [Napisz pierwszą stronę](../guides/first-page.md) w zwykłym Markdownie.
3. Wybierz spośród [komponentów](../components/index.md) i na [stronie ze wszystkimi komponentami](../components/kitchen-sink.md).
4. Dostosuj [konfigurację](../guides/configuration.md), wybierz jeden z pięciu [presetów](../guides/customize.md#presets) i [zmień wygląd](../guides/customize.md) za pomocą tokenów i `_sass`.
5. Spraw, by witryna była [czytelna dla agentów](../guides/agents.md) dzięki wersjom Markdown i `llms.txt`.

> [!NOTE]
> Ta strona jest tłumaczeniem [angielskiego oryginału](../index.md); w razie rozbieżności obowiązuje wersja angielska. Podlinkowane przewodniki są po angielsku.

## Zacznij teraz

[Zainstaluj motyw](../guides/install.md) [Zobacz wszystkie komponenty](../components/kitchen-sink.md)
