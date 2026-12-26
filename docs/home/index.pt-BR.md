---
lang: pt-BR
permalink: /pt-BR/
source_rev: sha256:ab8d5a714bf0
toc: false
hero: {visual: showcase}
title: Início
description: Documentação em Markdown simples que fica bem no GitHub, no GitHub Pages e para agentes de IA.
sections:
  - {c: features, name: why, cols: 2}
  - {c: tabs, name: quickstart}
  - journey
  - {c: cta, name: start}
last_modified_at: 2026-12-26T04:38:18+00:00
---
# Documentação que continua sendo Markdown simples

O jekyll-theme-modootoday transforma GitHub Flavored Markdown padrão em um site de documentação limpo. O mesmo arquivo fica legível no github.com, no GitHub Pages e como versão Markdown para agentes de IA.

[Comece](../guides/install.md) [Veja os componentes](../components/index.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## Por que o tema modoo.today

- **Só Markdown padrão** — Alertas, tabelas, listas e blocos de código. Nada de HTML, Liquid ou extensões do kramdown nas suas páginas.
- **Funciona no GitHub Pages** — Um tema só com Liquid para o build clássico `github-pages`, e Jekyll 4 para todo o resto.
- **Legível para agentes** — Toda página tem uma versão Markdown idêntica byte a byte, além de `llms.txt` e `llms-full.txt`.
- **Presets e sites iniciais** — Cinco [presets](../guides/customize.md#presets) mudam o visual do site com uma só chave, e treze [sites iniciais](../guides/install.md#starter-sites) funcionam como repositórios modelo com demos ao vivo.

## Início rápido

### remote_theme

```yaml
remote_theme: modootoday/jekyll-theme-modootoday@v2.10.0
plugins: [jekyll-remote-theme]
```

### Gemfile

```ruby
gem "jekyll-theme-modootoday", "~> 2.10"
```

### _config.yml

```yaml
theme: jekyll-theme-modootoday
permalink: pretty
```

## Seu caminho pela documentação

1. [Instale](../guides/install.md) o tema no GitHub Pages ou no Jekyll 4, ou copie um dos treze [sites iniciais](../guides/install.md#starter-sites) com sua demo ao vivo.
2. [Escreva sua primeira página](../guides/first-page.md) em Markdown simples.
3. Escolha entre os [componentes](../components/index.md) e a [página com todos os componentes](../components/kitchen-sink.md).
4. Ajuste na [configuração](../guides/configuration.md), escolha um dos cinco [presets](../guides/customize.md#presets) e [personalize](../guides/customize.md) o visual com tokens e `_sass`.
5. Deixe o site [legível para agentes](../guides/agents.md) com versões Markdown e `llms.txt`.

> [!NOTE]
> Esta página é uma tradução do [original em inglês](../index.md); se houver diferenças, vale o inglês. Os guias com link estão em inglês.

## Comece agora

[Instale o tema](../guides/install.md) [Veja todos os componentes](../components/kitchen-sink.md)
