---
lang: el
permalink: /el/
source_rev: sha256:819c86ebc0b1
toc: false
hero: {visual: showcase}
title: Αρχική
description: Τεκμηρίωση σε απλό Markdown, ευανάγνωστη στο GitHub, στο GitHub Pages και για πράκτορες τεχνητής νοημοσύνης.
sections:
  - {c: features, name: why, cols: 2}
  - {c: tabs, name: quickstart}
  - journey
  - {c: cta, name: start}
last_modified_at: 2026-12-21T05:52:56+00:00
---
# Τεκμηρίωση που μένει απλό Markdown

Το jekyll-theme-modootoday μετατρέπει το τυπικό GitHub Flavored Markdown σε έναν καθαρό ιστότοπο τεκμηρίωσης. Το ίδιο αρχείο διαβάζεται άνετα στο github.com, στο GitHub Pages και ως έκδοση Markdown για πράκτορες τεχνητής νοημοσύνης.

[Ξεκινήστε](../guides/install.md) [Δείτε τα στοιχεία](../components/index.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## Γιατί το θέμα modoo.today

- **Μόνο τυπικό Markdown** — Ειδοποιήσεις, πίνακες, λίστες και μπλοκ κώδικα. Χωρίς HTML, Liquid ή επεκτάσεις kramdown στις σελίδες σας.
- **Λειτουργεί στο GitHub Pages** — Θέμα μόνο με Liquid για την κλασική δόμηση `github-pages`, και Jekyll 4 για όλα τα υπόλοιπα.
- **Αναγνώσιμο από πράκτορες** — Κάθε σελίδα έχει μια πανομοιότυπη, byte προς byte, έκδοση Markdown, καθώς και `llms.txt` και `llms-full.txt`.
- **Προρρυθμίσεις και αρχικοί ιστότοποι** — Πέντε [προρρυθμίσεις](../guides/customize.md#presets) αλλάζουν την εμφάνιση ενός ιστότοπου με ένα κλειδί, και δεκατρείς [αρχικοί ιστότοποι](../guides/install.md#starter-sites) λειτουργούν ως αποθετήρια προτύπων με ζωντανές επιδείξεις.

## Γρήγορη έναρξη

### remote_theme

```yaml
remote_theme: modootoday/jekyll-theme-modootoday@v1.16.0
plugins: [jekyll-remote-theme]
```

### Gemfile

```ruby
gem "jekyll-theme-modootoday", "~> 1.16"
```

### _config.yml

```yaml
theme: jekyll-theme-modootoday
permalink: pretty
```

## Η διαδρομή σας στην τεκμηρίωση

1. [Εγκαταστήστε](../guides/install.md) το θέμα στο GitHub Pages ή στο Jekyll 4, ή αντιγράψτε έναν από τους δεκατρείς [αρχικούς ιστότοπους](../guides/install.md#starter-sites) με τη ζωντανή επίδειξή του.
2. [Γράψτε την πρώτη σας σελίδα](../guides/first-page.md) σε απλό Markdown.
3. Επιλέξτε από τα [στοιχεία](../components/index.md) και τη [σελίδα με όλα τα στοιχεία](../components/kitchen-sink.md).
4. Ρυθμίστε τη [διαμόρφωση](../guides/configuration.md), διαλέξτε μία από τις πέντε [προρρυθμίσεις](../guides/customize.md#presets) και [προσαρμόστε την εμφάνιση](../guides/customize.md) με tokens και `_sass`.
5. Κάντε τον ιστότοπο [αναγνώσιμο από πράκτορες](../guides/agents.md) με εκδόσεις Markdown και `llms.txt`.

> [!NOTE]
> Η σελίδα αυτή είναι μετάφραση του [αγγλικού πρωτοτύπου](../index.md)· σε περίπτωση διαφοράς ισχύει το αγγλικό κείμενο. Οι οδηγοί στους συνδέσμους είναι στα αγγλικά.

## Ξεκινήστε τώρα

[Εγκατάσταση θέματος](../guides/install.md) [Όλα τα στοιχεία](../components/kitchen-sink.md)
