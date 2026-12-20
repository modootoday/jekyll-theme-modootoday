---
lang: ro
permalink: /ro/
source_rev: sha256:819c86ebc0b1
toc: false
hero: {visual: showcase}
title: Acasă
description: Documentație în Markdown simplu, ușor de citit pe GitHub, pe GitHub Pages și de agenții AI.
sections:
  - {c: features, name: why, cols: 2}
  - {c: tabs, name: quickstart}
  - journey
  - {c: cta, name: start}
last_modified_at: 2026-12-20T07:20:49+00:00
---
# Documentație care rămâne Markdown simplu

jekyll-theme-modootoday transformă GitHub Flavored Markdown standard într-un site de documentație curat. Același fișier se citește bine pe github.com, pe GitHub Pages și ca versiune Markdown pentru agenții AI.

[Începe](../guides/install.md) [Vezi componentele](../components/index.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## De ce tema modoo.today

- **Doar Markdown standard** — Alerte, tabele, liste și blocuri de cod. Fără HTML, Liquid sau extensii kramdown în paginile tale.
- **Funcționează pe GitHub Pages** — O temă doar cu Liquid pentru build-ul clasic `github-pages`, iar pentru restul, Jekyll 4.
- **Ușor de citit de agenți** — Fiecare pagină are o versiune Markdown identică byte cu byte, plus `llms.txt` și `llms-full.txt`.
- **Preseturi și site-uri de pornire** — Cinci [preseturi](../guides/customize.md#presets) schimbă aspectul unui site cu o singură cheie, iar treisprezece [site-uri de pornire](../guides/install.md#starter-sites) sunt depozite șablon cu demonstrații live.

## Pornire rapidă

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

## Drumul tău prin documentație

1. [Instalează](../guides/install.md) tema pe GitHub Pages sau Jekyll 4, ori copiază unul dintre cele treisprezece [site-uri de pornire](../guides/install.md#starter-sites) împreună cu demonstrația sa live.
2. [Scrie prima pagină](../guides/first-page.md) în Markdown simplu.
3. Alege dintre [componente](../components/index.md) și din [pagina cu toate componentele](../components/kitchen-sink.md).
4. Ajustează [configurația](../guides/configuration.md), alege unul dintre cele cinci [preseturi](../guides/customize.md#presets) și [personalizează](../guides/customize.md) aspectul cu tokenuri și `_sass`.
5. Fă site-ul [ușor de citit de agenți](../guides/agents.md) cu versiuni Markdown și `llms.txt`.

> [!NOTE]
> Această pagină este o traducere a [originalului în engleză](../index.md); în caz de diferențe, prevalează varianta în engleză. Ghidurile din linkuri sunt în engleză.

## Începe acum

[Instalează tema](../guides/install.md) [Vezi toate componentele](../components/kitchen-sink.md)
