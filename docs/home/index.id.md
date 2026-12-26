---
lang: id
permalink: /id/
source_rev: sha256:ab8d5a714bf0
toc: false
hero: {visual: showcase}
title: Beranda
description: Dokumentasi dalam Markdown biasa yang nyaman dibaca di GitHub, GitHub Pages, dan oleh agen AI.
sections:
  - {c: features, name: why, cols: 2}
  - {c: tabs, name: quickstart}
  - journey
  - {c: cta, name: start}
last_modified_at: 2026-12-26T08:41:38+00:00
---
# Dokumentasi yang tetap Markdown biasa

jekyll-theme-modootoday mengubah GitHub Flavored Markdown standar menjadi situs dokumentasi yang rapi. Berkas yang sama nyaman dibaca di github.com, di GitHub Pages, dan sebagai versi Markdown untuk agen AI.

[Mulai](../guides/install.md) [Lihat komponen](../components/index.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## Mengapa tema modoo.today

- **Hanya Markdown standar** — Peringatan, tabel, daftar, dan blok kode. Tanpa HTML, Liquid, atau ekstensi kramdown di halaman Anda.
- **Berjalan di GitHub Pages** — Tema yang hanya memakai Liquid untuk build `github-pages` klasik, dan Jekyll 4 untuk kebutuhan lainnya.
- **Mudah dibaca agen** — Setiap halaman punya versi Markdown yang identik per byte, ditambah `llms.txt` dan `llms-full.txt`.
- **Preset dan situs awal** — Lima [preset](../guides/customize.md#presets) mengubah gaya situs hanya dengan satu kunci, dan tiga belas [situs awal](../guides/install.md#starter-sites) tersedia sebagai repositori templat dengan demo langsung.

## Mulai cepat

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

## Alur membaca dokumentasi

1. [Pasang](../guides/install.md) tema di GitHub Pages atau Jekyll 4, atau salin salah satu dari tiga belas [situs awal](../guides/install.md#starter-sites) beserta demo langsungnya.
2. [Tulis halaman pertama](../guides/first-page.md) dengan Markdown biasa.
3. Pilih dari [komponen](../components/index.md) dan [halaman semua komponen](../components/kitchen-sink.md).
4. Atur lewat [konfigurasi](../guides/configuration.md), pilih salah satu dari lima [preset](../guides/customize.md#presets), dan [sesuaikan tampilan](../guides/customize.md) dengan token dan `_sass`.
5. Buat situs [mudah dibaca agen](../guides/agents.md) dengan versi Markdown dan `llms.txt`.

> [!NOTE]
> Halaman ini diterjemahkan dari [naskah asli bahasa Inggris](../index.md); jika ada perbedaan, versi bahasa Inggris yang berlaku. Panduan yang ditautkan tersedia dalam bahasa Inggris.

## Mulai sekarang

[Pasang tema](../guides/install.md) [Lihat semua komponen](../components/kitchen-sink.md)
