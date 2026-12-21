---
lang: ko
permalink: /ko/guides/structured-data/
translation_of: true
source_rev: sha256:ca8d0eee40d8
nav_order: 80
title: 구조화 데이터
description: 테마가 모든 페이지에 넣는 schema.org JSON-LD 그래프가 무엇을 담는지, 그리고 발행자, 작성자, 페이지 종류 같은 값을 설정하는 방법을 설명합니다.
summary: "_config.yml에 url:을 설정하면 모든 페이지가 레이아웃에 따라 유형이 정해진 schema.org JSON-LD 그래프 하나를 갖고, front matter schema:로 속성을 더하거나 바꿉니다."
sources:
  - {title: "schema.org vocabulary", url: "https://schema.org/docs/full.html"}
  - {title: "Google Search Central: General structured data guidelines", url: "https://developers.google.com/search/docs/appearance/structured-data/sd-policies"}
last_modified_at: 2026-12-21T09:16:35+00:00
---
# 구조화 데이터

`_config.yml`에 `url:`이 있으면 모든 페이지에 schema.org `@graph`를 담은 `<script type="application/ld+json">` 블록이 하나 들어갑니다. 검색 엔진과 AI 도구는 이것으로 페이지가 무엇인지 파악합니다. schema.org URL은 절대 주소여야 하므로 `url:`이 없으면 아무것도 출력하지 않습니다.

## 그래프 구성

| 노드 | `@id` | 내용 |
|---|---|---|
| `WebSite` | `<url>/#website` | 사이트 이름, URL, 언어, 발행자. `schema.search_url`이 있으면 `SearchAction` |
| `Organization` 또는 `Person` | `<url>/#publisher` | `schema.publisher`(이름, URL, 로고, `same_as`) |
| 페이지 유형(`WebPage`와 하위 유형) | `<page>#webpage` | 이름, URL, 설명, `inLanguage`, 이미지, 이동 경로 |
| 주 엔터티 | `<page>#main` | 페이지가 다루는 글, 채용 공고, 행사 등 |
| `BreadcrumbList` | `<page>#breadcrumb` | 화면의 이동 경로와 같은 내용 |

날짜는 사이트 시간대를 붙인 ISO 8601이고, 텍스트는 이스케이프되어 엄격한 [CSP](../recipes/csp.ko.md)에서도 안전합니다.

## 레이아웃별 유형

| 레이아웃 | 유형 |
|---|---|
| `post` | `BlogPosting`(`layout: news-article`이나 `kind: news`이면 `NewsArticle`) |
| `doc` | `TechArticle` |
| `archive`, `blog`, `news` | `CollectionPage` |
| `author`, `profile`, `resume` | `ProfilePage` |
| `contact` | `ContactPage` |
| `search` | `SearchResultsPage` |
| `faq` | `FAQPage` |
| `c: faq` 섹션이 있고 `schema.faq: auto`인 모든 페이지 | `FAQPage` |
| `glossary` | `DefinedTermSet`. `schema: {type: DefinedTerm}`인 페이지는 `DefinedTerm` 하나 |
| `course` | `Course`. `schema.type`이나 `schema.layouts`로 `LearningResource` |
| 그 밖 | `WebPage` |

저자는 front matter의 `author`/`authors`(`_data/authors.yml`에서 찾는 id, 이름, `{name, url}` 맵)에서 오고, 없으면 `modootoday.schema.author`, 그다음 사이트의 `author:`에서 옵니다. 작성자 줄과 Atom 피드도 같은 사람을 보여 줍니다. Person의 `url`은 사이트 안의 저자 페이지(`_data/authors.yml`의 `page:`)가 있으면 그 주소이고 `@id`는 `<페이지>#main`을 가리키며, 외부 `url:`과 `same_as:` 항목은 `sameAs`가 됩니다. `author`와 `profile` 페이지는 같은 `Person`을 `ProfilePage`의 `mainEntity`로 출력합니다(adr:modootoday/20261219133601). 본문 밖 UI(번역 안내, 쇼케이스 배너, 사이드바, 목차, 페이지 도구, 피드백 줄)에는 `data-nosnippet`이 붙어 스니펫이 본문에서 추출됩니다(adr:modootoday/20261219133602).

## 설정

```yaml
modootoday:
  schema:
    publisher:
      type: Organization        # 또는 Person
      name: Example Inc.
      url: https://example.com/
      logo: /assets/logo.png
      same_as: [https://github.com/example]
    search_url: /search/?q={search_term_string}   # 선택: SearchAction
    faq: auto                                    # c: faq 섹션으로 FAQPage 만들기(기본은 끔)
    layouts:
      landing: SoftwareApplication               # 레이아웃의 유형 바꾸기
```

`modootoday.schema: false`(또는 `schema: {enabled: false}`)로 끄고, 한 페이지만 끄려면 front matter에 `schema: false`를 씁니다. `seo: false`도 함께 끕니다.

`seo: false`와 `jekyll-seo-tag`를 함께 쓰면 플러그인이 `<!-- Begin Jekyll SEO tag`와 `<!-- End Jekyll SEO tag -->` 주석 사이에 자체 JSON-LD를 씁니다. `modootoday-check`는 이 블록이 올바른 JSON인지만 검사하고 오류 대신 경고를 냅니다. 킷이 쓰는 마크업이 아니고, 이 블록의 `WebPage`에는 `headline`만 있고 `name`이 없기 때문입니다. schema.org는 어떤 속성도 필수로 정하지 않고, Google도 `WebPage`의 필수 속성을 두지 않습니다. 필수 속성 목록은 킷이 쓰는 마크업에 적용하는 킷 자체 규칙입니다. 페이지 전체를 검사하게 하려면 킷의 태그로 옮깁니다([마이그레이션과 업그레이드](upgrade.ko.md)).

## 페이지별 엔터티

front matter에 `schema.type`과 schema.org 속성을 적습니다. `type:` 키는 `@type`이 됩니다. `name`, `description`, `url`, `image`는 페이지에서 채웁니다.

```yaml
schema:
  type: JobPosting
  datePosted: 2026-10-01
  hiringOrganization: {type: Organization, name: Example Inc.}
  jobLocation: {type: Place, address: {type: PostalAddress, addressCountry: KR}}
```

`SoftwareApplication`(`offers: {type: Offer, price: 0, priceCurrency: USD}`), `Event`, `Course`, `PodcastEpisode`, `DefinedTermSet`, `ItemList`, `FAQPage`(`mainEntity:`에 `Question` 목록)도 쓸 수 있습니다. 최상위의 `/`로 시작하는 URL은 절대 주소로 바뀌지만, 중첩된 값 안의 URL은 처음부터 절대 주소로 적어야 합니다.

## front matter에서 만드는 엔터티

[상세 페이지](../layouts/detail/index.ko.md)의 레이아웃은 화면에 보이는 front matter로 주 엔터티를 만듭니다. JobPosting은 페이지 본문 HTML을 `description`으로, PostalAddress를 주소로 갖고, Event는 적은 그대로의 시간대 오프셋, `eventStatus`, `organizer`, `performer`를 갖습니다. PodcastEpisode는 사이트의 `podcast-feed` 페이지가 설명하는 PodcastSeries에 속합니다. 속성은 페이지가 적은 것만 출력합니다.

`SoftwareApplication` 유형인 페이지(`schema.type`, 또는 레이아웃별 `schema.layouts`)는 `app_category`(applicationCategory), `os`(operatingSystem), `version`(softwareVersion), 그리고 `price`(숫자 또는 `Free`)와 `currency`(ISO 4217 코드)를 `Offer`로 갖습니다. YAML은 1.10을 숫자 1.1로 읽으므로 버전은 `version: "1.10"`처럼 따옴표로 감싸세요. 숫자 버전이나 텍스트 가격은 `modootoday-check`가 경고합니다. `schema.type`이 `Product`나 `SoftwareApplication`인 `layout: pricing` 페이지는 가격이 숫자(`15` 또는 `"9.90"`)인 요금제마다 `Offer`를 하나씩 `currency_code`(ISO 4217) 통화로 갖습니다. `currency:`는 화면에 보이는 기호로 남습니다. "문의"처럼 가격이 텍스트인 요금제는 빠집니다.

## FAQ, 용어, 학습 자료

**페이지에서 만드는 FAQPage.** 모든 페이지에 적용하려면 `modootoday.schema` 아래에 `faq: auto`를, 한 페이지에만 적용하려면 front matter에 `schema: {faq: auto}`를 씁니다. 그러면 `c: faq` 섹션이 있는 페이지가 `FAQPage`가 됩니다. 그 섹션의 `###` 질문마다 `Question`이 되고, 그 아래 글이 `Answer`가 됩니다. 화면에 보이는 글이 유일한 원천이므로 구조화 데이터가 독자가 보는 내용과 늘 같습니다. 답에서 코드 블록은 빠지고, `c: details` 섹션은 읽지 않습니다. front matter의 `schema.type`과 `schema.mainEntity`가 있으면 그것이 우선하고, 한 페이지만 끄려면 `schema: {faq: false}`를 씁니다. [컴포넌트](../components/index.ko.md) 페이지가 이 설정을 씁니다.

**리치 결과는 따라오지 않습니다.** 마크업은 페이지를 설명할 뿐이고, 무엇을 보여 줄지는 Google 검색이 정합니다. Google 검색은 2023년 8월부터 FAQ 리치 결과를 잘 알려진 정부·보건 사이트에만 보여 주었고, 2026년에는 아예 보여 주지 않게 되었습니다. `SearchAction`이 쓰이던 사이트링크 검색창은 2024년 11월에, Course 정보 리치 결과는 2025년에 없어졌습니다(요약 페이지의 Course 목록은 남아 있습니다). 테마는 `FAQPage`, `SearchAction`, `Course`를 그대로 내보냅니다. schema.org를 읽는 다른 곳에는 여전히 페이지를 설명해 주기 때문입니다.

**용어마다 한 페이지.** `schema: {type: DefinedTerm}`이면 페이지가 제목을 이름으로 하는 `DefinedTerm`이 됩니다. `term_set:`에 용어집 페이지 경로를 적으면 그 페이지의 `DefinedTermSet`에 연결되고(절대 URL은 그대로 출력), `term_code:`는 `termCode`를 더합니다. 용어집의 `terms:` 항목에 `url:`이 있으면 그 `DefinedTerm`에 용어 페이지 URL이 붙습니다.

```yaml
title: Token
description: A named value for one design decision.
schema: {type: DefinedTerm}
term_set: /glossary/
```

**LearningResource.** 한 페이지는 `schema: {type: LearningResource}`로, 레이아웃 전체는 `schema.layouts: {doc: LearningResource}`로 지정합니다. `course` 레이아웃과 같은 front matter를 읽습니다. `level`(`educationalLevel`), `minutes`(`timeRequired`), `teaches`, `resource_type`(`learningResourceType`)이고, `provider`는 사이트 발행자입니다.

## 검사

`modootoday-check`는 빌드된 사이트의 모든 블록을 오프라인으로 검사합니다. 페이지당 블록 하나, 올바른 JSON, schema.org에 있는 유형과 속성, 필수 속성(Google 기준), 겹치지 않는 `@id`, 절대 URL, ISO 8601 날짜, `og:url`·`og:title`·`og:image`·`<html lang>`과의 일치를 봅니다. 질문이 없는 `FAQPage`, 답이 빈 질문, `term_set`이 `DefinedTermSet`이 있는 빌드된 페이지가 아닌 `DefinedTerm`은 오류이고, `auto`나 `false`가 아닌 `modootoday.schema.faq`도 오류입니다. 권장 속성 누락까지 보려면 `--schema-recommended`를 붙입니다.

`offers`, `organizer`, `acceptedAnswer`처럼 속성 아래에 하나만 있는 객체도 최상위 노드처럼 그 `@type`의 규칙으로 검사합니다. 여기서 어긋난 점(필수 속성 누락, 없는 유형이나 속성, 상대 URL, ISO 8601이 아닌 날짜)은 "(a warning in a nested object, an error in the next major version)"로 끝나는 경고로 알려 주고, 다음 메이저 버전부터는 오류가 됩니다. `1.x`에서 미리 오류로 승격하려면 `modootoday-check --strict-schema`를 실행하거나 `_config.yml`에 `modootoday.schema.strict: true`를 설정하세요(`adr:modootoday/20261220181503`). `@type`이 없는 중첩 객체에는 `@type`을 요구하지 않고, 답이 빈 질문은 계속 오류입니다. 예를 들어 행사의 `offers`에 `url`만 있고 `price`와 `priceCurrency`가 없으면 경고가 나옵니다. `event` 레이아웃에서는 `tickets: {url, price, currency}`가 둘 다 넣고 가격을 페이지에도 보여 줍니다([행사 예](../layouts/detail/index.ko.md#행사) 참고). 다른 곳에서는 front matter에 `schema: {offers: {type: Offer, price: 0, priceCurrency: KRW, url: ...}}`로 판매 정보를 쓰고, 가격을 페이지에도 보여 주어 독자가 볼 수 없는 내용을 마크업에 쓰지 않도록 하세요.

`--rich-results`를 더하면 Google 검색이 리치 결과를 보여 주기 전에 요구하는 항목도 경고로 알려 줍니다. 채용 공고의 `jobLocation`과 `addressCountry`(원격 근무라면 `applicantLocationRequirements`), 행사 장소의 우편 주소나 온라인 URL, 모든 이동 경로 항목의 이름과 위치와 링크, 소프트웨어의 가격과 평점 또는 리뷰, 상품의 리뷰나 평점이나 판매 정보, 프로필 페이지의 이름 있는 주 엔터티입니다. Google이 종료한 리치 결과(2023년부터 정부와 보건 사이트로 한정되었다가 2026년에 사라진 FAQ, HowTo, 사이트링크 검색창, 2025년 6월에 정리된 강좌 정보, ClaimReview, 예상 연봉, 학습 동영상, 특별 공지, Book Actions. 차량 목록은 제외하는데, 그 Car와 offers는 여전히 제품 스니펫이 되기 때문입니다)의 마크업도 알려 줍니다. 이 마크업은 여전히 올바르고 의미 정보로 남으며, 사라진 것은 리치 결과뿐입니다. 글, 조직, 사람, 팟캐스트 에피소드 노드에는 Google의 추가 요구 사항이 없습니다(adr:modootoday/20261217004557).

## Schema.org v30과 NLWeb 스키마 피드

Schema.org v30.0/v30.1에서 `Quantity`가 `Intangible`에서 `DataType`으로 바뀌며 `Distance`, `Duration`, `Energy`, `Mass`의 `Thing` 속성이 제거되었습니다. `modootoday-check`는 이 유형에 `name`, `description`, `url`, `identifier`가 있으면 오류로 알립니다(`adr:modootoday/20261219144503`).

정적 NLWeb 대량 탐색(서버 불필요)을 켜려면 `schemamap.xml` 스텁(`layout: schemamap`), `.jsonl` 스텁(`layout: schema-feed`, 선택 키 `collection:`, `section:`, `feed_lang:`), `robots.txt`의 `schemamap: /schemamap.xml`을 추가하세요. `modootoday-check`는 `schemamap*.xml` 네임스페이스, `sf:contentType`, 각 JSON-LD 줄(`@context`, `@type`, `@id`, `url`, 절대 `https://` URL)을 검사합니다. 동적 NLWeb 질의 엔드포인트(`/ask`, `/mcp`)는 GitHub Pages 밖의 외부 Worker나 서버 사이드카가 필요합니다.
