---
lang: it
permalink: /it/
source_rev: sha256:819c86ebc0b1
toc: false
hero: {visual: showcase}
title: Home
description: Documentazione in Markdown semplice, leggibile su GitHub, su GitHub Pages e dagli agenti IA.
sections:
  - {c: features, name: why, cols: 2}
  - {c: tabs, name: quickstart}
  - journey
  - {c: cta, name: start}
last_modified_at: 2026-12-23T21:58:39+00:00
---
# Documentazione che resta Markdown semplice

jekyll-theme-modootoday trasforma il GitHub Flavored Markdown standard in un sito di documentazione pulito. Lo stesso file si legge bene su github.com, su GitHub Pages e come versione Markdown per gli agenti IA.

[Inizia](../guides/install.md) [Sfoglia i componenti](../components/index.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## Perché il tema modoo.today

- **Solo Markdown standard** — Avvisi, tabelle, elenchi e blocchi di codice. Niente HTML, Liquid o estensioni kramdown nelle tue pagine.
- **Funziona su GitHub Pages** — Un tema solo Liquid per la build classica `github-pages`, e Jekyll 4 per tutto il resto.
- **Leggibile dagli agenti** — Ogni pagina ha una versione Markdown identica byte per byte, oltre a `llms.txt` e `llms-full.txt`.
- **Preset e siti di partenza** — Cinque [preset](../guides/customize.md#presets) cambiano lo stile di un sito con una sola chiave, e tredici [siti di partenza](../guides/install.md#starter-sites) sono repository modello con demo dal vivo.

## Avvio rapido

### remote_theme

```yaml
remote_theme: modootoday/jekyll-theme-modootoday@v1.23.0
plugins: [jekyll-remote-theme]
```

### Gemfile

```ruby
gem "jekyll-theme-modootoday", "~> 1.23"
```

### _config.yml

```yaml
theme: jekyll-theme-modootoday
permalink: pretty
```

## Il tuo percorso nella documentazione

1. [Installa](../guides/install.md) il tema su GitHub Pages o Jekyll 4, oppure copia uno dei tredici [siti di partenza](../guides/install.md#starter-sites) con la sua demo dal vivo.
2. [Scrivi la tua prima pagina](../guides/first-page.md) in Markdown semplice.
3. Scegli tra i [componenti](../components/index.md) e la [pagina con tutti i componenti](../components/kitchen-sink.md).
4. Regola la [configurazione](../guides/configuration.md), scegli uno dei cinque [preset](../guides/customize.md#presets) e [personalizza](../guides/customize.md) l’aspetto con i token e `_sass`.
5. Rendi il sito [leggibile dagli agenti](../guides/agents.md) con le versioni Markdown e `llms.txt`.

> [!NOTE]
> Questa pagina è una traduzione dell’[originale inglese](../index.md); in caso di differenze vale la versione inglese. Le guide collegate sono in inglese.

## Inizia ora

[Installa il tema](../guides/install.md) [Vedi tutti i componenti](../components/kitchen-sink.md)
