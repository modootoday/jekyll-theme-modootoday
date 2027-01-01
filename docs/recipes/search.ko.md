---
lang: ko
permalink: /ko/recipes/search/
translation_of: true
source_rev: sha256:67c911170282
nav_order: 25
title: 검색
description: 헤더 검색을 켜고, 색인에 담을 내용과 검색어를 맞추는 방식을 정하며, 독자가 긴 목록이나 표를 입력해서 거를 수 있게 하는 방법을 설명합니다.
last_modified_at: 2026-12-26T08:41:38+00:00
---
# 검색

헤더 검색은 Liquid가 만드는 `search.json` 파일 하나를 읽습니다. 그래서 플러그인이나 외부 서비스 없이 클래식 GitHub Pages에서도 동작합니다. 검색 스크립트와 이 파일은 독자가 검색창에 처음 들어가거나 `/`, Ctrl+K를 누를 때 불러옵니다. 그래서 검색하지 않는 방문에서는 둘 다 받지 않습니다. 단축키는 입력란에 글을 쓰는 중이 아니면 어디서나 동작하며, 48rem 이상에서 마우스나 트랙패드를 쓰면 빈 검색창에 `/` 안내가 보이고, 검색창에 포커스가 가거나 글이 들어가면 사라집니다.

## 켜기

사이트 루트에 `search.json` 파일을 추가합니다. front matter에 `layout: null`을 쓰고, 본문은 `modootoday/search.json`을 include하는 한 줄입니다. [이 사이트가 쓰는 파일](https://github.com/modootoday/jekyll-theme-modootoday/blob/main/docs/search.json)을 복사해 쓰세요.

모든 페이지의 헤더에 검색창이 나타납니다. front matter에 `search: false`를 쓴 페이지와 제목이 없는 페이지는 빠집니다.

다국어 사이트에서는 front matter에 `lang: <lang>`을 넣은 `en/search.json`, `ko/search.json`, `ja/search.json` 같은 언어별 샤드를 추가할 수 있습니다. 각 페이지는 자기 언어의 샤드만 받고, 없으면 `/search.json`으로 돌아갑니다.

기본값으로 Liquid가 `h2`·`h3` 제목(`url#id`, 제목, 상위 페이지 제목, 25단어 발췌문)도 함께 색인하므로 결과가 해당 섹션으로 바로 연결됩니다. 페이지 단위 항목만 만들려면 `modootoday.search` 아래에 `headings: false`를 지정하세요.

## 색인할 내용 정하기

```yaml
modootoday:
  search:
    words: 2000                 # 각 페이지 본문에서 색인할 단어 수. 0이면 전부(기본 300)
    collections: [skills]       # output: true인 컬렉션. 글 다음에 색인합니다
    fields: [description, tags] # 본문과 함께 검색할 front matter
    exclude: [/v1/]             # 뺄 URL 접두사. 예: 예전 버전 문서
    headings: false             # 선택: h2/h3 제목 앵커 색인 끄기(기본 true)
```

본문을 길게 담을수록 더 많이 찾지만, 독자는 처음 검색할 때 색인 전체를 내려받습니다. 빌드된 `search.json`이 1.5 MB를 넘으면 `modootoday-check`가 경고합니다.

## 검색어를 맞추는 방식 정하기

```yaml
modootoday:
  search:
    match: terms   # 모든 단어를 순서와 상관없이(기본 substring은 입력한 그대로)
    compact: true  # 공백을 뺀 비교도 합니다
    results: 12    # 기본 8
```

대소문자를 구분하지 않고 텍스트를 유니코드 NFC로 맞춰 비교하므로, 두 가지 방식으로 쓴 악센트나 한글 음절도 서로 찾습니다. `compact: true`는 한국어처럼 띄어쓰기가 흔들리는 언어를 위한 설정입니다. 검색량조회로 검색량 조회를 찾고, 반대도 됩니다. 제목이 맞는 페이지가 먼저 나오고, 페이지 언어의 결과가 다른 언어보다 먼저 나옵니다. 어간 처리와 초성 검색은 하지 않습니다.

이 키가 없으면 검색은 예전과 같습니다. 입력한 그대로 찾고, 결과는 8개, 페이지마다 300단어를 색인합니다.

## 오프라인 하이브리드 검색

`modootoday.search` 아래에 `hybrid: true`를 설정하면 `data-search-hybrid="1"`이 출력되고 첫 검색 때 `assets/js/modootoday/chrome/search/hybrid.js`를 지연 로드합니다.

```yaml
modootoday:
  search:
    hybrid: true
```

순위는 BM25F(`k1=1.2`, `b=0.75`, 가중치 `title: 4`, `headings: 2.5`, `parent: 2`, `tags: 2`, `text: 1`)와 선택형 Int8 양자화 `search-vec.json`(또는 `search-<lang>-vec.json`) 벡터 샤드의 코사인 유사도를 결합합니다. 벡터 샤드가 없으면 외부 의존성, `innerHTML`, 인라인 스타일 없이 BM25F와 문자 바이그램 중첩으로 폴백합니다. 결정론적 Int8 샤드는 `modootoday-stubs SRC --search-vectors --write`(Ruby) 또는 `jekyll-modootoday build --emit-vectors`(Rust 네이티브)로 오프라인에서 생성할 수 있습니다.

검색은 두 글자부터, 한자·가나·한글은 한 글자(표, 表)부터 시작합니다. 결과의 제목과 발췌문에서 일치한 단어는 모두 `mark`로 표시되며, 기본 색을 옅게 깐 바탕에 밑줄이 그어집니다(한 줄짜리 발췌문에서는 밑줄만 그어, 말줄임표에 잘린 단어에 색이 남지 않습니다). 모양은 `.mt-search-results mark`로 바꿀 수 있습니다. Tab으로 검색창 밖으로 나가면 결과가 닫히고, Esc는 검색어를 지웁니다.

쿠키 없이 무결과 검색어를 기록하려면 `modootoday.search.zero_endpoint`에 사이트 상대 경로(`/_analytics/search-zero`) 또는 인증 정보가 없는 `https://` URL을 지정하세요. 설정하면 `assets/js/modootoday/chrome/search.js`가 `assets/js/modootoday/chrome/search/zero.js`를 지연 로드해 `600ms` 디바운스, 중복 제거(페이지당 최대 32건), `credentials: "omit"`으로 `{ "query": "..." }`(최대 80자)를 헤더 검색·검색 페이지·명령 팔레트 모두에서 전송합니다. 수신 워커 설정은 [에지 AI, MCP, 무결과 검색 분석](system/edge-ai-analytics.ko.md)을 참고하세요.

## 목록이나 표 거르기

한 페이지의 긴 목록이나 표는 그 `sections:` 항목에 `filter:`를 추가하거나, `sections:`가 없는 페이지라면 front matter에 추가합니다.

```yaml
sections:
  - {name: tools, filter: true}
  - {name: plans, filter: {facet: 3}}
```

그 섹션의 첫 목록이나 표 위에 필드가 생기고, 입력한 단어가 모두 들어 있는 항목만 보이며 몇 개가 보이는지 알려 줍니다. 비교 방식은 `compact: true`와 같습니다. `facet: 3`은 표의 세 번째 열 값마다 버튼을 추가합니다. 디렉터리 페이지에서는 `filter_text: true`로 카드 위에 같은 필드를 둡니다. JavaScript가 없으면 모든 항목이 보입니다. `filter:` 옵션은 [컴포넌트 페이지](../components/index.ko.md)에 모두 있고, 두 필터는 [마켓플레이스 스타터의 등록 안내 페이지](https://modootoday.github.io/jekyll-theme-modootoday-marketplace-starter/submit/)에서 볼 수 있습니다.
