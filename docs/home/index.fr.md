---
lang: fr
permalink: /fr/
source_rev: sha256:ab8d5a714bf0
toc: false
hero: {visual: showcase}
title: Accueil
description: Une documentation en Markdown simple, lisible sur GitHub, sur GitHub Pages et par les agents d’IA.
sections:
  - {c: features, name: why, cols: 2}
  - {c: tabs, name: quickstart}
  - journey
  - {c: cta, name: start}
last_modified_at: 2026-12-26T11:00:05+00:00
---
# Une documentation qui reste du Markdown simple

jekyll-theme-modootoday transforme du GitHub Flavored Markdown standard en un site de documentation soigné. Le même fichier se lit bien sur github.com, sur GitHub Pages et sous forme de version Markdown pour les agents d’IA.

[Commencer](../guides/install.md) [Parcourir les composants](../components/index.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## Pourquoi le thème modoo.today

- **Uniquement du Markdown standard** — Alertes, tableaux, listes et blocs de code. Pas de HTML, pas de Liquid, pas d’extensions kramdown dans vos pages.
- **Compatible GitHub Pages** — Un thème uniquement en Liquid pour la compilation classique `github-pages`, et Jekyll 4 pour tout le reste.
- **Lisible par les agents** — Chaque page dispose d’une version Markdown identique octet par octet, ainsi que de `llms.txt` et `llms-full.txt`.
- **Préréglages et sites de départ** — Cinq [préréglages](../guides/customize.md#presets) changent le style d’un site avec une seule clé, et treize [sites de départ](../guides/install.md#starter-sites) sont des dépôts modèles avec une démo en ligne.

## Démarrage rapide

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

## Votre parcours dans la documentation

1. [Installez](../guides/install.md) le thème sur GitHub Pages ou Jekyll 4, ou copiez l’un des treize [sites de départ](../guides/install.md#starter-sites) et sa démo en ligne.
2. [Rédigez votre première page](../guides/first-page.md) en Markdown simple.
3. Choisissez parmi les [composants](../components/index.md) et la [page de tous les composants](../components/kitchen-sink.md).
4. Réglez la [configuration](../guides/configuration.md), choisissez l’un des cinq [préréglages](../guides/customize.md#presets) et [personnalisez](../guides/customize.md) l’apparence avec les tokens et `_sass`.
5. Rendez le site [lisible par les agents](../guides/agents.md) grâce aux versions Markdown et à `llms.txt`.

> [!NOTE]
> Cette page est une traduction de l’[original anglais](../index.md) ; en cas d’écart, la version anglaise fait foi. Les guides liés sont en anglais.

## Commencez maintenant

[Installer le thème](../guides/install.md) [Voir tous les composants](../components/kitchen-sink.md)
