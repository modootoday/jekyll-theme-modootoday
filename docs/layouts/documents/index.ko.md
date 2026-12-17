---
lang: ko
permalink: /ko/layouts/documents/
translation_of: true
source_rev: sha256:cd715f45df0e
nav_order: 70
title: 문서
description: 날짜, 버전, 목차가 있는 법적 고지 페이지, 접근성 선언문, 인쇄를 먼저 고려한 이력서, 사람들이 보관하거나 인쇄하는 페이지를 위한 레이아웃 세 가지입니다.
last_modified_at: 2026-12-17T12:23:43+00:00
---
# 문서

인쇄하거나 보관하는 페이지를 위한 레이아웃 세 가지입니다. 모두 종이에서는 사이트 머리글, 바닥글, 배너를 숨깁니다.

| 레이아웃 | front matter 키 | 번들 | 구조화 데이터 | 데모 |
|---|---|---|---|---|
| `legal` | `effective`(필수), `updated`, `version`, `toc: false` | pages | 날짜가 있는 WebPage | [법적 고지](legal.ko.md) |
| `accessibility` | `conformance`(`standard`, `level`, `status`), `date`(필수), `assessment`, `technologies`, `report`, `limitations`, `contact`, `response_time`, `complaints` | pages | 날짜가 있는 WebPage | [접근성 선언문](accessibility.ko.md) |
| `resume` | `display_name`, `headline`, `email`, `phone`, `location`, `links`, `experience`, `education`, `skills` | resume | ProfilePage + Person | [이력서](resume.ko.md) |

## 법적 고지

```yaml
---
layout: legal
effective: 2026-01-01
updated: 2026-10-30
---
```

목차는 본문의 `##`, `###` 제목으로 만들어지며 `toc: false`로 숨길 수 있습니다. 날짜는 `datePublished`와 `dateModified`가 됩니다.

## 접근성 선언문

접근성 선언문은 사이트가 목표로 하는 표준, 그 표준을 얼마나 충족하는지, 제대로 동작하지 않는 것으로 알려진 부분, 그리고 이용 장벽을 알리는 방법을 밝힙니다. `accessibility` 레이아웃은 [W3C WAI 선언문 생성기](https://www.w3.org/WAI/planning/statements/generator/)의 항목에 따라 front matter로 선언문을 만듭니다.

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

`conformance.status`는 `full`(완전 준수: 예외 없이 표준을 충족), `partial`(일부가 충족하지 않음), `non`(대부분이 충족하지 않음), `not-assessed` 중 하나입니다. `standard`의 기본값은 WCAG 2.2, `level`의 기본값은 AA입니다. `date`는 선언문을 작성한 날입니다. `organization`은 선언하는 기관의 이름이며 기본값은 사이트 제목입니다. `compatible`과 `incompatible`에는 사이트를 확인한 브라우저와 보조 기술, 그리고 동작하지 않는다고 알려진 환경을 적습니다. 먼저 사실 항목이 목록으로 나오고, 이어서 본문(약속과 실천 방안을 일반 Markdown으로), 알려진 제한 사항(텍스트 또는 `{content, reason, alternative, plan}`, `plan`은 개선 계획), `contact`와 `response_time`으로 만든 의견 섹션, 공식 민원이 나옵니다. 모든 값은 텍스트로 출력됩니다. 날짜는 `datePublished`가 되고, `last_modified_at`은 마지막 수정일이 됩니다. `modootoday-check`는 상태나 날짜가 없거나, 값이 이 목록에 없거나, 연락처 형식이 잘못되거나, `report`나 `contact.url`이 http(s) URL도 사이트 경로도 아니면(링크가 아닌 텍스트로 출력됩니다) 보고하고, `contact`가 없으면 경고합니다. 테마도 검사기도 준수 여부를 판단할 수는 없습니다. 선언문은 그 뒤에 있는 검사만큼만 정확합니다.

## 이력서

```yaml
display_name: Ada Example
experience:
  - {role: 리드 엔지니어, org: Example Docs, start: 2024-03-01}
education:
  - {degree: 학사, school: Example University, end: 2019-02-01}
skills:
  - {group: 언어, items: [Ruby, JavaScript]}
```

`display_name`은 제목이자 Person의 `name`이 되고, 없으면 페이지 제목을 씁니다. `name:`은 쓰지 마세요. Jekyll이 페이지 파일 이름으로 바꾸므로 `modootoday-check`가 경고합니다.

`end`가 없는 항목은 "현재"로 표시되고 Person의 `worksFor`가 됩니다. 학교는 `alumniOf`, 기술은 `knowsAbout`이 됩니다. 마크업에는 h-card 클래스도 들어갑니다. A4와 Letter 용지를 먼저 기준으로 배치하고 화면에서는 다시 흐릅니다.
