---
lang: ja
permalink: /ja/layouts/detail/
translation_of: true
source_rev: sha256:51cd9e2b771b
nav_order: 30
title: 詳細ページ
description: プロジェクト、事例、求人、イベント、ポッドキャストのエピソードを 1 件ずつ 1 ページで表示し、概要のリスト、行動喚起 1 つ、構造化データを備えます。
last_modified_at: 2026-12-17T12:23:43+00:00
---
# 詳細ページ

詳細ページは1件の項目を表示します。見出し、front matter から読む概要リスト、本文、行動喚起のリンク1つで構成されます。これらのレイアウトは自分のページでだけ `modootoday-detail.css` を読み込み、JavaScript は追加しません。同じ front matter から schema.org のメインエンティティを出力し、`schema:` マップに書いたプロパティが優先されます。 任意の `image: {path, alt, width, height}` を指定すると、ヘッダーの下にカバー画像を表示します。

| レイアウト | 概要 | 行動喚起 | 構造化データ | デモ |
|---|---|---|---|---|
| `project` | クライアント、役割、年、技術、リンク | `cta` | CreativeWork | [プロジェクト](project.ja.md) |
| `case-study` | クライアント、役割、年、技術、リンク | `cta` | Article | [事例](case-study.ja.md) |
| `job` | 勤務地、雇用形態、給与、掲載日、締切 | 応募する（`apply`） | JobPosting | [求人](job.ja.md) |
| `event` | 開始、終了、会場、オンライン、料金 | チケットと .ics ファイル | Event | [イベント](event.ja.md) |
| `episode` | シーズンと回、掲載日、長さ、音声プレーヤー | `cta` | PodcastEpisode | [エピソード](episode.ja.md) |

## 求人

```yaml
---
layout: job
title: テクニカルライター
description: 製品ドキュメントを執筆・管理します。
date: 2026-10-01          # datePosted
deadline: 2026-12-01      # validThrough
employment: full-time     # full-time, part-time, contractor (or contract), temporary, intern (or internship), volunteer, per-diem, other, or a list
location: 東京            # または remote: Japan（応募者が居住すべき国）
address: {locality: 東京, country: JP}   # street、region、postal_code も可
salary: {min: 6000000, max: 8000000, currency: JPY, unit: year}
apply: mailto:jobs@example.com
---
```

採用組織はサイトの発行者（`modootoday.schema.publisher`）です。JobPosting の `description` は Google の求めどおりページ本文の HTML で、`address:` は勤務地の PostalAddress になります(なければ `location` が地域名)。`date` がない、`location` と `remote` のどちらもない、未知の `employment` の値のときは `modootoday-check` が報告し、リモートでない求人に Google が必須とする `address.country` がなければ警告します。

事実の一覧は 5 桁以上の給与を 3 桁ごとに狭い改行なしスペースで区切って書きます（`6 000 000–8 000 000 JPY / year`）。SI と ISO 80000-1 が勧める書き方で、どの言語でも同じに読めます。範囲の片方が 5 桁以上なら両方を区切ります（`9 500–12 000`）。`min` だけなら「最低 50 000 USD」、`max` だけなら「最高 70 000 USD」と書きます。`50,000` のように数字だけでない値は書いたとおりに表示します。JobPosting のデータには数値をそのまま入れます。

## イベント

```yaml
---
layout: event
title: テーマ勉強会
starts: 2026-11-20 19:00:00 +0900
ends: 2026-11-20 21:00:00 +0900
venue: Aホール            # 会場、オンライン URL、またはその両方
address: {street: 丸の内1-1, locality: 千代田区, region: 東京都, country: JP}   # または 1 行のテキスト
online: https://example.com/live
event_status: scheduled   # cancelled、postponed、rescheduled、moved-online
organizer: 例示株式会社   # または {name, url}。既定: サイトの発行者
performers: [山田花子]
tickets: {url: https://example.com/tickets, price: 2000, currency: JPY}   # または URL だけ
---
```

カレンダーのリンクは `data:` URL に入った .ics ファイルなので、サーバーなしで動きます。`starts` と `ends` は情報リストと構造化データで、書いたときの時差(オフセット)を保ちます。日付だけ(`2026-11-20`)なら日付のままです。時刻はオフセット付き(`2026-11-20 19:00:00 +0900`)か、引用符で囲んだテキスト(`"2026-11-20 19:00"`、サイトの `timezone` で読む)で書いてください。YAML は引用符なしで秒まであり、オフセットのない時刻を UTC として読み、`modootoday-check` が警告します。`address:` のマップは 1 行で表示され、PostalAddress になります。`address:` がなければ会場名が住所になります。`tickets:` は「チケットを入手」ボタンのリンクで、イベントの `offers` にもなります。マップで書くと `price`(0 以上の数値)と `currency`(KRW や USD などの ISO 4217 コード)が販売情報と情報リストの料金の行に入り、0 は無料と表示されます。両方書くか、どちらも書かないでください。URL だけだと販売情報に価格がないため、`modootoday-check` が警告し(次のメジャーバージョンからはエラー)、マップの形を示します。`availability` や販売期間など、さらに書くときは販売情報を自分で書いてください。`schema: {offers: {type: Offer, price: 0, priceCurrency: JPY, availability: https://schema.org/InStock, url: https://example.com/tickets}}` は `tickets:` から作る販売情報の代わりになります。[イベントのデモ](event.ja.md)は自分の front matter を見せています。

## エピソード

```yaml
---
layout: episode
title: 第1回
date: 2026-10-10
season: 1
episode: 3
duration: 42              # 分
audio: /media/ep3.mp3
audio_length: 40370112    # バイト。フィードの enclosure 用
audio_type: audio/mpeg    # 既定: ファイルの拡張子から
explicit: false
transcript: /podcast/3/transcript/
---
```

プレーヤーはブラウザー標準の `<audio controls>` で、再生するまで何も読み込みません。検索エンジンはエピソードを schema.org の PodcastEpisode として読み、`podcast-feed` ページが説明する番組(なければサイト)の一部とみなします。

### ポッドキャストフィード

ポッドキャストアプリとディレクトリーは、エピソードごとに enclosure が 1 つある RSS フィードを読みます。`layout: podcast-feed` のページがプラグインなしでこのフィードを書きます。`date` と `audio` ファイルのある `episode` ページや文書がすべて項目になり、新しい順に並びます。

```yaml
---
layout: podcast-feed      # feed.xml に
title: Example Radio
description: 小さなウェブサイトの番組
image: /assets/cover.jpg  # 正方形、1400〜3000 px
author: Example Radio
owner: {name: Example Radio, email: radio@example.com}
category: Technology      # Apple のカテゴリー。"親/子" かリスト
explicit: false
---
```

`show_type`(`episodic` か `serial`)、`guid`(`podcast:guid`)、`locked`(`owner.email` が必要)、`copyright`、`home`(番組のページ)は任意です。項目にはエピソードが書いた値だけが入ります。`audio_length`(なければ RSS が認める長さ 0)、`audio_type`、`duration`(秒で)、`season`、`episode`、`episode_type`(`full`、`trailer`、`bonus`)、`explicit`、`image`、`transcript` です(文字起こしの形式は `transcript_type`、なければ拡張子 `.vtt`、`.srt`、`.json`、`.txt` から読み、それ以外は `text/html`)。フィードのページに Apple Podcasts が必須とする `image`、`category`、`explicit` がないとき、`audio` のあるエピソードに `audio_length` がないときは `modootoday-check` が警告します。そのページがあれば、すべてのページの head が `/feed.xml` を RSS としてリンクします([設定](../../guides/configuration.ja.md))。`modootoday-check` は整形式の XML でないフィードを報告します。

## プロジェクトと事例

```yaml
---
layout: project           # または case-study（著者と日付を持つ Article）
title: アトラス
client: ACME
role: デザインと開発
year: 2026
stack: [Jekyll, Sass]
links:
  - {label: リポジトリ, url: "https://example.com/atlas"}
cta: {label: お問い合わせ, url: /contact/}
---
```

## カバーとパンくずリスト

カバーの枠は本文の列幅で 4:3、48rem 以上では 21:9 になり、比率に合わせて切り抜かれます。本文の列は最大 1152px なので、2倍の画面で 21:9 のカバーを鮮明に見せるには幅 2304px 以上の画像を使ってください。`image.width` が 1152 未満のときは、画像は元の大きさのまま中央に置かれ、切り抜かれません。小さなスクリーンショットが拡大されたり欠けたりしません。

詳細ページはどれも、ドキュメントやブログのページと同じくタイトルの上にパンくずリストを表示します。`breadcrumb: false` で隠せます。レコードページは行動喚起をレコードから取ります（[生成ページ](../../recipes/generated-pages.ja.md)）。

## アクセシビリティ

記事は見出しでラベル付けされ、概要は説明リスト（`dl`）です。繰り返し現れるリンク（応募する、チケット）はスクリーンリーダーにページ名も伝えます。印刷時は行動喚起とプレーヤーを隠します。
