---
lang: ko
permalink: /ko/layouts/detail/
translation_of: true
source_rev: sha256:51cd9e2b771b
nav_order: 30
title: 상세 페이지
description: 프로젝트, 사례 연구, 채용 공고, 행사, 팟캐스트 에피소드를 한 페이지에 하나씩 보여 주며 정보 목록, 행동 유도 하나, 구조화 데이터를 갖춥니다.
last_modified_at: 2026-12-17T12:23:43+00:00
---
# 상세 페이지

상세 페이지는 항목 하나를 보여 줍니다. 머리 영역, front matter에서 읽은 정보 목록, 본문, 행동 유도 링크 하나로 구성됩니다. 이 레이아웃들은 자기 페이지에서만 `modootoday-detail.css`를 불러오고 JavaScript는 추가하지 않습니다. 같은 front matter로 schema.org 주요 개체를 출력하며, `schema:` 맵에 적은 속성이 우선합니다. 선택 항목인 `image: {path, alt, width, height}`를 주면 머리 영역 아래에 표지 이미지를 보여 줍니다.

| 레이아웃 | 정보 | 행동 유도 | 구조화 데이터 | 데모 |
|---|---|---|---|---|
| `project` | 고객, 역할, 연도, 기술, 링크 | `cta` | CreativeWork | [프로젝트](project.ko.md) |
| `case-study` | 고객, 역할, 연도, 기술, 링크 | `cta` | Article | [사례 연구](case-study.ko.md) |
| `job` | 근무지, 고용 형태, 급여, 게시일, 마감일 | 지원하기 (`apply`) | JobPosting | [채용](job.ko.md) |
| `event` | 시작, 종료, 장소, 온라인, 가격 | 티켓과 .ics 파일 | Event | [행사](event.ko.md) |
| `episode` | 시즌과 회차, 게시일, 길이, 오디오 플레이어 | `cta` | PodcastEpisode | [에피소드](episode.ko.md) |

## 채용 공고

```yaml
---
layout: job
title: 테크니컬 라이터
description: 제품 문서를 쓰고 관리합니다.
date: 2026-10-01          # datePosted
deadline: 2026-12-01      # validThrough
employment: full-time     # full-time, part-time, contractor (or contract), temporary, intern (or internship), volunteer, per-diem, other, or a list
location: 서울            # 또는 remote: South Korea (지원자가 거주해야 하는 국가)
address: {locality: 서울, country: KR}   # street, region, postal_code도 가능
salary: {min: 50000000, max: 70000000, currency: KRW, unit: year}
apply: mailto:jobs@example.com
---
```

채용 기관은 사이트 발행자(`modootoday.schema.publisher`)입니다. JobPosting의 `description`은 Google이 요구하는 대로 페이지 본문 HTML이고, `address:`는 근무지의 PostalAddress가 됩니다(없으면 `location`이 지역명). `date`가 없거나, `location`과 `remote`가 모두 없거나, 알 수 없는 `employment` 값이면 `modootoday-check`가 알려 주고, 원격 근무가 아닌 공고에 Google이 요구하는 `address.country`가 없으면 경고합니다.

사실 목록은 다섯 자리 이상의 급여를 세 자리씩 좁은 줄바꿈 없는 공백으로 나눠 씁니다(`50 000 000–70 000 000 KRW / year`). SI와 ISO 80000-1이 권하는 방식이라 어느 언어에서나 같게 읽힙니다. 범위의 한쪽이 다섯 자리 이상이면 양쪽을 모두 나눕니다(`9 500–12 000`). `min`만 있으면 "최소 50 000 USD", `max`만 있으면 "최대 70 000 USD"로 씁니다. `50,000`처럼 숫자만으로 된 값이 아니면 쓴 그대로 보여 줍니다. JobPosting 데이터에는 숫자를 그대로 둡니다.

## 행사

```yaml
---
layout: event
title: 테마 밋업
starts: 2026-11-20 19:00:00 +0900
ends: 2026-11-20 21:00:00 +0900
venue: A홀               # 장소, 온라인 URL, 또는 둘 다
address: {street: 세종대로 1, locality: 서울, country: KR}   # 또는 한 줄 텍스트
online: https://example.com/live
event_status: scheduled   # cancelled, postponed, rescheduled, moved-online
organizer: 예시 주식회사   # 또는 {name, url}. 기본값: 사이트 발행자
performers: [김아나]
tickets: {url: https://example.com/tickets, price: 15000, currency: KRW}   # 또는 URL만
---
```

캘린더 링크는 `data:` URL에 담긴 .ics 파일이라 서버 없이 동작합니다. `starts`와 `ends`는 정보 목록과 구조화 데이터에서 적은 그대로의 시간대 오프셋을 유지하고, 날짜만 적으면(`2026-11-20`) 날짜로 남습니다. 시간은 오프셋과 함께(`2026-11-20 19:00:00 +0900`) 쓰거나 따옴표로 감싼 텍스트(`"2026-11-20 19:00"`, 사이트의 `timezone`으로 읽음)로 쓰세요. YAML은 따옴표 없이 초까지 적고 오프셋이 없는 시간을 UTC로 읽으며, `modootoday-check`가 이를 경고합니다. `address:` 맵은 한 줄로 표시되고 PostalAddress가 됩니다. `address:`가 없으면 장소 이름이 주소가 됩니다. `tickets:`는 티켓 받기 버튼의 링크이자 행사의 `offers`가 됩니다. 맵으로 적으면 `price`(0 이상의 숫자)와 `currency`(KRW, USD 같은 ISO 4217 코드)가 판매 정보와 정보 목록의 가격 행에 들어가고, 0이면 무료로 표시됩니다. 둘 다 적거나 둘 다 빼세요. URL만 적으면 판매 정보에 가격이 없어 `modootoday-check`가 경고하고(다음 메이저 버전부터 오류) 맵 형식을 알려 줍니다. `availability`나 판매 기간처럼 더 많은 내용을 적으려면 판매 정보를 직접 쓰세요. `schema: {offers: {type: Offer, price: 0, priceCurrency: KRW, availability: https://schema.org/InStock, url: https://example.com/tickets}}`는 `tickets:`로 만든 판매 정보를 대신합니다. [행사 데모](event.ko.md)는 자기 front matter를 보여 줍니다.

## 에피소드

```yaml
---
layout: episode
title: 첫 방송
date: 2026-10-10
season: 1
episode: 3
duration: 42              # 분
audio: /media/ep3.mp3
audio_length: 40370112    # 바이트, 피드의 enclosure용
audio_type: audio/mpeg    # 기본값: 파일 확장자에서
explicit: false
transcript: /podcast/3/transcript/
---
```

플레이어는 브라우저 기본 `<audio controls>`이며, 재생하기 전에는 아무것도 내려받지 않습니다. 검색 엔진은 에피소드를 schema.org PodcastEpisode로 읽고, `podcast-feed` 페이지가 설명하는 프로그램(없으면 사이트)의 일부로 봅니다.

### 팟캐스트 피드

팟캐스트 앱과 디렉터리는 에피소드마다 enclosure가 하나씩 있는 RSS 피드를 읽습니다. `layout: podcast-feed`를 쓴 페이지가 플러그인 없이 이 피드를 씁니다. `date`와 `audio` 파일이 있는 `episode` 페이지나 문서가 모두 항목이 되고, 최신 순입니다.

```yaml
---
layout: podcast-feed      # feed.xml에
title: Example Radio
description: 작은 웹사이트 이야기
image: /assets/cover.jpg  # 정사각형, 1400~3000px
author: Example Radio
owner: {name: Example Radio, email: radio@example.com}
category: Technology      # Apple 카테고리. "상위/하위" 또는 목록
explicit: false
---
```

`show_type`(`episodic` 또는 `serial`), `guid`(`podcast:guid`), `locked`(`owner.email` 필요), `copyright`, `home`(프로그램 페이지)은 선택입니다. 항목에는 에피소드가 적은 값만 들어갑니다. `audio_length`(없으면 RSS가 허용하는 길이 0), `audio_type`, `duration`(초로), `season`, `episode`, `episode_type`(`full`, `trailer`, `bonus`), `explicit`, `image`, `transcript`입니다(자막 형식은 `transcript_type`, 없으면 확장자 `.vtt`, `.srt`, `.json`, `.txt`에서 읽고, 그 밖에는 `text/html`). 피드 페이지에 Apple Podcasts가 요구하는 `image`, `category`, `explicit`가 없거나, `audio`가 있는 에피소드에 `audio_length`가 없으면 `modootoday-check`가 경고합니다. 그 페이지가 있으면 모든 페이지의 head가 `/feed.xml`을 RSS로 연결합니다([설정](../../guides/configuration.ko.md)). `modootoday-check`는 올바른 XML이 아닌 피드를 알립니다.

## 프로젝트와 사례 연구

```yaml
---
layout: project           # 또는 case-study (저자와 날짜가 있는 Article)
title: 아틀라스
client: ACME
role: 디자인과 개발
year: 2026
stack: [Jekyll, Sass]
links:
  - {label: 저장소, url: "https://example.com/atlas"}
cta: {label: 문의하기, url: /contact/}
---
```

## 표지와 경로 표시

표지 상자는 본문 열 너비에 4:3 비율이고, 48rem부터는 21:9이며 비율에 맞게 잘립니다. 본문 열은 최대 1152px이므로 2배 화면에서 21:9 표지가 선명하려면 너비 2304px 이상인 이미지를 쓰세요. `image.width`가 1152보다 작으면 이미지는 자기 크기 그대로 가운데에 놓이고 잘리지 않으므로, 작은 스크린샷이 늘어나거나 잘리지 않습니다.

모든 상세 페이지는 문서와 블로그 페이지처럼 제목 위에 경로 표시(breadcrumb)를 보여 주며, `breadcrumb: false`로 숨길 수 있습니다. 레코드 페이지는 행동 유도를 레코드에서 가져옵니다([생성 페이지](../../recipes/generated-pages.ko.md)).

## 접근성

글은 제목으로 이름이 붙고, 정보는 설명 목록(`dl`)이며, 반복되는 링크(지원하기, 티켓)는 스크린 리더에 페이지 제목을 함께 알려 줍니다. 인쇄할 때는 행동 유도와 플레이어를 숨깁니다.
