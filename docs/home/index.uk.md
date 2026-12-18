---
lang: uk
permalink: /uk/
source_rev: sha256:819c86ebc0b1
toc: false
hero: {visual: showcase}
title: Головна
description: Документація у звичайному Markdown, яку зручно читати на GitHub, у GitHub Pages та ШІ-агентам.
sections:
  - {c: features, name: why, cols: 2}
  - {c: tabs, name: quickstart}
  - journey
  - {c: cta, name: start}
last_modified_at: 2026-12-18T21:56:14+00:00
---
# Документація залишається звичайним Markdown

jekyll-theme-modootoday перетворює стандартний GitHub Flavored Markdown на охайний сайт документації. Той самий файл добре читається на github.com, у GitHub Pages і як Markdown-версія для ШІ-агентів.

[Почати](../guides/install.md) [Компоненти](../components/index.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## Чому тема modoo.today

- **Лише стандартний Markdown** — Сповіщення, таблиці, списки та блоки коду. Жодного HTML, Liquid чи розширень kramdown на сторінках.
- **Працює в GitHub Pages** — Тема лише на Liquid для класичного збирання `github-pages`, а для решти — Jekyll 4.
- **Зрозуміло ШІ-агентам** — Кожна сторінка має побайтово однакову Markdown-версію, а також `llms.txt` і `llms-full.txt`.
- **Пресети та стартові сайти** — П’ять [пресетів](../guides/customize.md#presets) змінюють оформлення сайту одним ключем, а тринадцять [стартових сайтів](../guides/install.md#starter-sites) працюють як репозиторії-шаблони з живими демо.

## Швидкий старт

### remote_theme

```yaml
remote_theme: modootoday/jekyll-theme-modootoday@v1.12.0
plugins: [jekyll-remote-theme]
```

### Gemfile

```ruby
gem "jekyll-theme-modootoday", "~> 1.12"
```

### _config.yml

```yaml
theme: jekyll-theme-modootoday
permalink: pretty
```

## Як читати документацію

1. [Встановіть](../guides/install.md) тему в GitHub Pages або Jekyll 4 чи скопіюйте один із тринадцяти [стартових сайтів](../guides/install.md#starter-sites) разом із його живим демо.
2. [Напишіть першу сторінку](../guides/first-page.md) звичайним Markdown.
3. Оберіть потрібне серед [компонентів](../components/index.md) і на [сторінці з усіма компонентами](../components/kitchen-sink.md).
4. Налаштуйте сайт у [конфігурації](../guides/configuration.md), виберіть один із п’яти [пресетів](../guides/customize.md#presets) і [змініть оформлення](../guides/customize.md) за допомогою токенів і `_sass`.
5. Зробіть сайт [зрозумілим для ШІ-агентів](../guides/agents.md) з Markdown-версіями та `llms.txt`.

> [!NOTE]
> Ця сторінка перекладена з [англійського оригіналу](../index.md); у разі розбіжностей чинною є англійська версія. Посібники за посиланнями доступні англійською.

## Почніть зараз

[Встановити тему](../guides/install.md) [Усі компоненти](../components/kitchen-sink.md)
