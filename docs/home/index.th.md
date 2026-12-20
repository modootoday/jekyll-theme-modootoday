---
lang: th
permalink: /th/
source_rev: sha256:819c86ebc0b1
toc: false
hero: {visual: showcase}
title: หน้าแรก
description: เอกสารที่ยังคงเป็น Markdown ธรรมดา อ่านง่ายทั้งบน GitHub, GitHub Pages และสำหรับเอเจนต์ AI
sections:
  - {c: features, name: why, cols: 2}
  - {c: tabs, name: quickstart}
  - journey
  - {c: cta, name: start}
last_modified_at: 2026-12-20T21:20:50+00:00
---
# เอกสารที่ยังคงเป็น Markdown ธรรมดา

jekyll-theme-modootoday เปลี่ยน GitHub Flavored Markdown มาตรฐานให้เป็นเว็บไซต์เอกสารที่เรียบร้อย ไฟล์เดียวกันอ่านง่ายทั้งบน github.com บน GitHub Pages และในรูปแบบ Markdown สำหรับเอเจนต์ AI

[เริ่มต้นใช้งาน](../guides/install.md) [ดูคอมโพเนนต์](../components/index.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## ทำไมต้องธีม modoo.today

- **ใช้แค่ Markdown มาตรฐาน** — การแจ้งเตือน ตาราง รายการ และบล็อกโค้ด ไม่ต้องใช้ HTML, Liquid หรือส่วนเสริมของ kramdown ในหน้าเอกสาร
- **ใช้งานได้บน GitHub Pages** — ธีมที่ใช้เฉพาะ Liquid สำหรับการบิลด์ `github-pages` แบบดั้งเดิม และใช้ Jekyll 4 สำหรับกรณีอื่น
- **เอเจนต์อ่านได้ง่าย** — ทุกหน้ามีเวอร์ชัน Markdown ที่ตรงกับต้นฉบับทุกไบต์ พร้อม `llms.txt` และ `llms-full.txt`
- **พรีเซ็ตและไซต์เริ่มต้น** — [พรีเซ็ต](../guides/customize.md#presets)ห้าแบบเปลี่ยนหน้าตาไซต์ได้ด้วยคีย์เดียว และ[ไซต์เริ่มต้น](../guides/install.md#starter-sites)สิบสามแบบใช้เป็นรีโพซิทอรีเทมเพลตพร้อมเดโมจริง

## เริ่มต้นอย่างรวดเร็ว

### remote_theme

```yaml
remote_theme: modootoday/jekyll-theme-modootoday@v1.15.0
plugins: [jekyll-remote-theme]
```

### Gemfile

```ruby
gem "jekyll-theme-modootoday", "~> 1.15"
```

### _config.yml

```yaml
theme: jekyll-theme-modootoday
permalink: pretty
```

## เส้นทางการอ่านเอกสาร

1. [ติดตั้ง](../guides/install.md)ธีมบน GitHub Pages หรือ Jekyll 4 หรือคัดลอกหนึ่งใน[ไซต์เริ่มต้น](../guides/install.md#starter-sites)สิบสามแบบพร้อมเดโมจริง
2. [เขียนหน้าแรก](../guides/first-page.md)ด้วย Markdown ธรรมดา
3. เลือกจาก[คอมโพเนนต์](../components/index.md)และ[หน้ารวมคอมโพเนนต์](../components/kitchen-sink.md)
4. ปรับแต่งใน[การตั้งค่า](../guides/configuration.md) เลือกหนึ่งใน[พรีเซ็ต](../guides/customize.md#presets)ห้าแบบ และ[ปรับหน้าตา](../guides/customize.md)ด้วยโทเคนและ `_sass`
5. ทำให้[เอเจนต์อ่านได้](../guides/agents.md)ด้วยเวอร์ชัน Markdown และ `llms.txt`

> [!NOTE]
> หน้านี้แปลจาก[ต้นฉบับภาษาอังกฤษ](../index.md) หากเนื้อหาไม่ตรงกันให้ยึดฉบับภาษาอังกฤษ คู่มือที่ลิงก์ไว้มีเฉพาะภาษาอังกฤษ

## เริ่มเลย

[ติดตั้งธีม](../guides/install.md) [ดูคอมโพเนนต์ทั้งหมด](../components/kitchen-sink.md)
