---
lang: ml
permalink: /ml/
source_rev: sha256:819c86ebc0b1
toc: false
hero: {visual: showcase}
title: ഹോം
description: സാധാരണ Markdown ആയി തുടരുന്ന, GitHub-ലും GitHub Pages-ലും AI ഏജന്റുകൾക്കും എളുപ്പം വായിക്കാവുന്ന ഡോക്യുമെന്റേഷൻ.
sections:
  - {c: features, name: why, cols: 2}
  - {c: tabs, name: quickstart}
  - journey
  - {c: cta, name: start}
last_modified_at: 2026-12-26T02:12:02+00:00
---
# എഴുത്ത് എന്നും സാധാരണ Markdown-ൽ

jekyll-theme-modootoday സാധാരണ GitHub Flavored Markdown-നെ വൃത്തിയുള്ള ഒരു ഡോക്യുമെന്റേഷൻ സൈറ്റാക്കി മാറ്റുന്നു. ഒരേ ഫയൽ github.com-ലും GitHub Pages-ലും AI ഏജന്റുകൾക്കുള്ള Markdown പതിപ്പായും നന്നായി വായിക്കാം.

[തുടങ്ങാം](../guides/install.md) [ഘടകങ്ങൾ കാണുക](../components/index.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## എന്തുകൊണ്ട് modoo.today തീം

- **സാധാരണ Markdown മാത്രം** — അലേർട്ടുകൾ, പട്ടികകൾ, ലിസ്റ്റുകൾ, കോഡ് ബ്ലോക്കുകൾ. പേജുകളിൽ HTML, Liquid, kramdown വിപുലീകരണങ്ങൾ ഒന്നും വേണ്ട.
- **GitHub Pages-ൽ പ്രവർത്തിക്കുന്നു** — ക്ലാസിക് `github-pages` ബിൽഡിനായി Liquid മാത്രം ഉപയോഗിക്കുന്ന തീം; മറ്റെല്ലാത്തിനും Jekyll 4.
- **ഏജന്റുകൾക്ക് വായിക്കാം** — ഓരോ പേജിനും ബൈറ്റ് തോറും ഒരുപോലെയുള്ള Markdown പതിപ്പും `llms.txt`, `llms-full.txt` എന്നിവയും ഉണ്ട്.
- **പ്രീസെറ്റുകളും സ്റ്റാർട്ടർ സൈറ്റുകളും** — അഞ്ച് [പ്രീസെറ്റുകൾ](../guides/customize.md#presets) ഒരൊറ്റ കീ കൊണ്ട് സൈറ്റിന്റെ രൂപം മാറ്റുന്നു; പതിമൂന്ന് [സ്റ്റാർട്ടർ സൈറ്റുകൾ](../guides/install.md#starter-sites) ലൈവ് ഡെമോകളോടെ ടെംപ്ലേറ്റ് റിപ്പോസിറ്ററികളായി ലഭ്യമാണ്.

## വേഗത്തിൽ തുടങ്ങാം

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

## വായനയുടെ വഴി

1. GitHub Pages-ലോ Jekyll 4-ലോ തീം [ഇൻസ്റ്റാൾ ചെയ്യുക](../guides/install.md), അല്ലെങ്കിൽ പതിമൂന്ന് [സ്റ്റാർട്ടർ സൈറ്റുകളിൽ](../guides/install.md#starter-sites) ഒന്ന് അതിന്റെ ലൈവ് ഡെമോയോടൊപ്പം പകർത്തുക.
2. സാധാരണ Markdown-ൽ [ആദ്യ പേജ് എഴുതുക](../guides/first-page.md).
3. [ഘടകങ്ങളിൽ](../components/index.md) നിന്നും [എല്ലാ ഘടകങ്ങളുടെയും പേജിൽ](../components/kitchen-sink.md) നിന്നും തിരഞ്ഞെടുക്കുക.
4. [ക്രമീകരണങ്ങളിൽ](../guides/configuration.md) മാറ്റം വരുത്തി, അഞ്ച് [പ്രീസെറ്റുകളിൽ](../guides/customize.md#presets) ഒന്ന് തിരഞ്ഞെടുത്ത്, ടോക്കണുകളും `_sass`-ഉം ഉപയോഗിച്ച് [രൂപം ഇഷ്ടാനുസൃതമാക്കുക](../guides/customize.md).
5. Markdown പതിപ്പുകളും `llms.txt`-ഉം വഴി സൈറ്റ് [ഏജന്റുകൾക്ക് വായിക്കാവുന്നതാക്കുക](../guides/agents.md).

> [!NOTE]
> ഈ പേജ് [ഇംഗ്ലീഷ് മൂലരൂപത്തിൽ](../index.md) നിന്നുള്ള വിവർത്തനമാണ്; വ്യത്യാസമുണ്ടെങ്കിൽ ഇംഗ്ലീഷ് പതിപ്പാണ് ആധികാരികം. ലിങ്ക് ചെയ്ത ഗൈഡുകൾ ഇംഗ്ലീഷിലാണ്.

## ഇപ്പോൾ തുടങ്ങാം

[തീം ഇൻസ്റ്റാൾ ചെയ്യുക](../guides/install.md) [എല്ലാ ഘടകങ്ങളും കാണുക](../components/kitchen-sink.md)
