---
lang: zh-CN
permalink: /zh-CN/
source_rev: sha256:819c86ebc0b1
toc: false
hero: {visual: showcase}
title: 首页
description: 保持纯 Markdown 写作，生成在 GitHub、GitHub Pages 和 AI 智能体中都清晰易读的文档：一份源文件，三处都能读，无需额外的构建脚本或标记。
sections:
  - {c: features, name: why, cols: 2}
  - {c: tabs, name: quickstart}
  - journey
  - {c: cta, name: start}
last_modified_at: 2026-12-23T06:12:38+00:00
---
# 文档始终是纯 Markdown

jekyll-theme-modootoday 把标准的 GitHub Flavored Markdown 变成简洁的文档站点。同一个文件在 github.com、GitHub Pages 上都清晰易读，也能作为 Markdown 版本交给 AI 智能体。

[开始使用](../guides/install.md) [浏览组件](../components/index.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## 为什么选择 modoo.today 主题

- **只用标准 Markdown** — 提示、表格、列表和代码块。页面里不需要 HTML、Liquid 或 kramdown 扩展语法。
- **可在 GitHub Pages 上运行** — 仅用 Liquid 的主题，适配经典的 `github-pages` 构建，其他场景使用 Jekyll 4。
- **便于智能体读取** — 每个页面都有与源文件逐字节一致的 Markdown 版本，另有 `llms.txt` 和 `llms-full.txt`。
- **预设与起步站点** — 五套[预设](../guides/customize.md#presets)只需一个配置项即可改变站点风格，十三个[起步站点](../guides/install.md#starter-sites)作为模板仓库提供，并附在线演示。

## 快速开始

### remote_theme

```yaml
remote_theme: modootoday/jekyll-theme-modootoday@v1.21.0
plugins: [jekyll-remote-theme]
```

### Gemfile

```ruby
gem "jekyll-theme-modootoday", "~> 1.21"
```

### _config.yml

```yaml
theme: jekyll-theme-modootoday
permalink: pretty
```

## 文档阅读路线

1. 在 GitHub Pages 或 Jekyll 4 上[安装](../guides/install.md)主题，或复制十三个[起步站点](../guides/install.md#starter-sites)之一及其在线演示。
2. 用纯 Markdown [编写第一个页面](../guides/first-page.md)。
3. 从[组件](../components/index.md)和[组件大全](../components/kitchen-sink.md)中挑选。
4. 在[配置](../guides/configuration.md)中调整，从五套[预设](../guides/customize.md#presets)中选择一套，并用 token 和 `_sass` [自定义外观](../guides/customize.md)。
5. 借助 Markdown 版本和 `llms.txt` 让页面[便于智能体读取](../guides/agents.md)。

> [!NOTE]
> 本页译自[英文原文](../index.md)，如有出入以英文为准。链接的指南目前只有英文版。

## 现在开始

[安装主题](../guides/install.md) [查看全部组件](../components/kitchen-sink.md)
