---
lang: ja
permalink: /ja/layouts/marketing/
translation_of: true
source_rev: sha256:ac43affce2b2
nav_order: 40
title: マーケティングページ
description: 機能、料金、ダウンロード、ブランド、リンク、お問い合わせのページを共通の任意スタイルシートで作るレイアウトと、それぞれの front matter を説明します。
last_modified_at: 2026-12-17T12:23:43+00:00
---
# マーケティングページ

製品まわりのページを作るレイアウトです。何ができるか、いくらか、どこで入手するか、どう見せるか、どう連絡するかを扱います。自分のページでだけ `modootoday-marketing.css` を読み込み、JavaScript は追加しません。どのレイアウトもタイトル、リード文の `description:`、任意の `actions: [{label, url}]` ボタンを読みます。

| レイアウト | front matter のキー | 構造化データ | デモ |
|---|---|---|---|
| `feature` | `features: [{title, text}]`、`cta` | WebPage | [機能](feature.ja.md) |
| `pricing` | `plans: [{name, monthly, yearly, features, recommended, cta}]`、`currency` | WebPage | [料金](pricing.ja.md) |
| `download` | `version`、`date`、`downloads: [{label, url, size, checksum}]` | WebPage | [ダウンロード](download.ja.md) |
| `brand` | `colors: [{name, hex}]`、`assets: [{label, url, format}]` | WebPage | [ブランド](brand.ja.md) |
| `links` | `image`、`display_name`、`links: [{label, url}]` | ProfilePage | [リンク](links.ja.md) |
| `contact` | `contacts: [{label, value, url}]`、`form: {action, fields}` | ContactPage | [お問い合わせ](contact.ja.md) |

製品情報を構造化データにするには `schema:` マップ（例: `type: SoftwareApplication` と `offers`）を追加します。メインエンティティとして出力されます。

## 機能

```yaml
---
layout: feature
actions: [{label: 無料で始める, url: /signup/}]
features:
  - {title: レポート, text: 毎週メールで届く数値。}
cta: {label: 料金を見る, url: /pricing/}
---
```

ヘッダーにはタイトル、`description:` のリード、`actions` が並びます。`features:` の項目はそれぞれグリッドのカードになり、その後に本文が続き、`cta` のボタンひとつでページが終わります。

## 料金

```yaml
---
layout: pricing
currency: ¥
plans:
  - {name: 無料, monthly: 0, yearly: 0, features: [サイト1つ]}
  - {name: チーム, monthly: "1,500", yearly: "15,000", recommended: true, features: [サイト10個, サポート], cta: {label: チームを選ぶ, url: /buy/}}
---
```

プランのカードは料金コンポーネントのスタイルを使います。プランに `yearly` があると、2つのラジオボタンでできた月額／年額の切り替えが CSS だけで価格を切り替えます。`yearly` はすべてのプランに付けるか、どれにも付けないでください。`recommended` は1つだけで、文字でも示されます。

## ダウンロード

```yaml
---
layout: download
version: 2.4.0
date: 2026-12-01
downloads:
  - {label: macOS, url: /files/app-2.4.0.dmg, size: 48 MB, checksum: "sha256:..."}
---
```

タイトルの下にバージョンと日付が表示されます。`downloads:` はファイルごとに1行の表になり、名前、サイズ、チェックサム（短縮）、ダウンロードリンクを示します。本文は表の後に続き、インストール手順などを書きます。

## ブランド

色見本は SVG の塗りなので、厳格なコンテンツセキュリティポリシー（CSP）でもインラインスタイルは不要です。各色は16進コードも文字で表示します。`#rgb` や `#rrggbb` でない色は `modootoday-check` が報告します。

## リンク

リンクページにはサイトのヘッダーとフッターがありません。`links:` は大きなボタンになり、完全な URL は ProfilePage データの Person（または `profile: organization`）の `sameAs` に入り、その名前は `display_name`（ない場合はページのタイトル）です。

## お問い合わせ

```yaml
---
layout: contact
contacts:
  - {label: メール, value: hello@example.com, url: "mailto:hello@example.com"}
form:
  action: https://forms.example.com/your-form   # 外部フォームサービス（https のみ）
  fields: [name, email, message]
---
```

GitHub Pages はフォームの送信を受け取れないため、`form.action` を設定したときだけフォームが表示されます。すべての入力欄に見えるラベルと `autocomplete` があります。
