---
lang: ja
permalink: /ja/layouts/documents/
translation_of: true
source_rev: sha256:cd715f45df0e
nav_order: 70
title: 文書
description: 日付、版、目次のある法的なページ、アクセシビリティ方針、印刷を優先した履歴書です。人が保存したり印刷したりするページのために用意した 3 つのレイアウトを説明します。
last_modified_at: 2026-12-17T12:23:43+00:00
---
# 文書

印刷したり保管したりするページ向けの 3 つのレイアウトです。どれも紙ではサイトのヘッダー、フッター、バナーを隠します。

| レイアウト | front matter のキー | バンドル | 構造化データ | デモ |
|---|---|---|---|---|
| `legal` | `effective`（必須）、`updated`、`version`、`toc: false` | pages | 日付付きの WebPage | [法的ページ](legal.ja.md) |
| `accessibility` | `conformance`（`standard`、`level`、`status`）、`date`（必須）、`assessment`、`technologies`、`report`、`limitations`、`contact`、`response_time`、`complaints` | pages | 日付付きの WebPage | [アクセシビリティ方針](accessibility.ja.md) |
| `resume` | `display_name`、`headline`、`email`、`phone`、`location`、`links`、`experience`、`education`、`skills` | resume | ProfilePage + Person | [履歴書](resume.ja.md) |

## 法的ページ

```yaml
---
layout: legal
effective: 2026-01-01
updated: 2026-10-30
---
```

目次は本文の `##` と `###` の見出しから作られ、`toc: false` で隠せます。日付は `datePublished` と `dateModified` になります。

## アクセシビリティ方針

アクセシビリティ方針（アクセシビリティ ステートメント）は、サイトが目指す規格、その達成度、動作しないと分かっている部分、利用上の障壁を伝える方法を示します。`accessibility` レイアウトは [W3C WAI のステートメント生成ツール](https://www.w3.org/WAI/planning/statements/generator/) の項目に沿って、front matter から方針を表示します。

```yaml
---
layout: accessibility
title: Accessibility statement
date: 2026-12-01
organization: Example Agency   # default: the site title
conformance: {standard: WCAG 2.2, level: AA, status: partial}
assessment: [self, external]
technologies: [HTML, CSS, WAI-ARIA, JavaScript]
compatible: [recent Firefox, Chrome and Safari, NVDA, VoiceOver]
incompatible: [browsers older than five years]
report: /accessibility/report/
limitations:
  - {content: Conference videos before 2024, reason: no captions, alternative: transcripts on each talk page, plan: captions by June 2027}
  - The PDF archive is not tagged.
contact: {email: access@example.org, phone: "+1 555 0100", url: /contact/}
response_time: 5 business days
complaints: If our answer does not satisfy you, you can contact the national enforcement body.
---
```

`conformance.status` は `full`（完全に適合: 例外なく規格を満たす）、`partial`（一部が満たさない）、`non`（大部分が満たさない）、`not-assessed` のいずれかです。`standard` の既定値は WCAG 2.2、`level` の既定値は AA です。`date` は方針を作成した日です。`organization` は方針を出す組織の名前で、既定値はサイトのタイトルです。`compatible` と `incompatible` には、サイトを確認したブラウザーと支援技術、および動作しないことが分かっている環境を書きます。まず事実の項目が一覧で表示され、続いて本文（取り組みと対策を通常の Markdown で）、既知の制限（テキスト、または `{content, reason, alternative, plan}`。`plan` は対応の予定）、`contact` と `response_time` から作るフィードバック、正式な苦情申し立てが表示されます。値はすべてテキストとして出力されます。日付は `datePublished` に、`last_modified_at` は最終更新日になります。`modootoday-check` は状態や日付がない場合、値がこの一覧にない場合、連絡先の形式が正しくない場合、`report` や `contact.url` が http(s) の URL でもサイト内のパスでもない場合（リンクではなくテキストとして出力されます）に報告し、`contact` がない場合に警告します。テーマもチェッカーも適合を判断することはできません。方針の正確さは、その裏付けとなる検査次第です。

## 履歴書

```yaml
display_name: Ada Example
experience:
  - {role: リードエンジニア, org: Example Docs, start: 2024-03-01}
education:
  - {degree: 学士, school: Example University, end: 2019-02-01}
skills:
  - {group: 言語, items: [Ruby, JavaScript]}
```

`display_name` は見出しと Person の `name` になり、ない場合はページのタイトルを使います。`name:` は使わないでください。Jekyll がページのファイル名に置き換えるため、`modootoday-check` が警告します。

`end` のない項目は「現在」と表示され、Person の `worksFor` になります。学校は `alumniOf`、スキルは `knowsAbout` になります。マークアップには h-card クラスも付きます。まず A4 と Letter の用紙に合わせて配置し、画面ではリフローします。
