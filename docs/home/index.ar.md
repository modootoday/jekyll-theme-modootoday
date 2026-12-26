---
lang: ar
permalink: /ar/
source_rev: sha256:ab8d5a714bf0
toc: false
hero: {visual: showcase}
title: الرئيسية
description: توثيق يبقى بلغة Markdown العادية، ويُقرأ بوضوح على GitHub وGitHub Pages ولدى وكلاء الذكاء الاصطناعي.
sections:
  - {c: features, name: why, cols: 2}
  - {c: tabs, name: quickstart}
  - journey
  - {c: cta, name: start}
last_modified_at: 2026-12-26T09:46:17+00:00
---
# توثيق يبقى Markdown عاديًا

يحوّل `jekyll-theme-modootoday` ملفات GitHub Flavored Markdown القياسية إلى موقع توثيق مرتّب. يُقرأ الملف نفسه بوضوح على github.com وعلى GitHub Pages، وكنسخة Markdown لوكلاء الذكاء الاصطناعي.

[ابدأ الآن](../guides/install.md) [تصفّح المكوّنات](../components/index.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## لماذا قالب modoo.today

- **Markdown القياسية فقط** — تنبيهات وجداول وقوائم وكتل برمجية. لا HTML ولا Liquid ولا امتدادات kramdown في صفحاتك.
- **يعمل على GitHub Pages** — قالب يعتمد على Liquid وحدها لبناء `github-pages` الكلاسيكي، وJekyll 4 لما سوى ذلك.
- **مقروء للوكلاء** — لكل صفحة نسخة Markdown مطابقة لها بايتًا ببايت، إضافةً إلى `llms.txt` و`llms-full.txt`.
- **قوالب جاهزة ومواقع انطلاق** — خمسة [قوالب جاهزة](../guides/customize.md#presets) تعيد تنسيق الموقع بمفتاح واحد، وثلاثة عشر [موقع انطلاق](../guides/install.md#starter-sites) تعمل كمستودعات قوالب مع عروض حيّة.

## بداية سريعة

### remote_theme

```yaml
remote_theme: modootoday/jekyll-theme-modootoday@v2.11.0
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

## مسارك في التوثيق

1. [ثبّت](../guides/install.md) القالب على GitHub Pages أو Jekyll 4، أو انسخ أحد [مواقع الانطلاق](../guides/install.md#starter-sites) الثلاثة عشر مع عرضه الحي.
2. [اكتب صفحتك الأولى](../guides/first-page.md) بلغة Markdown العادية.
3. اختر من [المكوّنات](../components/index.md) ومن [صفحة جميع المكوّنات](../components/kitchen-sink.md).
4. اضبطه عبر [الإعدادات](../guides/configuration.md)، واختر أحد [القوالب الجاهزة](../guides/customize.md#presets) الخمسة، و[خصّص المظهر](../guides/customize.md) باستخدام الرموز المميّزة و`_sass`.
5. اجعل موقعك [مقروءًا للوكلاء](../guides/agents.md) بفضل نسخ Markdown و`llms.txt`.

> [!NOTE]
> هذه الصفحة مترجمة عن [الأصل الإنجليزي](../index.md)، وعند أي اختلاف يُعتمد النص الإنجليزي. الأدلة المرتبطة متاحة بالإنجليزية.

## ابدأ الآن

[ثبّت القالب](../guides/install.md) [اعرض جميع المكوّنات](../components/kitchen-sink.md)
