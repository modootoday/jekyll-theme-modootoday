---
lang: ko
permalink: /ko/layouts/docs-extra/
translation_of: true
source_rev: sha256:d13433960d79
nav_order: 60
title: 문서 확장
description: 레퍼런스, 변경 이력, 로드맵, 용어집, 허브, 강좌, 책 페이지를 공유 선택 스타일시트 하나로 만드는 레이아웃과 각 레이아웃의 front matter를 설명합니다.
last_modified_at: 2026-12-17T12:31:26+00:00
---
# 문서 확장

설명서 주변 페이지를 만드는 레이아웃입니다. 자기 페이지에서만 `modootoday-docs-extra.css`를 불러오고 JavaScript는 추가하지 않습니다. 모든 레이아웃은 제목과 소개 문장인 `description:`을 읽으며, 본문은 생성된 부분 뒤에 옵니다.

| 레이아웃 | front matter 키 | 구조화 데이터 | 데모 |
|---|---|---|---|
| `reference` | `members: [{name, signature, text, since, id}]` | TechArticle | [레퍼런스](reference.ko.md) |
| `changelog` | `releases: [{version, date, url, added, changed, fixed, removed, security}]` | WebPage | [변경 이력](changelog.ko.md) |
| `roadmap` | `items: [{title, status, text, url}]`, status는 `now`, `next`, `later` | WebPage | [로드맵](roadmap.ko.md) |
| `glossary` | `terms: [{term, text, id, url}]` | DefinedTermSet | [용어집](glossary.ko.md) |
| `hub` | `cards: [{title, text, url}]` | CollectionPage | [허브](hub.ko.md) |
| `course` | `level`, `modules: [{title, lessons: [{title, url, minutes}]}]`, `start` | Course | [강좌](course.ko.md) |
| `book` | `image`, `author`, `isbn`, `pages`, `chapters: [{title, url}]` | Book | [책](book.ko.md) |
| `reference`에 `sidebar: true`, `packages:` | 멤버의 `group`, `packages: [{name, version, text, url, links: [{label, url}]}]`, `packages_title`, `packages_compact`, `packages_position` | TechArticle | [API 레퍼런스](api.ko.md) |

## 변경 이력

릴리스마다 변경 사항을 다섯 분류 제목 아래 정해진 순서로 보여 주며, 제목은 페이지 언어로 표시됩니다. 항목은 Markdown입니다. `modootoday-check`는 다른 키를 보고하므로 `fix:` 같은 오타가 조용히 사라지지 않습니다.

kramdown은 항목을 본문과 똑같이 그리므로 그냥 쓴 `--`는 엔 대시가 되고 `---`는 엠 대시가 됩니다(GitHub는 둘 다 그대로 둡니다). 항목에 `--json`이라고 쓴 플래그는 "–json"으로 보입니다. 플래그와 옵션은 `` `--json` ``처럼 코드로 쓰세요. `reference`와 `glossary` 레이아웃의 Markdown 필드도 마찬가지이며, GitHub와 다른 점은 [Markdown 규칙](../../reference/rules.ko.md)에 있습니다.

피드: 변경 이력은 플러그인 없이 릴리스마다 항목 하나인 Atom 피드도 될 수 있습니다. front matter만 담은 두 번째 파일 `changelog.xml`을 만들어 `feed_source:`에 변경 이력 페이지를 적으면, 변경 이력 페이지의 `feed:`가 그 피드를 head와 제목 아래 구독 링크로 연결합니다. `releases_feed: true`는 사이트 저장소의 GitHub 릴리스 피드(`site.github`에서 읽습니다)를 두 번째 링크로 더합니다. `site.github`를 쓸 수 없는 곳에서는 그 URL을 직접 쓰세요.

```yaml
# changelog.md
---
layout: changelog
title: Changelog
feed: /changelog.xml
releases_feed: true
releases:
  - {version: 1.1.0, date: 2026-11-01, added: ["Dark mode"], fixed: ["Search on phones"]}
---
```

```yaml
# changelog.xml
---
layout: feed
feed_source: /changelog/
feed_title: My project releases
---
```

항목은 릴리스의 `url`로 연결되고, 없으면 `home:`(기본은 `feed_source` 페이지)의 그 버전 제목으로 연결됩니다. 항목 id는 사이트 호스트, 릴리스 날짜, 버전으로 만들어지므로 피드 리더에 같은 릴리스가 두 번 나오지 않습니다.

`feed_source: data`는 페이지 대신 `_data/releases.yml`을 읽습니다. 테마는 이 파일을 쓰지 않습니다. 직접 쓰거나 자신의 스크립트로 만들고, `home:`에는 릴리스를 나열하는 페이지를 적으세요. 이 파일은 최신순 목록이고, 항목마다 `version`, `date`, 선택인 `url`, 그리고 `sections`(각각 `name`과 그 `items`)를 두거나 그 대신 `changelog` 레이아웃의 다섯 키를 둡니다.

```yaml
# _data/releases.yml
- version: 1.1.0
  date: 2026-11-01
  url: https://github.com/OWNER/REPO/releases/tag/v1.1.0
  sections:
    - name: Added
      items: ["Dark mode"]
    - name: Fixed
      items: ["Search on phones"]
```

`name`은 적은 그대로 보이고, 항목은 Markdown입니다.

## 용어집

용어는 자동으로 정렬되고 첫 글자로 묶이며, 글자 막대는 쓰인 글자에만 연결됩니다. 용어마다 앵커(`id:` 또는 용어의 슬러그)가 붙고, 페이지 데이터에는 각각 DefinedTerm으로 들어갑니다.

## 강좌

수업의 `minutes`를 더한 값이 제목 아래 총 시간과 `timeRequired`가 됩니다. 강좌 제공자는 사이트 게시자이며 `description:`은 필수입니다.

총 시간과 본문 사이에는 시작 버튼이 페이지의 주요 행동으로 놓입니다. `url`이 있는 첫 수업으로 연결되고 페이지 언어의 "강좌 시작하기"로 표시됩니다. `start: {label, url}`로 둘 다 정할 수 있고, `start: false`면 표시하지 않습니다.

## API 사이드바와 패키지 표

둘 다 `reference` 레이아웃에서 원할 때만 켜며, 쓰지 않은 페이지는 예전과 똑같이 그려집니다. `sidebar: true`를 주면 멤버 목록이 옆 열로 옮겨 가고 넓은 화면(64rem 이상)에서는 스크롤해도 계속 보입니다. `group:`이 같은 멤버는 그 이름 아래 모이며, 그룹은 처음 나온 순서를 따릅니다. 좁은 화면에서는 같은 목록이 본문 위에 놓입니다. `packages:`는 본문 앞에 패키지마다 한 줄씩 이름·버전·링크를 담은 표를 넣고, `text`는 이름 아래에 보입니다. 작은 화면에서는 줄마다 작은 카드처럼 쌓입니다. `packages:`가 있는 레퍼런스 페이지는 `members:`를 생략해도 됩니다. 둘 다 CSS만 씁니다.

본문에서 이미 패키지를 하나씩 설명한다면 `packages_compact: true`로 이름 아래 `text`를 숨기고, `packages_position: after`로 표를 본문 뒤로 옮길 수 있습니다(기본값은 `before`). Markdown 페이지에서는 표를 front matter로만 넣습니다. GitHub에서는 Liquid가 글자 그대로 보이므로 `modootoday-check`가 본문의 Liquid를 오류로 잡기 때문입니다. 직접 만든 레이아웃이나 HTML 페이지에서는 표가 들어갈 자리에서 `modootoday/docs-extra/packages.html`을 include하면 됩니다(`items=page.packages`, 필요하면 `caption=`과 `compact=true`). 레퍼런스 페이지 본문의 GitHub 알림(`> [!TIP]` 등)은 `doc` 레이아웃과 똑같이 콜아웃으로 바뀝니다. 페이지의 Markdown 사본과 `llms-full.txt`에도 패키지 표가 같은 위치에 Markdown 표로 들어갑니다.

## 검사

`modootoday-check`는 각 레이아웃의 기본 목록, 올바른 `status`, 용어마다 `text`, 중복 없는 용어, 허브 카드마다 `url`, 정수인 `minutes`와 `pages`, 10자리 또는 13자리 `isbn`을 요구합니다.
