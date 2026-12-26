---
lang: de
permalink: /de/
source_rev: sha256:ab8d5a714bf0
toc: false
hero: {visual: showcase}
title: Startseite
description: Dokumentation in reinem Markdown, gut lesbar auf GitHub, in GitHub Pages und für KI-Agenten.
sections:
  - {c: features, name: why, cols: 2}
  - {c: tabs, name: quickstart}
  - journey
  - {c: cta, name: start}
last_modified_at: 2026-12-26T11:57:44+00:00
---
# Dokumentation, die reines Markdown bleibt

jekyll-theme-modootoday macht aus standardmäßigem GitHub Flavored Markdown eine aufgeräumte Dokumentationsseite. Dieselbe Datei liest sich gut auf github.com, in GitHub Pages und als Markdown-Fassung für KI-Agenten.

[Loslegen](../guides/install.md) [Komponenten ansehen](../components/index.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## Warum das modoo.today Theme

- **Nur Standard-Markdown** — Hinweise, Tabellen, Listen und Codeblöcke. Kein HTML, kein Liquid und keine kramdown-Erweiterungen in Ihren Seiten.
- **Läuft in GitHub Pages** — Ein reines Liquid-Theme für den klassischen `github-pages`-Build, für alles andere Jekyll 4.
- **Für Agenten lesbar** — Jede Seite hat eine bytegleiche Markdown-Fassung, dazu `llms.txt` und `llms-full.txt`.
- **Presets und Starter** — Fünf [Presets](../guides/customize.md#presets) gestalten eine Seite mit einem einzigen Schlüssel um, und dreizehn [Starter-Seiten](../guides/install.md#starter-sites) laufen als Vorlagen-Repositorys mit Live-Demos.

## Schnellstart

### remote_theme

```yaml
remote_theme: modootoday/jekyll-theme-modootoday@v2.11.2
plugins: [jekyll-remote-theme]
```

### Gemfile

```ruby
gem "jekyll-theme-modootoday", "~> 2.11"
```

### _config.yml

```yaml
theme: jekyll-theme-modootoday
permalink: pretty
```

## Ihr Weg durch die Dokumentation

1. [Installieren](../guides/install.md) Sie das Theme in GitHub Pages oder Jekyll 4, oder kopieren Sie eine der dreizehn [Starter-Seiten](../guides/install.md#starter-sites) samt Live-Demo.
2. [Schreiben Sie Ihre erste Seite](../guides/first-page.md) in reinem Markdown.
3. Wählen Sie aus den [Komponenten](../components/index.md) und der [Gesamtübersicht](../components/kitchen-sink.md).
4. Passen Sie die [Konfiguration](../guides/configuration.md) an, wählen Sie eines der fünf [Presets](../guides/customize.md#presets) und [gestalten Sie das Aussehen](../guides/customize.md) mit Tokens und `_sass`.
5. Machen Sie die Seite mit Markdown-Fassungen und `llms.txt` [für Agenten lesbar](../guides/agents.md).

> [!NOTE]
> Diese Seite ist eine Übersetzung des [englischen Originals](../index.md); bei Abweichungen gilt die englische Fassung. Die verlinkten Anleitungen sind auf Englisch.

## Jetzt starten

[Theme installieren](../guides/install.md) [Alle Komponenten ansehen](../components/kitchen-sink.md)
