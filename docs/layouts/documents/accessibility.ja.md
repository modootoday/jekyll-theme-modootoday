---
lang: ja
permalink: /ja/layouts/documents/accessibility/
translation_of: true
source_rev: sha256:b44316b8b8f5
nav_order: 3
title: アクセシビリティ方針
description: "accessibility レイアウトで作った、このドキュメントサイトのアクセシビリティ方針です。規格、適合状況、既知の制限、障壁を伝える方法を示します。"
layout: accessibility
twin: true
date: 2026-12-17
conformance: {standard: WCAG 2.2, level: AA, status: partial}
assessment: [self]
technologies: [HTML, CSS, WAI-ARIA, JavaScript, SVG]
compatible: [Chrome などの Chromium 系ブラウザー, Safari]
limitations:
  - {content: 図, reason: "短い代替テキストの付いた画像なので、細部が伝わらないことがあります", alternative: "各ページの Markdown 版に図の元のテキストがあります", plan: "複雑な図にはより長い説明を付ける予定です"}
  - {content: 埋め込み動画, reason: "プレーヤーと字幕は別のサイトが提供しています", alternative: "各埋め込みに元のページへのリンクがあります"}
contact: {url: "https://github.com/modootoday/jekyll-theme-modootoday/issues"}
last_modified_at: 2026-12-17T15:58:01+00:00
---
このページは、このドキュメントサイトの方針であり、`accessibility` レイアウトのデモです。front matter は[文書](index.ja.md)にまとめています。

キーボード、スクリーンリーダー、拡大した画面、ハイコントラストなど、どの方法でも誰もがこのドキュメントを読めるようにしたいと考えています。変更はすべてリリース前に検査します。ライトモードとダークモードの全ページで axe を実行し、サンプルページで Lighthouse のアクセシビリティが 100 であることを確かめ、キーボードとフォーカス、色トークンのコントラストを検査します。検査は自動化されており、テーマを作っている人たちが行っています。外部の監査は受けていません。

このサイトで使いにくいところがあれば、issue を開いて、ページ、試したこと、閲覧に使っているものを教えてください。
